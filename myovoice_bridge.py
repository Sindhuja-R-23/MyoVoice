
import serial
import threading
import time
import re
import wave
import struct
import tempfile
import subprocess
import os
import urllib.request

from collections import deque

from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel


# =========================================
# 1. FASTAPI CONFIGURATION
# =========================================

app = FastAPI(title="MyoVoice Backend")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


# =========================================
# 2. HARDWARE CONFIGURATION
# =========================================

PORT = "COM7"

# Must match Serial.begin(115200) in ESP32 code
BAUD = 115200

ESP32_AUDIO_URL = "http://172.17.109.5/audio"

MAX_AUDIO_BYTES = 2_000_000

MANUAL_WORDS = [
    "hello",
    "water",
    "food",
    "help",
    "goodbye",
    "yes",
    "no",
]

WORDS = {
    "HELLO": "Hello",
    "BYE": "Goodbye",
    "HI": "Hi",
    "YES": "Yes",
    "NO": "No",
}


# =========================================
# 3. SENSOR DATA STORAGE
# =========================================

latest = {
    "throat": 0,
    "emg_env": 0,
    "emg_raw": 0,
    "connected": False,
}

history = deque(maxlen=500)

# Protects sensor values and history
data_lock = threading.Lock()

# Protects physical serial communication
serial_lock = threading.Lock()

# Prevents simultaneous audio requests
audio_lock = threading.Lock()

# Pauses sensor reading during serial speech
pause_reader = threading.Event()

esp = None


# ESP32 serial output format:
# THROAT:123 | EMG_ENV:456 | EMG_RAW:789

SENSOR_PATTERN = re.compile(
    r"THROAT:(\d+)\s*\|\s*EMG_ENV:(\d+)\s*\|\s*EMG_RAW:(\d+)"
)


# =========================================
# 4. REQUEST MODEL
# =========================================

class SpeakRequest(BaseModel):
    word: str


# =========================================
# 5. WINDOWS TEXT TO SPEECH
# =========================================

def generate_speech(text, output_path):

    safe_text = text.replace("'", "''")

    script = f"""
    Add-Type -AssemblyName System.Speech

    $synth = New-Object System.Speech.Synthesis.SpeechSynthesizer

    $synth.Rate = 0
    $synth.Volume = 100

    $synth.SetOutputToWaveFile('{output_path}')
    $synth.Speak('{safe_text}')

    $synth.Dispose()
    """

    subprocess.run(
        [
            "powershell",
            "-NoProfile",
            "-ExecutionPolicy",
            "Bypass",
            "-Command",
            script,
        ],
        check=True,
        timeout=30,
        capture_output=True,
    )


# =========================================
# 6. WAV TO 16 KHZ MONO PCM
# =========================================

