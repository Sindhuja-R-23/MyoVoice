
import time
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
segment_id = "duplicate-test-001"

samples = read_csv(
    Path("..") / "tests" / "data" / "sample_segment.csv"
)

client = mqtt.Client(
    mqtt.CallbackAPIVersion.VERSION2,
    client_id="myovoice-duplicate-test"
)

client.connect("127.0.0.1", 1883, keepalive=30)
client.loop_start()

try:
    chunks = [
        samples[i:i + 3]
        for i in range(0, len(samples), 3)
    ]

    messages = [
        (
            segment_topic(device_id, segment_id, "start"),
            make_start(device_id, segment_id, samples),
        )
    ]

    for index, chunk in enumerate(chunks):
        messages.append((
            segment_topic(device_id, segment_id, "chunk"),
            make_chunk(segment_id, index, chunk),
        ))

    messages.append((
        segment_topic(device_id, segment_id, "end"),
        make_end(segment_id, len(chunks), len(samples)),
    ))

    for attempt in range(2):
        print(f"Sending complete segment: attempt {attempt + 1}")

        for topic, payload in messages:
            info = client.publish(
                topic,
                encode_payload(payload),
                qos=1
            )
            info.wait_for_publish()

        time.sleep(0.5)

    print("DUPLICATE_TEST_PUBLISH_COMPLETE")

finally:
    client.loop_stop()
    client.disconnect()
