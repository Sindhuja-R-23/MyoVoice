
import paho.mqtt.client as mqtt

from mqtt_protocol import (
    make_start,
    make_chunk,
    make_end,
    encode_payload,
    segment_topic,
)
from mqtt_publisher_sim import read_csv
from pathlib import Path

device_id = "esp32-sim-01"
segment_id = "missing-chunk-test-001"

samples = read_csv(
    Path("..") / "tests" / "data" / "sample_segment.csv"
)

client = mqtt.Client(
    mqtt.CallbackAPIVersion.VERSION2,
    client_id="myovoice-missing-chunk-test"
)

client.connect("127.0.0.1", 1883, keepalive=30)
client.loop_start()

try:
    # Send segment start
    start = make_start(device_id, segment_id, samples)
    client.publish(
        segment_topic(device_id, segment_id, "start"),
        encode_payload(start),
        qos=1
    ).wait_for_publish()

    # Send chunk 0
    chunk0 = make_chunk(segment_id, 0, samples[:3])
    client.publish(
        segment_topic(device_id, segment_id, "chunk"),
        encode_payload(chunk0),
        qos=1
    ).wait_for_publish()

    # Intentionally skip chunk 1 and send chunk 2
    chunk2 = make_chunk(segment_id, 2, samples[6:])
    client.publish(
        segment_topic(device_id, segment_id, "chunk"),
        encode_payload(chunk2),
        qos=1
    ).wait_for_publish()

    # Announce that 3 chunks should have arrived
    end = make_end(segment_id, 3, len(samples))
    client.publish(
        segment_topic(device_id, segment_id, "end"),
        encode_payload(end),
        qos=1
    ).wait_for_publish()

    print("MISSING_CHUNK_TEST_PUBLISHED")

finally:
    client.loop_stop()
    client.disconnect()
