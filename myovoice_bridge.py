
import time
import threading
import urllib.request
import json
import wave
import struct
import tempfile
import subprocess
import os

from collections import deque
from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

# ESP32 Wi-Fi address
ESP32_IP = os.getenv("ESP32_IP", "10.17.65.5")
ESP32_SENSOR_URL = f"http://{ESP32_IP}/sensors"
ESP32_AUDIO_URL = f"http://{ESP32_IP}/audio"

app = FastAPI(title="MyoVoice WiFi Backend")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

latest = {
    "throat": 0,
    "emg_env": 0,
    "emg_raw": 0,
    "connected": False
}

history = deque(maxlen=500)
data_lock = threading.Lock()
audio_lock = threading.Lock()

WORDS = {
    "HELLO": "Hello",
    "BYE": "Goodbye",
    "HI": "Hi",
    "YES": "Yes",
    "NO": "No",
    "WATER": "Water",
    "FOOD": "Food",
    "HELP": "Help"
}


class SpeakRequest(BaseModel):
    word: str


# Read sensor values from ESP32 over Wi-Fi
def read_esp32():
    while True:
        try:
            req = urllib.request.Request(
                ESP32_SENSOR_URL,
                headers={"Cache-Control": "no-cache"}
            )

            with urllib.request.urlopen(req, timeout=3) as response:
                data = json.loads(response.read().decode("utf-8"))

            sample = {
                "throat": int(data["throat"]),
                "emg_env": int(data["emg_env"]),
                "emg_raw": int(data["emg_raw"]),
                "time": time.time()
            }

            with data_lock:
                latest.update(sample)
                latest["connected"] = True
                history.append(sample)

        except Exception as error:
            print("ESP32 Wi-Fi sensor error:", error)

            with data_lock:
                latest["connected"] = False

        time.sleep(0.05)


@app.on_event("startup")
def startup():
    threading.Thread(
        target=read_esp32,
        daemon=True
    ).start()


# Health check
@app.get("/health")
def health():
    with data_lock:
        return {
            "status": "ok",
            "wifi_connected": latest["connected"],
            "esp32_ip": ESP32_IP
        }


# Latest sensor reading
@app.get("/api/v1/signal/latest")
def get_latest():
    with data_lock:
        return dict(latest)


# Sensor history for Flutter graphs
@app.get("/api/v1/history")
def get_history():
    with data_lock:
        return {"samples": list(history)}


# Generate mild spoken voice WAV using Windows speech
def generate_speech(text, output_path):
    safe_text = text.replace("'", "''")

    script = f"""
    Add-Type -AssemblyName System.Speech
    $synth = New-Object System.Speech.Synthesis.SpeechSynthesizer
    $synth.Rate = 0
    $synth.Volume = 85
    $synth.SetOutputToWaveFile('{output_path}')
    $synth.Speak('{safe_text}')
    $synth.Dispose()
    """

    subprocess.run(
        [
            "powershell",
            "-NoProfile",
            "-ExecutionPolicy", "Bypass",
            "-Command", script
        ],
        check=True,
        timeout=30,
        capture_output=True
    )


# Convert WAV into 16-bit, 16 kHz mono PCM
def prepare_audio(path):
    with wave.open(path, "rb") as wav:
        channels = wav.getnchannels()
        width = wav.getsampwidth()
        rate = wav.getframerate()
        frames = wav.readframes(wav.getnframes())

    if width != 2:
        raise ValueError("Expected 16-bit WAV audio")

    samples = list(struct.unpack(
        "<" + "h" * (len(frames) // 2),
        frames
    ))

    if channels == 2:
        samples = [
            (samples[i] + samples[i + 1]) // 2
            for i in range(0, len(samples), 2)
        ]
    elif channels != 1:
        raise ValueError("Unsupported audio channels")

    target_rate = 16000

    if rate != target_rate:
        output_length = int(len(samples) * target_rate / rate)
        resampled = []

        for i in range(output_length):
            position = i * rate / target_rate
            left = int(position)
            right = min(left + 1, len(samples) - 1)
            fraction = position - left

            value = (
                samples[left] * (1 - fraction)
                + samples[right] * fraction
            )

            resampled.append(int(value))

        samples = resampled

    return struct.pack(
        "<" + "h" * len(samples),
        *samples
    )


# Send PCM audio to ESP32 speaker
def send_audio(audio_data):
    req = urllib.request.Request(
        ESP32_AUDIO_URL,
        data=audio_data,
        headers={"Content-Type": "application/octet-stream"},
        method="POST"
    )

    with urllib.request.urlopen(req, timeout=60) as response:
        return response.read().decode("utf-8", errors="ignore")


# Speak a selected word
@app.post("/api/v1/speak")
def speak(request: SpeakRequest):
    word = request.word.strip().upper()

    if word not in WORDS:
        raise HTTPException(
            status_code=400,
            detail="Unsupported word"
        )

    try:
        with audio_lock:
            with tempfile.TemporaryDirectory() as folder:
                wav_path = os.path.join(folder, "speech.wav")

                generate_speech(WORDS[word], wav_path)
                audio_data = prepare_audio(wav_path)

                if not audio_data or len(audio_data) > 2000000:
                    raise ValueError("Invalid audio length")

                result = send_audio(audio_data)

        return {
            "success": True,
            "word": word,
            "esp32_response": result
        }

    except Exception as error:
        raise HTTPException(
            status_code=502,
            detail=f"Audio transfer failed: {error}"
        )


# Forward uploaded PCM recordings
@app.post("/api/v1/audio/{word}")
async def play_recording(word: str, request: Request):
    word = word.lower().strip()

    if word not in [
        "hello", "water", "food", "help",
        "goodbye", "yes", "no", "hi", "bye"
    ]:
        raise HTTPException(
            status_code=400,
            detail="Unsupported word"
        )

    audio_data = await request.body()

    if not audio_data or len(audio_data) > 2000000:
        raise HTTPException(
            status_code=400,
            detail="Invalid audio data"
        )

    try:
        with audio_lock:
            result = send_audio(audio_data)

        return {
            "success": True,
            "word": word,
            "esp32_response": result
        }

    except Exception as error:
        raise HTTPException(
            status_code=502,
            detail=f"ESP32 audio forwarding failed: {error}"
        )
