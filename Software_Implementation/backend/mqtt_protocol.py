
"""MyoVoice MQTT v1 segment message schema and in-memory assembler.

Topic layout:
  myovoice/v1/<device_id>/segments/<segment_id>/start
  myovoice/v1/<device_id>/segments/<segment_id>/chunk
  myovoice/v1/<device_id>/segments/<segment_id>/end

Chunk samples are compact arrays in this exact order:
  [sample_index, timestamp_us, emg_raw, emg_env, throat_adc]
"""
from __future__ import annotations

import csv
import json
import re
import time
from collections import OrderedDict
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Iterable

SCHEMA_VERSION = 1
CSV_COLUMNS = ("sample_index", "timestamp_us", "emg_raw", "emg_env", "throat_adc")
ROOT_TOPIC = "myovoice/v1"


def segment_topic(device_id: str, segment_id: str, phase: str) -> str:
    token_pattern = re.compile(r"^[A-Za-z0-9_-]+$")
    if (not token_pattern.fullmatch(device_id or "") or
            not token_pattern.fullmatch(segment_id or "") or
            phase not in {"start", "chunk", "end"}):
        raise ValueError(
            "device_id and segment_id must use letters, digits, '-' or '_'; "
            "phase must be valid"
        )
    return f"{ROOT_TOPIC}/{device_id}/segments/{segment_id}/{phase}"


def encode_payload(payload: dict[str, Any]) -> bytes:
    return json.dumps(
        payload, separators=(",", ":"), ensure_ascii=True
    ).encode("utf-8")


def decode_payload(payload: bytes | str) -> dict[str, Any]:
    try:
        decoded = json.loads(
            payload.decode("utf-8") if isinstance(payload, bytes) else payload
        )
    except (UnicodeDecodeError, json.JSONDecodeError) as exc:
        raise ValueError("payload is not valid UTF-8 JSON") from exc

    if not isinstance(decoded, dict):
        raise ValueError("MQTT payload must be a JSON object")

    return decoded


def make_start(
    device_id: str,
    segment_id: str,
    samples: list[dict[str, int]],
    sample_rate_hz: int = 1000,
) -> dict[str, Any]:
    if not samples:
        raise ValueError("a segment must contain at least one sample")

    rows = [sample_to_row(sample) for sample in samples]

    return {
        "type": "segment_start",
        "schema_version": SCHEMA_VERSION,
        "device_id": device_id,
        "segment_id": segment_id,
        "sample_rate_hz": sample_rate_hz,
        "sample_count": len(rows),
        "first_sample_index": rows[0][0],
        "last_sample_index": rows[-1][0],
        "columns": list(CSV_COLUMNS),
    }


def make_chunk(
    segment_id: str,
    chunk_index: int,
    samples: list[dict[str, int]],
) -> dict[str, Any]:
    if chunk_index < 0 or not samples:
        raise ValueError("chunk_index must be non-negative and samples cannot be empty")

    return {
        "type": "segment_chunk",
        "schema_version": SCHEMA_VERSION,
        "segment_id": segment_id,
        "chunk_index": chunk_index,
        "samples": [sample_to_row(sample) for sample in samples],
    }


def make_end(
    segment_id: str,
    chunk_count: int,
    sample_count: int,
) -> dict[str, Any]:
    if chunk_count <= 0 or sample_count <= 0:
        raise ValueError("chunk_count and sample_count must be positive")

    return {
        "type": "segment_end",
        "schema_version": SCHEMA_VERSION,
        "segment_id": segment_id,
        "chunk_count": chunk_count,
        "sample_count": sample_count,
    }


def sample_to_row(sample: dict[str, Any] | Iterable[Any]) -> list[int]:
    if isinstance(sample, dict):
        values = [sample.get(key) for key in CSV_COLUMNS]
    else:
        values = list(sample)

    if len(values) != 5 or any(
        not isinstance(value, int) or isinstance(value, bool)
        for value in values
    ):
        raise ValueError(
            "each sample must contain five integer fields: "
            "index, timestamp, raw, env, throat"
        )

    index, timestamp, raw, env, throat = values

    if (
        index < 0 or index > 0xFFFFFFFF
        or timestamp < 0 or timestamp > 0xFFFFFFFF
        or any(value < 0 or value > 4095 for value in (raw, env, throat))
    ):
        raise ValueError("sample values are outside supported ranges")

    return [index, timestamp, raw, env, throat]


@dataclass
class PendingSegment:
    device_id: str
    segment_id: str
    expected_samples: int
    first_index: int
    last_index: int
    last_updated: float
    chunks: dict[int, list[list[int]]] = field(default_factory=dict)
    expected_chunks: int | None = None