def prepare_audio(path):

    with wave.open(path, "rb") as wav:

        channels = wav.getnchannels()
        sample_width = wav.getsampwidth()
        sample_rate = wav.getframerate()

        frames = wav.readframes(wav.getnframes())

    if sample_width != 2:
        raise ValueError("Expected 16-bit audio")

    samples = list(
        struct.unpack(
            "<" + "h" * (len(frames) // 2),
            frames,
        )
    )

    if channels == 2:

        samples = [
            (samples[i] + samples[i + 1]) // 2
            for i in range(0, len(samples), 2)
        ]

    elif channels != 1:
        raise ValueError("Unsupported audio channel count")

    if not samples:
        raise ValueError("Audio file contains no samples")

    target_rate = 16000

    if sample_rate != target_rate:

        output_length = int(
            len(samples) * target_rate / sample_rate
        )

        resampled = []

        for i in range(output_length):

            position = i * sample_rate / target_rate

            left = int(position)
            right = min(left + 1, len(samples) - 1)

            fraction = position - left

            value = (
                samples[left] * (1 - fraction)
                + samples[right] * fraction
            )

            resampled.append(
                max(-32768, min(32767, int(value)))
            )

        samples = resampled

    return struct.pack(
        "<" + "h" * len(samples),
        *samples,
    )


# =========================================
# 7. ESP32 SENSOR READER
# =========================================

def read_esp32():

    global esp

    print("Starting ESP32 sensor reader...")

    while True:

        try:

            # Connect to ESP32
            if esp is None or not esp.is_open:

                with serial_lock:

                    if esp is None or not esp.is_open:

                        esp = serial.Serial(
                            PORT,
                            BAUD,
                            timeout=0.1,
                            write_timeout=10,
                        )

                print("ESP32 serial port opened:", PORT)

                time.sleep(2)

            # Pause sensor reader during serial speech
            if pause_reader.is_set():

                time.sleep(0.02)
                continue

            # Read one serial line
            with serial_lock:

                if pause_reader.is_set():
                    continue

                line = esp.readline().decode(
                    "utf-8",
                    errors="ignore",
                ).strip()

            if not line:
                continue

            # Match sensor output
            match = SENSOR_PATTERN.search(line)

            if not match:
                continue

            throat, emg_env, emg_raw = map(
                int,
                match.groups(),
            )

            sample = {
                "throat": throat,
                "emg_env": emg_env,
                "emg_raw": emg_raw,
                "time": time.time(),
            }

            # Update sensor values safely
            with data_lock:

                latest.update(sample)
                latest["connected"] = True

                history.append(sample)

        except Exception as error:

            print("ESP32 serial error:", error)

            with data_lock:
                latest["connected"] = False

            try:

                with serial_lock:

                    if esp is not None and esp.is_open:
                        esp.close()

            except Exception:
                pass

            esp = None

            time.sleep(2)


# =========================================
# 8. STARTUP
# =========================================

@app.on_event("startup")
def startup():

    threading.Thread(
        target=read_esp32,
        daemon=True,
    ).start()


# =========================================
# 9. HEALTH API
# =========================================

@app.get("/health")
def health():

    with data_lock:

        return {
            "status": "ok",
            "serial_connected": latest["connected"],
        }


# =========================================
# 10. LATEST SENSOR API
# =========================================

@app.get("/api/v1/signal/latest")
def get_latest():

    with data_lock:

        return dict(latest)


# =========================================
# 11. SENSOR HISTORY API
# =========================================

@app.get("/api/v1/history")
def get_history():

    with data_lock:

        return {
            "samples": list(history),
        }


# =========================================
# 12. EXISTING SERIAL SPEECH API
# =========================================

@app.post("/api/v1/speak")
def speak(request: SpeakRequest):

    global esp

    word = request.word.strip().upper()

    if word not in WORDS:

        raise HTTPException(
            status_code=400,
            detail="Supported words: HELLO, BYE, HI, YES, NO",
        )

    with audio_lock:

        pause_reader.set()

        try:

            with tempfile.TemporaryDirectory() as folder:

                wav_path = os.path.join(folder, "speech.wav")

                generate_speech(
                    WORDS[word],
                    wav_path,
                )

                audio_data = prepare_audio(wav_path)

                if not audio_data or len(audio_data) > MAX_AUDIO_BYTES:

                    raise HTTPException(
                        status_code=400,
                        detail="Invalid audio length",
                    )

                with serial_lock:

                    if esp is None or not esp.is_open:

                        raise HTTPException(
                            status_code=503,
                            detail="ESP32 is not connected",
                        )

                    esp.reset_input_buffer()

                    header = f"AUDIO:{len(audio_data)}\n".encode()

                    esp.write(header)
                    esp.flush()

                    deadline = time.time() + 10
                    ready = False

                    while time.time() < deadline:

                        response = esp.readline().decode(
                            "utf-8",
                            errors="ignore",
                        ).strip()

                        if response == "AUDIO_RECEIVING":

                            ready = True
                            break

                        if response.startswith("ERROR:"):
                            raise RuntimeError(response)

                    if not ready:

                        raise RuntimeError(
                            "ESP32 did not acknowledge audio"
                        )

                    chunk_size = 1024

                    for start in range(
                        0,
                        len(audio_data),
                        chunk_size,
                    ):

                        esp.write(
                            audio_data[start:start + chunk_size]
                        )

                    esp.flush()

                    deadline = time.time() + 60
                    played = False

                    while time.time() < deadline:

                        response = esp.readline().decode(
                            "utf-8",
                            errors="ignore",
                        ).strip()

                        if response == "AUDIO_PLAYED":

                            played = True
                            break

                        if response.startswith("ERROR:"):
                            raise RuntimeError(response)

                    if not played:

                        raise RuntimeError(
                            "Speaker playback timed out"
                        )

                return {
                    "success": True,
                    "word": word,
                    "message": f"Speaker played {word}",
                }

        except HTTPException:
            raise

        except Exception as error:

            raise HTTPException(
                status_code=500,
                detail=str(error),
            )

        finally:

            pause_reader.clear()


# =========================================
# 13. MANUAL WI-FI SPEAKER API
# =========================================

@app.post("/api/v1/audio/{word}")
async def play_recording(word: str, request: Request):

    word = word.lower().strip()

    if word not in MANUAL_WORDS:

        raise HTTPException(
            status_code=400,
            detail="Unsupported word",
        )

    audio_data = await request.body()

    if not audio_data or len(audio_data) > MAX_AUDIO_BYTES:

        raise HTTPException(
            status_code=400,
            detail="Invalid audio data",
        )

    try:

        req = urllib.request.Request(
            ESP32_AUDIO_URL,
            data=audio_data,
            headers={
                "Content-Type": "application/octet-stream",
            },
            method="POST",
        )

        with audio_lock:

            with urllib.request.urlopen(
                req,
                timeout=60,
            ) as response:

                esp_response = response.read().decode(
                    "utf-8",
                    errors="ignore",
                )

        return {
            "success": True,
            "word": word,
            "message": f"Sent {word} to ESP32",
            "esp32_response": esp_response,
        }

    except Exception as error:

        raise HTTPException(
            status_code=502,
            detail=f"ESP32 audio forwarding failed: {error}",
        )
