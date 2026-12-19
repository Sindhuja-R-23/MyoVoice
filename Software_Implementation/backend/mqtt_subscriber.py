"""MQTT subscriber that validates and saves completed MyoVoice segments."""
from __future__ import annotations

import argparse
from pathlib import Path

from mqtt_protocol import SegmentAssembler, write_segment_csv


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=1883)
    parser.add_argument("--output", type=Path, default=Path("received_segments"))
    args = parser.parse_args()

    try:
        import paho.mqtt.client as mqtt
    except ImportError as exc:
        raise SystemExit("Install dependencies first: python -m pip install -r requirements.txt") from exc

    assembler = SegmentAssembler()

    def on_connect(client, userdata, flags, reason_code, properties):
        if reason_code == 0:
            client.subscribe("myovoice/v1/+/segments/+/+", qos=1)
            print("MQTT_CONNECTED; subscribed to myovoice/v1/+/segments/+/+")
        else:
            print(f"MQTT_CONNECT_FAILED: {reason_code}")

    def on_message(client, userdata, message):
        try:
            rows = assembler.consume(message.topic, message.payload)
            if rows is not None:
                parts = message.topic.split("/")
                device_id, segment_id = parts[2], parts[4]
                destination = args.output / f"{device_id}_{segment_id}.csv"
                write_segment_csv(destination, rows)
                print(f"SEGMENT_SAVED: {destination} ({len(rows)} samples)")
        except Exception as exc:  # malformed data is rejected, not silently accepted
            print(f"MQTT_MESSAGE_REJECTED: {message.topic}: {exc}")

    client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2, client_id="myovoice-python-subscriber")
    client.on_connect = on_connect
    client.on_message = on_message
    client.connect(args.host, args.port, keepalive=30)
    print(f"Connecting to MQTT broker {args.host}:{args.port}")
    client.loop_forever()


if __name__ == "__main__":
    main()
