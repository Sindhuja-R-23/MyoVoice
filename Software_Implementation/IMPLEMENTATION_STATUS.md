# MyoVoice software implementation status

## Changes made in this working package

| Area | Change | Validation |
|---|---|---|
| Segment structure | Added ENV and throat ADC fields to each stored sample | Native capture tests |
| Pre-trigger copy | Copies RAW, ENV and throat channels | Native capture tests |
| Active capture | Appends RAW, ENV and throat channels | Native capture tests |
| Busy storage | Counts attempts rejected while segment storage is occupied | Native capture tests + `/diagnostics` field |
| Capture integrity | Checks pre-trigger sample indexes and timestamp progression | Native capture tests |
| Segment logger | Validates sample count and sequential indexes/timestamps | Source contract checks; hardware serial export pending |
| CSV export | Emits the five requested columns | Source contract checks |
| Detector | Requires activation threshold through candidate confirmation; lower release threshold applies during ACTIVE; immediate re-arm after a completed quiet period | Native detector tests |
| Audio queue | Replaced indefinite queue waits with bounded waits and deadlines | Static source checks |
| I2S write | Uses `50` milliseconds directly | Static source check |
| Audio cleanup | Audio task owns queue reset and I2S disable/enable cleanup; reports `AUDIO_ABORT_CLEANED` on success | Static source checks only |
| MQTT schema | Start/chunk/end segment protocol, chunk validation and streaming publisher | Native C++ protocol tests + Python assembler tests |
| ESP32 MQTT | Optional PubSubClient transport and logger-task publishing integration | Host stub compile only; ESP32 toolchain/broker test pending |
| Python bridge | MQTT subscriber saves validated segments as CSV; CSV simulator publishes test segments | Python unit tests; real broker test pending |
| ENV calibration | Offline percentile analysis for measured REST and ACTIVE CSV traces; no hard-coded threshold values | Python unit tests using synthetic traces |

## Test results in this environment

- CMake C++ build: successful.
- CTest: 3 executables passed.
- Internal C++ test groups: 5 detector + 2 capture + 3 MQTT protocol = 10 groups.
- Python unit tests: 15 passed.
- Python syntax compilation: successful.
- AddressSanitizer + UndefinedBehaviorSanitizer: all 3 C++ test executables passed.

These tests use native host compilation and mocked Arduino ADC/clock functions. They do not compile or run the full `.ino` against the exact Arduino-ESP32 board package.

## Still pending because the hardware/toolchain or full application files were not supplied

1. Compile the complete ESP32 sketch using the project's exact Arduino-ESP32 core, `secrets.h`, and installed libraries.
2. Confirm PubSubClient API compatibility in that toolchain and test the actual broker connection. The adapter uses QoS 0 outbound; use a QoS-1-capable transport if the supervisor requires broker-confirmed delivery.
3. Run the physical audio interruption/retry test and verify no residual DMA/FIFO audio after `AUDIO_ABORT_CLEANED`.
4. Calibrate ENV from actual REST and silently mouthed attempts. The calibration tool can calculate candidates only after real traces exist.
5. Measure actual capture rate, timestamp gaps, false triggers, missed attempts, and throat-mic signal quality.
6. Inspect and integrate the full Python recognition backend and Flutter application. Their source files were not included in the uploaded five-file firmware set, so this package supplies a standalone MQTT receiver/simulator rather than changing unprovided application code.
7. Run the local Mosquitto broker test on the user's Windows PC. Mosquitto and paho-mqtt were not installed in the current test environment.

Do not mark these pending items as completed in a supervisor report until evidence is collected.
