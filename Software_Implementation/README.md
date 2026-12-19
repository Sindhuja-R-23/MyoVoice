# MyoVoice — software-only implementation package

This package is based on the five ESP32 source files uploaded for review. It is a **working copy**; it does not overwrite the user's GitHub repository or local firmware. Review the diffs and compile with the target ESP32 Arduino core before flashing.

## Implemented in this package

### ESP32 firmware changes
- Segment samples now preserve `rawValue`, `envValue`, and `throatValue` in both pre-trigger history and active capture.
- Storage-busy attempts are counted and exposed through `/diagnostics` as `storage_busy_attempts`.
- The logger validates segment sample-index continuity, timestamp progression, and `lastIndex - firstIndex + 1 == sampleCount` before marking a segment verified.
- CSV serial export now uses the supervisor's required header:
  `sample_index,timestamp_us,emg_raw,emg_env,throat_adc`
- Detector candidate confirmation must remain above the activation threshold. The release threshold is used after activation for hysteresis.
- After a full quiet period, the detector re-arms immediately instead of waiting through a second quiet period.
- Audio queue operations have finite 20 ms polling waits and a 2-second enqueue deadline; the session has a clip-duration-derived deadline plus 60 seconds of grace; each I2S chunk has a 2-second deadline; I2S write timeout is passed as `50` milliseconds.
- HTTP abort/failure requests cleanup; the audio task resets the queue and reinitializes the I2S channel before printing `AUDIO_ABORT_CLEANED`.
- MQTT segment protocol/publisher and optional PubSubClient transport adapter were added. Completed segments are published from the logger task in bounded chunks, without allocating a second full segment buffer.

### MQTT protocol

Topics:
- `myovoice/v1/<device_id>/segments/<segment_id>/start`
- `myovoice/v1/<device_id>/segments/<segment_id>/chunk`
- `myovoice/v1/<device_id>/segments/<segment_id>/end`

Each chunk contains sample arrays in this exact order:
`[sample_index, timestamp_us, emg_raw, emg_env, throat_adc]`

The Python subscriber validates chunk order, sample count, index continuity, timestamps, duplicate messages, and writes completed segments to CSV. A simulated publisher can send a CSV capture through the same schema.

**Transport note:** the optional ESP32 adapter uses PubSubClient, whose outbound publish API is QoS 0. The receiver rejects incomplete segments rather than accepting partial data. If supervisor requirements later demand broker-confirmed QoS 1 delivery, switch the ESP32 adapter to a QoS-1-capable client or add an application-level acknowledgement/retry mechanism. Python simulator publishing uses QoS 1.

## Software tests

Requirements: CMake 3.16+, C++17 compiler, Python 3.10+.

```bash
cmake -S . -B build
cmake --build build
ctest --test-dir build --output-on-failure
python -m unittest discover -s tests/python -v
```

The C++ tests compile the actual `emg_capture.cpp`, `utterance_detector.cpp`, and MQTT protocol helper. `tests/mocks/Arduino.h` supplies a host-only ADC/clock/critical-section shim; it does not emulate ESP32 electrical behavior or FreeRTOS scheduling.

## Run the MQTT broker and Python bridge on Windows

1. Install the free Mosquitto broker and add its install folder to PATH.
2. From this package folder, run:
   `mosquitto -c mosquitto.conf -v`
3. In another terminal:
   `py -m pip install -r backend/requirements.txt`
4. Start the receiver:
   `py backend/mqtt_subscriber.py --host 127.0.0.1`
5. Publish a sample capture (once `tests/data/sample_segment.csv` is available):
   `py backend/mqtt_publisher_sim.py tests/data/sample_segment.csv --host 127.0.0.1`

The broker configuration listens on the local network with anonymous access for development. Use only on a trusted private network; do not expose port 1883 to the public internet. For ESP32 use, set `MYOVOICE_MQTT_HOST` to the PC's LAN IPv4 address, not `127.0.0.1`.

## Enable ESP32 MQTT publishing

1. Install the Arduino library **PubSubClient**.
2. Copy `firmware/mqtt_config.example.h` to `firmware/mqtt_config.h`.
3. Set `MYOVOICE_MQTT_HOST` to the PC's LAN IP address. Add username/password macros only if your broker requires them.
4. Keep `mqtt_config.h` and `secrets.h` out of Git commits.
5. Place the updated firmware `.ino`, `.cpp`, and `.h` files in the same Arduino sketch folder so the IDE compiles the new translation units.
6. Compile with the exact Arduino-ESP32 core version used by the project before flashing.

The ESP32 MQTT client is owned by the logger task because PubSubClient is not thread-safe. The logger periodically services reconnects and publishes a segment before releasing its capture storage. If MQTT is unavailable or a publish fails, it logs the failure and still releases the local segment so EMG capture does not remain blocked.

## ENV calibration workflow (no invented values)

Capture two CSV files with an `emg_env` column:
- REST trace: sensor at rest, no deliberate jaw/mouth activity.
- ACTIVE trace: repeated silently mouthed attempts with the intended electrode placement.

Then run:

```bash
python backend/env_calibration.py --rest rest.csv --active active.csv
```

The script reports REST P95 and ACTIVE P10 and only emits candidate activation/release thresholds when the measured distributions are sufficiently separated. It does not modify firmware. Repeat across placements/sessions and validate the candidates on the ESP32 before use.

## Not verified without the board

- ESP32 Arduino compilation against the exact installed core and library versions.
- Actual MyoWare/ENV/throat signal levels and threshold calibration.
- Actual sample rate, timestamp jitter, ADC noise, false-trigger rate, and closely spaced attempt behavior under FreeRTOS load.
- Physical I2S abort/retry, DMA/FIFO flush, and clean audio playback after an interrupted upload.
- Live ESP32-to-PC MQTT broker connection, Wi-Fi reconnect behavior, and end-to-end delivery.

Do not report these as completed until tested with the hardware and saved logs.
