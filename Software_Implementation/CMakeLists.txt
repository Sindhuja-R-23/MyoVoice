
cmake_minimum_required(VERSION 3.16)
project(MyoVoiceSoftwareTests LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# ============================================================
# UTTERANCE DETECTOR TESTS
# Uses the actual ESP32 firmware implementation
# ============================================================

add_executable(test_utterance_detector
    firmware/esp32_code/utterance_detector.cpp
    tests/cpp/test_utterance_detector.cpp
)

target_include_directories(test_utterance_detector PRIVATE
    firmware/esp32_code
    tests/mocks
)

# ============================================================
# MQTT SEGMENT PROTOCOL TESTS
# ============================================================

add_executable(test_mqtt_segment_protocol
    firmware/esp32_code/mqtt_segment_protocol.cpp
    firmware/esp32_code/mqtt_transport_adapter.cpp
    tests/cpp/test_mqtt_segment_protocol.cpp
)

target_include_directories(test_mqtt_segment_protocol PRIVATE
    firmware/esp32_code
    tests/mocks
)

# ============================================================
# MQTT DEADLINE TESTS
# ============================================================

add_executable(test_mqtt_deadline
    tests/cpp/test_mqtt_deadline.cpp
)

target_include_directories(test_mqtt_deadline PRIVATE
    firmware/esp32_code
)

# ============================================================
# EMG CAPTURE TESTS
# ============================================================

add_executable(test_emg_capture
    firmware/esp32_code/emg_capture.cpp
    tests/mocks/arduino_mock.cpp
    tests/cpp/test_emg_capture.cpp
)

target_include_directories(test_emg_capture PRIVATE
    firmware/esp32_code
    tests/mocks
)

# ============================================================
# COMPILER WARNINGS
# ============================================================

if(MSVC)
    target_compile_options(test_utterance_detector PRIVATE /W4 /permissive-)
    target_compile_options(test_emg_capture PRIVATE /W4 /permissive-)
    target_compile_options(test_mqtt_segment_protocol PRIVATE /W4 /permissive-)
    target_compile_options(test_mqtt_deadline PRIVATE /W4 /permissive-)
else()
    target_compile_options(test_utterance_detector PRIVATE
        -Wall -Wextra -Wpedantic -Wconversion
    )
    target_compile_options(test_emg_capture PRIVATE
        -Wall -Wextra -Wpedantic -Wconversion
    )
    target_compile_options(test_mqtt_segment_protocol PRIVATE
        -Wall -Wextra -Wpedantic -Wconversion
    )
    target_compile_options(test_mqtt_deadline PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion
    )
endif()

# ============================================================
# REGISTER TESTS
# ============================================================

enable_testing()

add_test(NAME utterance_detector COMMAND test_utterance_detector)
add_test(NAME emg_capture COMMAND test_emg_capture)
add_test(NAME mqtt_segment_protocol COMMAND test_mqtt_segment_protocol)
add_test(NAME mqtt_deadline COMMAND test_mqtt_deadline)
