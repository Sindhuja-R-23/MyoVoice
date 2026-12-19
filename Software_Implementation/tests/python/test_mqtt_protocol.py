
import csv
import tempfile
import unittest
from pathlib import Path

from backend.mqtt_protocol import (
    CSV_COLUMNS,
    SegmentAssembler,
    encode_payload,
    make_chunk,
    make_end,
    make_start,
    segment_topic,
    write_segment_csv,
)


def make_samples(count=10):
    return [
        {
            "sample_index": 100 + i,
            "timestamp_us": 1_000_000 + i * 1_000,
            "emg_raw": 1500 + i,
            "emg_env": 600 + i,
            "throat_adc": 1800 + i,
        }
        for i in range(count)
    ]


class MQTTProtocolTests(unittest.TestCase):

    def publish_simulated_segment(self, assembler, samples, chunk_size=4):
        device, segment = "esp32-test", "segment-001"

        assembler.consume(
            segment_topic(device, segment, "start"),
            encode_payload(make_start(device, segment, samples)),
        )

        chunks = [
            samples[i:i + chunk_size]
            for i in range(0, len(samples), chunk_size)
        ]

        for index, chunk in enumerate(chunks):
            topic = segment_topic(device, segment, "chunk")
            payload = encode_payload(make_chunk(segment, index, chunk))

            assembler.consume(topic, payload)

            # Simulate MQTT QoS 1 duplicate delivery.
            assembler.consume(topic, payload)

        return assembler.consume(
            segment_topic(device, segment, "end"),
            encode_payload(make_end(segment, len(chunks), len(samples))),
        )

    def test_simulated_publisher_subscriber_delivery(self):
        samples = make_samples(10)
        rows = self.publish_simulated_segment(SegmentAssembler(), samples)

        self.assertEqual(len(rows), 10)
        self.assertEqual(rows[0], [100, 1_000_000, 1500, 600, 1800])
        self.assertEqual(rows[-1][0], 109)

    def test_csv_export_has_required_columns(self):
        rows = self.publish_simulated_segment(
            SegmentAssembler(), make_samples(5)
        )

        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "segment.csv"
            write_segment_csv(path, rows)

            with path.open(newline="", encoding="utf-8") as stream:
                reader = csv.reader(stream)
                self.assertEqual(tuple(next(reader)), CSV_COLUMNS)
                self.assertEqual(len(list(reader)), 5)

    def test_missing_chunk_is_rejected(self):
        samples = make_samples(8)
        assembler = SegmentAssembler()
        device, segment = "esp32-test", "segment-missing"

        assembler.consume(
            segment_topic(device, segment, "start"),
            encode_payload(make_start(device, segment, samples)),
        )

        assembler.consume(
            segment_topic(device, segment, "chunk"),
            encode_payload(make_chunk(segment, 0, samples[:4])),
        )

        with self.assertRaisesRegex(ValueError, "missing chunks"):
            assembler.consume(
                segment_topic(device, segment, "end"),
                encode_payload(make_end(segment, 2, 8)),
            )

    def test_conflicting_duplicate_chunk_rejected(self):
        samples = make_samples(4)
        assembler = SegmentAssembler()
        device, segment = "esp32-test", "segment-duplicate"

        assembler.consume(
            segment_topic(device, segment, "start"),
            encode_payload(make_start(device, segment, samples)),
        )

        assembler.consume(
            segment_topic(device, segment, "chunk"),
            encode_payload(make_chunk(segment, 0, samples)),
        )

        changed = make_samples(4)
        changed[0]["emg_raw"] += 1

        with self.assertRaisesRegex(ValueError, "conflicting content"):
            assembler.consume(
                segment_topic(device, segment, "chunk"),
                encode_payload(make_chunk(segment, 0, changed)),
            )

    def test_duplicate_start_and_end_are_idempotent(self):
        samples = make_samples(4)
        assembler = SegmentAssembler()
        device, segment = "esp32-test", "segment-qos1"

        start_topic = segment_topic(device, segment, "start")
        start_payload = encode_payload(make_start(device, segment, samples))

        assembler.consume(start_topic, start_payload)
        assembler.consume(start_topic, start_payload)

        chunk_topic = segment_topic(device, segment, "chunk")

        assembler.consume(
            chunk_topic,
            encode_payload(make_chunk(segment, 0, samples)),
        )

        end_topic = segment_topic(device, segment, "end")
        end_payload = encode_payload(make_end(segment, 1, 4))

        rows = assembler.consume(end_topic, end_payload)

        self.assertEqual(len(rows), 4)
        self.assertIsNone(assembler.consume(end_topic, end_payload))

    def test_interrupted_segment_can_be_retried_from_beginning(self):
        samples = make_samples(8)
        assembler = SegmentAssembler()
        device = "esp32-test"
        segment = "segment-retry"

        start_topic = segment_topic(device, segment, "start")
        start_payload = encode_payload(
            make_start(device, segment, samples)
        )

        chunk_topic = segment_topic(device, segment, "chunk")
        end_topic = segment_topic(device, segment, "end")

        # First transmission: start and first chunk only.
        assembler.consume(start_topic, start_payload)

        assembler.consume(
            chunk_topic,
            encode_payload(make_chunk(segment, 0, samples[:4])),
        )

        # Simulate interruption and retry.
        assembler.consume(start_topic, start_payload)

        # Retransmit all chunks.
        assembler.consume(
            chunk_topic,
            encode_payload(make_chunk(segment, 0, samples[:4])),
        )

        assembler.consume(
            chunk_topic,
            encode_payload(make_chunk(segment, 1, samples[4:])),
        )

        rows = assembler.consume(
            end_topic,
            encode_payload(make_end(segment, 2, 8)),
        )

        expected_rows = [
            [
                sample["sample_index"],
                sample["timestamp_us"],
                sample["emg_raw"],
                sample["emg_env"],
                sample["throat_adc"],
            ]
            for sample in samples
        ]

        self.assertEqual(rows, expected_rows)
        self.assertNotIn((device, segment), assembler.pending)

    def test_interrupted_retry_rejects_conflicting_chunk(self):
        samples = make_samples(8)
        assembler = SegmentAssembler()
        device = "esp32-test"
        segment = "segment-conflict-retry"

        start_topic = segment_topic(device, segment, "start")
        chunk_topic = segment_topic(device, segment, "chunk")

        start_payload = encode_payload(
            make_start(device, segment, samples)
        )

        # First transmission starts.
        assembler.consume(start_topic, start_payload)

        # First chunk is received.
        assembler.consume(
            chunk_topic,
            encode_payload(make_chunk(segment, 0, samples[:4])),
        )

        # Simulate retry with the same segment ID.
        assembler.consume(start_topic, start_payload)

        # Change one sample in the retransmitted chunk.
        changed_samples = [
            dict(sample) for sample in samples[:4]
        ]
        changed_samples[0]["emg_raw"] += 1

        # Conflicting retransmission must be rejected.
        with self.assertRaisesRegex(ValueError, "conflicting content"):
            assembler.consume(
                chunk_topic,
                encode_payload(
                    make_chunk(segment, 0, changed_samples)
                ),
            )

    def test_discontinuous_indexes_rejected(self):
        samples = make_samples(4)
        assembler = SegmentAssembler()
        device, segment = "esp32-test", "segment-index"

        assembler.consume(
            segment_topic(device, segment, "start"),
            encode_payload(make_start(device, segment, samples)),
        )

        bad = make_samples(4)
        bad[2]["sample_index"] += 1

        assembler.consume(
            segment_topic(device, segment, "chunk"),
            encode_payload(make_chunk(segment, 0, bad)),
        )

        with self.assertRaisesRegex(ValueError, "indexes are not continuous"):
            assembler.consume(
                segment_topic(device, segment, "end"),
                encode_payload(make_end(segment, 1, 4)),
            )

    def test_incomplete_segment_expires(self):
        current_time = [100.0]

        assembler = SegmentAssembler(
            pending_timeout_seconds=10,
            clock=lambda: current_time[0],
        )

        samples = make_samples(8)
        device = "esp32-test"
        segment = "segment-expiry"

        assembler.consume(
            segment_topic(device, segment, "start"),
            encode_payload(make_start(device, segment, samples)),
        )

        self.assertEqual(len(assembler.pending), 1)

        current_time[0] = 111.0

        expired = assembler.expire_pending()

        self.assertEqual(expired, [(device, segment)])
        self.assertEqual(len(assembler.pending), 0)

    def test_chunk_refreshes_incomplete_segment_timeout(self):
        current_time = [100.0]

        assembler = SegmentAssembler(
            pending_timeout_seconds=10,
            clock=lambda: current_time[0],
        )

        samples = make_samples(8)
        device = "esp32-test"
        segment = "segment-refresh"

        assembler.consume(
            segment_topic(device, segment, "start"),
            encode_payload(make_start(device, segment, samples)),
        )

        current_time[0] = 108.0

        assembler.consume(
            segment_topic(device, segment, "chunk"),
            encode_payload(make_chunk(segment, 0, samples[:4])),
        )

        current_time[0] = 115.0

        self.assertEqual(assembler.expire_pending(), [])
        self.assertEqual(len(assembler.pending), 1)

        current_time[0] = 119.0

        expired = assembler.expire_pending()

        self.assertEqual(expired, [(device, segment)])
        self.assertEqual(len(assembler.pending), 0)

    def test_pending_segment_capacity_limit(self):
        assembler = SegmentAssembler(max_pending_segments=1)

        samples = make_samples(4)
        device = "esp32-test"

        first_segment = "segment-one"

        assembler.consume(
            segment_topic(device, first_segment, "start"),
            encode_payload(make_start(device, first_segment, samples)),
        )

        second_segment = "segment-two"

        with self.assertRaisesRegex(
            ValueError, "too many pending segments"
        ):
            assembler.consume(
                segment_topic(device, second_segment, "start"),
                encode_payload(make_start(device, second_segment, samples)),
            )


if __name__ == "__main__":
    unittest.main()
