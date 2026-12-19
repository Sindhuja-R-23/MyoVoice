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
        chunks = [samples[i:i + chunk_size] for i in range(0, len(samples), chunk_size)]
        for index, chunk in enumerate(chunks):
            topic = segment_topic(device, segment, "chunk")
            payload = encode_payload(make_chunk(segment, index, chunk))
            assembler.consume(topic, payload)
            # MQTT QoS 1 may redeliver. Identical duplicate chunks are idempotent.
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
        rows = self.publish_simulated_segment(SegmentAssembler(), make_samples(5))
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
        assembler.consume(segment_topic(device, segment, "start"), encode_payload(make_start(device, segment, samples)))
        assembler.consume(segment_topic(device, segment, "chunk"), encode_payload(make_chunk(segment, 0, samples[:4])))
        with self.assertRaisesRegex(ValueError, "missing chunks"):
            assembler.consume(segment_topic(device, segment, "end"), encode_payload(make_end(segment, 2, 8)))

    def test_conflicting_duplicate_chunk_rejected(self):
        samples = make_samples(4)
        assembler = SegmentAssembler()
        device, segment = "esp32-test", "segment-duplicate"
        assembler.consume(segment_topic(device, segment, "start"), encode_payload(make_start(device, segment, samples)))
        assembler.consume(segment_topic(device, segment, "chunk"), encode_payload(make_chunk(segment, 0, samples)))
        changed = make_samples(4)
        changed[0]["emg_raw"] += 1
        with self.assertRaisesRegex(ValueError, "conflicting content"):
            assembler.consume(segment_topic(device, segment, "chunk"), encode_payload(make_chunk(segment, 0, changed)))


    def test_duplicate_start_and_end_are_idempotent(self):
        samples = make_samples(4)
        assembler = SegmentAssembler()
        device, segment = "esp32-test", "segment-qos1"
        start_topic = segment_topic(device, segment, "start")
        start_payload = encode_payload(make_start(device, segment, samples))
        assembler.consume(start_topic, start_payload)
        assembler.consume(start_topic, start_payload)
        chunk_topic = segment_topic(device, segment, "chunk")
        assembler.consume(chunk_topic, encode_payload(make_chunk(segment, 0, samples)))
        end_topic = segment_topic(device, segment, "end")
        end_payload = encode_payload(make_end(segment, 1, 4))
        rows = assembler.consume(end_topic, end_payload)
        self.assertEqual(len(rows), 4)
        self.assertIsNone(assembler.consume(end_topic, end_payload))

    def test_discontinuous_indexes_rejected(self):
        samples = make_samples(4)
        samples[2]["sample_index"] += 1
        assembler = SegmentAssembler()
        device, segment = "esp32-test", "segment-index"
        # Start metadata catches inconsistent first/last count only; chunk sequence is checked at end.
        samples[2]["sample_index"] -= 1
        assembler.consume(segment_topic(device, segment, "start"), encode_payload(make_start(device, segment, samples)))
        bad = make_samples(4)
        bad[2]["sample_index"] += 1
        assembler.consume(segment_topic(device, segment, "chunk"), encode_payload(make_chunk(segment, 0, bad)))
        with self.assertRaisesRegex(ValueError, "indexes are not continuous"):
            assembler.consume(segment_topic(device, segment, "end"), encode_payload(make_end(segment, 1, 4)))


if __name__ == "__main__":
    unittest.main()
