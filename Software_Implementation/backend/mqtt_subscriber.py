
"""MQTT subscriber that validates and saves completed MyoVoice segments."""
from __future__ import annotations

import argparse
import threading
from pathlib import Path

from mqtt_protocol import SegmentAssembler, write_segment_csv


CLEANUP_INTERVAL_SECONDS = 5


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=1883)
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("received_segments"),
    )
    args = parser.parse_args()

    try:
        import paho.mqtt.client as mqtt
    except ImportError as exc:
        raise SystemExit(
            "Install dependencies first: "
            "python -m pip install -r requirements.txt"
        ) from exc

    assembler = SegmentAssembler(
        pending_timeout_seconds=30,
        max_pending_segments=128,
    )

    # Protect assembler state shared by MQTT and cleanup threads.
    assembler_lock = threading.Lock()

    stop_cleanup = threading.Event()

    def cleanup_worker() -> None:
        """Periodically remove incomplete, expired segments."""
        while not stop_cleanup.wait(CLEANUP_INTERVAL_SECONDS):
            with assembler_lock:
                expired = assembler.expire_pending()

            for device_id, segment_id in expired:
                print(
                    "INCOMPLETE_SEGMENT_EXPIRED: "
                    f"device={device_id}, segment={segment_id}"
                )

    cleanup_thread = threading.Thread(
        target=cleanup_worker,
        name="myovoice-segment-cleanup",
        daemon=True,
    )

    def on_connect(client, userdata, flags, reason_code, properties):
        if reason_code == 0:
            client.subscribe(
                "myovoice/v1/+/segments/+/+",
                qos=1,
            )
            print(
                "MQTT_CONNECTED; subscribed to "
                "myovoice/v1/+/segments/+/+"
            )
        else:
            print(f"MQTT_CONNECT_FAILED: {reason_code}")

    def on_message(client, userdata, message):
        try:
            with assembler_lock:
                rows = assembler.consume(
                    message.topic,
                    message.payload,
                )

            if rows is not None:
                parts = message.topic.split("/")
                device_id, segment_id = parts[2], parts[4]

                destination = (
                    args.output / f"{device_id}_{segment_id}.csv"
                )

                write_segment_csv(destination, rows)

                print(
                    f"SEGMENT_SAVED: {destination} "
                    f"({len(rows)} samples)"
                )

        except Exception as exc:
            print(
                f"MQTT_MESSAGE_REJECTED: "
                f"{message.topic}: {exc}"
            )

    client = mqtt.Client(
        mqtt.CallbackAPIVersion.VERSION2,
        client_id="myovoice-python-subscriber",
    )

    client.on_connect = on_connect
    client.on_message = on_message

    cleanup_thread.start()

    try:
        client.connect(args.host, args.port, keepalive=30)

        print(
            f"Connecting to MQTT broker "
            f"{args.host}:{args.port}"
        )

        print(
            "SEGMENT_CLEANUP_STARTED: "
            "interval=5 seconds, timeout=30 seconds"
        )

        client.loop_forever()

    except KeyboardInterrupt:
        print("MQTT subscriber stopping...")

    finally:
        stop_cleanup.set()
        cleanup_thread.join(timeout=2)

        client.disconnect()

        print("MQTT_SUBSCRIBER_STOPPED")


if __name__ == "__main__":
    main()
