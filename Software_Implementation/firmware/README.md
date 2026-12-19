# ESP32 firmware files

These files are a reviewed working copy of the uploaded firmware. Keep the original repository backup.

Files to copy into the existing `esp32/esp32_code/` sketch folder after reviewing:
- `esp32_code.ino`
- `emg_capture.cpp` / `emg_capture.h`
- `utterance_detector.cpp` / `utterance_detector.h`
- `mqtt_segment_protocol.cpp` / `.h`
- `mqtt_transport_adapter.cpp` / `.h`

Retain the repository's existing `secrets.h`; it was not included in the uploaded source files and is not replaced here.

Optional MQTT requires the Arduino PubSubClient library and a local `mqtt_config.h` copied from `mqtt_config.example.h`. If either is absent, the transport adapter compiles to no-op stubs and MQTT publishing remains disabled.

The sketch's audio abort changes and PubSubClient integration have not been compiled against the user's exact Arduino-ESP32 toolchain. Compile and inspect the diff before flashing.
