from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[2]


class FirmwareContractTests(unittest.TestCase):
    def test_i2s_timeout_is_milliseconds(self):
        source = (ROOT / "firmware/esp32_code/esp32_code.ino").read_text()
        match = re.search(r"i2s_channel_write\s*\((.*?)\);", source, re.S)
        self.assertIsNotNone(match)
        args = [part.strip() for part in match.group(1).split(",")]
        self.assertEqual(args[-1], "50")

    def test_audio_queue_sends_have_three_arguments(self):
        source = (ROOT / "firmware/esp32_code/esp32_code.ino").read_text()
        for match in re.finditer(r"xQueueSend\s*\((.*?)\)", source, re.S):
            args = [part.strip() for part in match.group(1).split(",")]
            self.assertEqual(len(args), 3, f"unexpected xQueueSend arguments: {args}")

    def test_segment_struct_and_csv_have_all_three_channels(self):
        header = (ROOT / "firmware/emg_capture.h").read_text()
        capture = (ROOT / "firmware/emg_capture.cpp").read_text()
        sketch = (ROOT / "firmware/esp32_code/esp32_code.ino").read_text()
        for field in ("rawValue", "envValue", "throatValue"):
            self.assertIn(field, header)
            self.assertIn(f"segmentSample.{field} = sample.{field}", capture)
            self.assertIn(f"utteranceBuffer[i].{field} = current.{field}", capture)
        self.assertIn("sample_index,timestamp_us,emg_raw,emg_env,throat_adc", sketch)

    def test_rejected_audio_request_cannot_abort_an_existing_session(self):
        source = (ROOT / "firmware/esp32_code/esp32_code.ino").read_text()
        self.assertIn("volatile bool audioRequestAccepted = false", source)
        self.assertIn("if (!audioRequestAccepted)", source)
        self.assertIn("if (audioRequestAccepted)", source)

    def test_mqtt_segment_publisher_is_connected_to_logger(self):
        source = (ROOT / "firmware/esp32_code/esp32_code.ino").read_text()
        self.assertIn("myoMqttTransportBegin()", source)
        self.assertIn("myoMqttTransportLoop()", source)
        self.assertIn("myoMqttPublishSegmentFromReader(", source)
        self.assertIn("readSegmentSamplesForMqtt", source)

    def test_audio_abort_has_task_owned_cleanup_and_finite_waits(self):
        source = (ROOT / "firmware/esp32_code/esp32_code.ino").read_text()
        self.assertIn('Serial.println("AUDIO_ABORT_CLEANED")', source)
        self.assertIn("xQueueReset(audioQueue)", source)
        self.assertNotIn("portMAX_DELAY", source[source.index("bool enqueueAudioChunk"):source.index("RAW AUDIO RECEIVE CALLBACK")])
        self.assertIn("AUDIO_QUEUE_DEADLINE_MS", source)
        self.assertIn("AUDIO_I2S_CHUNK_DEADLINE_MS", source)


if __name__ == "__main__":
    unittest.main()
