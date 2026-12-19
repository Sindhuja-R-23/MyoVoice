"""Publish a CSV capture using the MyoVoice MQTT v1 segment protocol."""
from __future__ import annotations

import argparse
import csv
import time
import uuid
from pathlib import Path

from mqtt_protocol import CSV_COLUMNS, encode_payload, make_chunk, make_end, make_start, segment_topic


def read_csv(path: Path) -> list[dict[str, int]]:
    with path.open(newline="", encoding="utf-8-sig") as stream:
        reader = csv.DictReader(stream)
        missing = set(CSV_COLUMNS) - set(reader.fieldnames or [])
        if missing:
            raise ValueError(f"CSV is missing required columns: {', '.join(sorted(missing))}")
        return [{key: int(row[key]) for key in CSV_COLUMNS} for row in reader]


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv_file", type=Path)
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=1883)
    parser.add_argument("--device", default="esp32-sim-01")
    parser.add_argument("--chunk-size", type=int, default=32)
    args = parser.parse_args()

    try:
        import paho.mqtt.client as mqtt
    except ImportError as exc:
        raise SystemExit("Install dependencies first: python -m pip install -r requirements.txt") from exc

    samples = read_csv(args.csv_file)
    if not samples:
        raise SystemExit("CSV contains no samples")
    segment_id = uuid.uuid4().hex[:16]
    client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2, client_id=f"myovoice-sim-{segment_id}")
    client.connect(args.host, args.port, keepalive=30)
    client.loop_start()

    try:
        start = make_start(args.device, segment_id, samples)
        client.publish(segment_topic(args.device, segment_id, "start"), encode_payload(start), qos=1).wait_for_publish()
        chunks = [samples[i:i + args.chunk_size] for i in range(0, len(samples), args.chunk_size)]
        for index, chunk in enumerate(chunks):
            payload = make_chunk(segment_id, index, chunk)
            client.publish(segment_topic(args.device, segment_id, "chunk"), encode_payload(payload), qos=1).wait_for_publish()
        end = make_end(segment_id, len(chunks), len(samples))
        client.publish(segment_topic(args.device, segment_id, "end"), encode_payload(end), qos=1).wait_for_publish()
        print(f"SIMULATED_SEGMENT_PUBLISHED: device={args.device} segment={segment_id} samples={len(samples)} chunks={len(chunks)}")
    finally:
        client.loop_stop()
        client.disconnect()


if __name__ == "__main__":
    main()