class SegmentAssembler:
    """Assembles QoS-1/re-delivered MQTT messages idempotently."""

    def __init__(
        self,
        pending_timeout_seconds: float = 30.0,
        max_pending_segments: int = 128,
        clock=time.monotonic,
    ) -> None:
        if pending_timeout_seconds <= 0:
            raise ValueError("pending timeout must be positive")

        if max_pending_segments <= 0:
            raise ValueError("maximum pending segments must be positive")

        self.pending_timeout_seconds = pending_timeout_seconds
        self.max_pending_segments = max_pending_segments
        self.clock = clock

        self.pending: dict[tuple[str, str], PendingSegment] = {}
        self.completed: OrderedDict[tuple[str, str], None] = OrderedDict()

    def expire_pending(self) -> list[tuple[str, str]]:
        """Remove incomplete segments that exceeded their timeout."""
        now = self.clock()

        expired = [
            key
            for key, segment in self.pending.items()
            if now - segment.last_updated >= self.pending_timeout_seconds
        ]

        for key in expired:
            del self.pending[key]

        return expired

    def _remember_completed(self, key: tuple[str, str]) -> None:
        self.completed[key] = None
        self.completed.move_to_end(key)

        while len(self.completed) > 1024:
            self.completed.popitem(last=False)

    def consume(
        self,
        topic: str,
        payload: bytes | str,
    ) -> list[list[int]] | None:
        parts = topic.split("/")

        # myovoice/v1/<device_id>/segments/<segment_id>/<phase>
        if (
            len(parts) != 6
            or parts[:2] != ["myovoice", "v1"]
            or parts[3] != "segments"
        ):
            raise ValueError(f"unexpected MyoVoice topic: {topic}")

        _, _, device_id, _, segment_id, phase = parts

        message = decode_payload(payload)

        # Remove expired incomplete segments before processing this message.
        self.expire_pending()

        if message.get("schema_version") != SCHEMA_VERSION:
            raise ValueError("unsupported schema_version")

        if message.get("segment_id") != segment_id:
            raise ValueError("topic/payload segment_id mismatch")

        key = (device_id, segment_id)

        if phase == "start":
            if message.get("type") != "segment_start":
                raise ValueError("start topic requires segment_start payload")

            if message.get("device_id") != device_id:
                raise ValueError("topic/payload device_id mismatch")

            if message.get("columns") != list(CSV_COLUMNS):
                raise ValueError("unexpected CSV channel order")

            expected = int(message.get("sample_count", 0))
            first = int(message.get("first_sample_index", -1))
            last = int(message.get("last_sample_index", -1))

            if (
                expected <= 0
                or last < first
                or last - first + 1 != expected
            ):
                raise ValueError("invalid segment sample metadata")

            if key in self.completed:
                return None

            existing = self.pending.get(key)

            if existing is not None:
                if (
                    existing.expected_samples,
                    existing.first_index,
                    existing.last_index,
                ) != (expected, first, last):
                    raise ValueError("duplicate start has conflicting metadata")

                return None

            if len(self.pending) >= self.max_pending_segments:
                raise ValueError("too many pending segments")

            self.pending[key] = PendingSegment(
                device_id,
                segment_id,
                expected,
                first,
                last,
                self.clock(),
            )

            return None

        if key in self.completed:
            return None

        if key not in self.pending:
            raise ValueError("segment message received before start")

        pending = self.pending[key]

        if phase == "chunk":
            if message.get("type") != "segment_chunk":
                raise ValueError("chunk topic requires segment_chunk payload")

            chunk_index = int(message.get("chunk_index", -1))

            if chunk_index < 0:
                raise ValueError("invalid chunk_index")

            raw_rows = message.get("samples")

            if not isinstance(raw_rows, list) or not raw_rows:
                raise ValueError("chunk samples must be a non-empty list")

            rows = [sample_to_row(row) for row in raw_rows]

            if chunk_index in pending.chunks:
                if pending.chunks[chunk_index] != rows:
                    raise ValueError("duplicate chunk index has conflicting content")

                return None

            pending.chunks[chunk_index] = rows
            pending.last_updated = self.clock()

            return None

        if phase == "end":
            if message.get("type") != "segment_end":
                raise ValueError("end topic requires segment_end payload")

            expected_chunks = int(message.get("chunk_count", 0))
            expected_samples = int(message.get("sample_count", 0))

            if (
                expected_chunks <= 0
                or expected_samples != pending.expected_samples
            ):
                raise ValueError("end metadata does not match segment start")

            if (
                len(pending.chunks) != expected_chunks
                or set(pending.chunks) != set(range(expected_chunks))
            ):
                raise ValueError("segment has missing chunks")

            rows = [
                row
                for index in range(expected_chunks)
                for row in pending.chunks[index]
            ]

            if len(rows) != pending.expected_samples:
                raise ValueError("assembled sample count mismatch")

            if (
                rows[0][0] != pending.first_index
                or rows[-1][0] != pending.last_index
            ):
                raise ValueError("assembled index boundaries mismatch")

            previous_timestamp = None

            for offset, row in enumerate(rows):
                if row[0] != pending.first_index + offset:
                    raise ValueError("sample indexes are not continuous")

                if (
                    previous_timestamp is not None
                    and ((row[1] - previous_timestamp) & 0xFFFFFFFF) == 0
                ):
                    raise ValueError("sample timestamps are not increasing")

                previous_timestamp = row[1]

            del self.pending[key]
            self._remember_completed(key)

            return rows

        raise ValueError(f"unknown segment phase: {phase}")


def write_segment_csv(path: str | Path, rows: list[list[int]]) -> None:
    destination = Path(path)
    destination.parent.mkdir(parents=True, exist_ok=True)

    with destination.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream)
        writer.writerow(CSV_COLUMNS)
        writer.writerows(rows)
