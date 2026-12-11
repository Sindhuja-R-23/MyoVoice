# MyoVoice Hardware Integration

## 1. Overview

MyoVoice is an AI-assisted wearable neckband for assistive communication. This directory documents the hardware configuration and firmware used for EMG and throat-signal acquisition.

## 2. Hardware Components

- ESP32 development board
- MyoWare 2.0 EMG sensor
- Throat microphone
- MAX98357A I2S audio amplifier
- Speaker

## 3. Firmware Development Environment

| Item | Configuration |
|---|---|
| IDE | Arduino IDE 2.3.10 |
| Board | ESP32 Dev Module |
| Serial port | COM3 |
| Serial baud rate | 115200 |
| Firmware language | C++ |
| Network | Wi-Fi |
| RTOS | FreeRTOS |

## 4. ESP32 Pin Configuration

| Component | Signal | ESP32 GPIO |
|---|---|---|
| Throat microphone | Analog input | GPIO 36 |
| EMG sensor | ENV output | GPIO 35 |
| EMG sensor | RAW output | GPIO 34 |
| MAX98357A | BCLK | GPIO 26 |
| MAX98357A | LRC / WS | GPIO 25 |
| MAX98357A | DIN | GPIO 27 |

Verify physical wiring against the manufacturer's documentation before powering connected sensors.

## 5. Firmware Architecture

The current firmware includes:

- EMG capture task
- Network handling task
- Sensor HTTP endpoint
- Raw audio HTTP receive callback
- I2S speaker initialization

**Pending:** A separate audio playback task. The current raw audio callback still writes directly to I2S.

## 6. EMG Acquisition Configuration

| Parameter | Configuration |
|---|---|
| RAW channel | GPIO 34 |
| ENV channel | GPIO 35 |
| Target sampling interval | 1 ms |
| Target sampling rate | 1000 samples/second |
| Buffer type | Fixed-size circular buffer |
| Buffer capacity | 256 samples |
| Sample index | uint32_t |
| Timestamp | micros() |
| Overrun counter | Implemented |

The 1000 samples/second value is the target, not a verified measured rate.

The current buffer overwrites its oldest sample when full. Trigger-based pre-trigger recording is still pending.

## 7. Test Results

| Test | Status |
|---|---|
| ESP32 firmware upload | Passed |
| Wi-Fi connection | Passed |
| Web server startup | Passed |
| Sensor HTTP endpoint | Passed |
| Changing sensor readings | Observed |
| 60-second idle capture | Pending |
| Capture during HTTP requests | Pending |
| Capture during PCM playback | Pending |
| Effective sampling rate measurement | Pending |
| Timing gap analysis | Pending |
| Overrun analysis | Pending |

## 8. Safety

- Follow the manufacturer's sensor power requirements.
- Never exceed ESP32 GPIO input voltage limits.
- Use suitable isolation and battery-powered arrangements for body-connected measurements.
- Verify all connections before powering the hardware.