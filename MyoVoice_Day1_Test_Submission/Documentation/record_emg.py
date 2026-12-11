"""
MyoVoice Day 1 - 60-second EMG trace recorder
Usage:
    python record_emg.py --port COM3 --baud 460800 --duration 60

Close Arduino Serial Monitor before running this script.
The ESP32 firmware must print:
    TRACE_START
    index,timestamp_us,raw,env
followed by CSV rows.
"""
import argparse
import csv
import time
from datetime import datetime
from pathlib import Path

import serial


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--port", default="COM3", help="ESP32 serial port, e.g. COM3")
    parser.add_argument("--baud", type=int, default=460800)
    parser.add_argument("--duration", type=float, default=60.0)
    parser.add_argument("--out", default=".", help="Output folder")
    args = parser.parse_args()

    out_dir = Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)
    stamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    csv_path = out_dir / f"myovoice_emg_{stamp}.csv"
    log_path = out_dir / f"myovoice_emg_{stamp}_status.txt"

    print(f"Opening {args.port} at {args.baud} baud.")
    print("Make sure Arduino Serial Monitor is CLOSED.")
    print("Waiting for TRACE_START from ESP32...")

    rows = 0
    bad_lines = 0
    first_index = None
    last_index = None
    first_timestamp = None
    last_timestamp = None
    start_wall = None
    deadline = time.monotonic() + 45.0

    try:
        with serial.Serial(args.port, args.baud, timeout=1) as ser, \
             csv_path.open("w", newline="", encoding="utf-8") as csv_file:
            writer = csv.writer(csv_file)
            writer.writerow(["sample_index", "timestamp_us", "raw", "env"])
            csv_file.flush()

            # Opening the serial port may reset an ESP32. Wait for its marker.
            while time.monotonic() < deadline:
                line = ser.readline().decode("utf-8", errors="replace").strip()
                if line == "TRACE_START":
                    print("Trace marker received.")
                    break
            else:
                raise TimeoutError(
                    "TRACE_START was not received. Check firmware upload, COM port, "
                    "baud rate, and that the logger task starts."
                )

            # Consume the CSV header (or skip non-data lines until a valid row).
            start_wall = time.monotonic()
            end_time = start_wall + args.duration
            print(f"Recording for {args.duration:.0f} seconds...")

            while time.monotonic() < end_time:
                line = ser.readline().decode("utf-8", errors="replace").strip()
                if not line:
                    continue
                parts = line.split(",")
                if len(parts) != 4:
                    continue
                try:
                    index, timestamp_us, raw, env = map(int, parts)
                except ValueError:
                    # Ignore the CSV header or other diagnostic text.
                    continue

                writer.writerow([index, timestamp_us, raw, env])
                rows += 1
                if first_index is None:
                    first_index = index
                    first_timestamp = timestamp_us
                last_index = index
                last_timestamp = timestamp_us

                if rows % 250 == 0:
                    csv_file.flush()
                    print(f"Captured {rows} samples...", end="\r")

            csv_file.flush()

        elapsed = args.duration
        missing = 0 if rows < 2 else max(0, (last_index - first_index + 1) - rows)
        effective_rate = 0.0
        if rows >= 2 and last_timestamp > first_timestamp:
            # Timestamp wraps are handled by unsigned 32-bit subtraction.
            span_us = (last_timestamp - first_timestamp) & 0xFFFFFFFF
            if span_us > 0:
                effective_rate = (rows - 1) * 1_000_000.0 / span_us

        with log_path.open("w", encoding="utf-8") as f:
            f.write(f"CSV file: {csv_path.name}\n")
            f.write(f"Requested duration: {elapsed:.3f} s\n")
            f.write(f"Rows recorded: {rows}\n")
            f.write(f"First sample index: {first_index}\n")
            f.write(f"Last sample index: {last_index}\n")
            f.write(f"Missing indices within received stream: {missing}\n")
            f.write(f"Estimated effective rate: {effective_rate:.2f} samples/s\n")
            f.write("Note: this recorder cannot count samples dropped before the logger queue; "
                    "compare sample-index gaps and firmware queue-drop count separately.\n")

        print("\nRecording finished.")
        print(f"CSV: {csv_path.resolve()}")
        print(f"Summary: {log_path.resolve()}")
        print(f"Rows: {rows}")
        print(f"Estimated rate: {effective_rate:.2f} samples/s")
        print(f"Missing sample indices in received data: {missing}")
        if rows < 2:
            print("WARNING: Too few samples; this trace is not valid for Day 1.")
    except serial.SerialException as exc:
        print(f"Serial error: {exc}")
        print("Check the COM port and close Arduino Serial Monitor.")
        raise SystemExit(1)
    except TimeoutError as exc:
        print(exc)
        raise SystemExit(1)


if __name__ == "__main__":
    main()
