
#include <Arduino.h>
#include <WiFi.h>
#include <WebServer.h>
#include <driver/i2s_std.h>
#include "secrets.h"

// =====================================
// 1. WIFI SETTINGS
// Credentials are stored locally in secrets.h (do not upload it).
// =====================================

WebServer server(80);

// =====================================
// 2. SENSOR PINS
// =====================================

const int throatPin = 36;
const int emgEnvPin = 35;
const int emgRawPin = 34;

// =====================================
// 3. MAX98357A I2S SETTINGS
// =====================================

#define I2S_BCLK 26
#define I2S_LRC  25
#define I2S_DIN  27

#define AUDIO_SAMPLE_RATE 16000
#define MAX_AUDIO_BYTES 2000000

i2s_chan_handle_t txHandle = NULL;
bool speakerReady = false;

// =====================================
// 4. AUDIO RECEIVE STATUS
// =====================================

bool audioReceiveOK = false;
bool audioReceiveComplete = false;

size_t audioBytesReceived = 0;
size_t audioExpectedBytes = 0;

// =====================================
// 5. INITIALIZE SPEAKER
// =====================================

void setupSpeaker() {

  i2s_chan_config_t channelConfig =
      I2S_CHANNEL_DEFAULT_CONFIG(
          I2S_NUM_0,
          I2S_ROLE_MASTER
      );

  if (i2s_new_channel(
          &channelConfig,
          &txHandle,
          NULL) != ESP_OK) {

    Serial.println("I2S channel creation failed");
    return;
  }

  i2s_std_config_t config = {

    .clk_cfg = I2S_STD_CLK_DEFAULT_CONFIG(
        AUDIO_SAMPLE_RATE
    ),

    .slot_cfg = I2S_STD_PHILIPS_SLOT_DEFAULT_CONFIG(
        I2S_DATA_BIT_WIDTH_16BIT,
        I2S_SLOT_MODE_MONO
    ),

    .gpio_cfg = {
      .mclk = I2S_GPIO_UNUSED,
      .bclk = (gpio_num_t)I2S_BCLK,
      .ws = (gpio_num_t)I2S_LRC,
      .dout = (gpio_num_t)I2S_DIN,
      .din = I2S_GPIO_UNUSED,

      .invert_flags = {
        .mclk_inv = false,
        .bclk_inv = false,
        .ws_inv = false
      }
    }
  };

  config.slot_cfg.slot_mask = I2S_STD_SLOT_LEFT;

  if (i2s_channel_init_std_mode(
          txHandle,
          &config) != ESP_OK) {

    Serial.println("I2S initialization failed");
    return;
  }

  if (i2s_channel_enable(txHandle) != ESP_OK) {

    Serial.println("I2S enable failed");
    return;
  }

  speakerReady = true;

  Serial.println("SPEAKER_READY");
}

// =====================================
// 6. SENSOR ENDPOINT
// =====================================

void handleSensors() {

  int throat = analogRead(throatPin);
  int emgEnv = analogRead(emgEnvPin);
  int emgRaw = analogRead(emgRawPin);

  String json = "{";

  json += "\"throat\":" + String(throat) + ",";
  json += "\"emg_env\":" + String(emgEnv) + ",";
  json += "\"emg_raw\":" + String(emgRaw);

  json += "}";

  server.send(
      200,
      "application/json",
      json
  );
}

// =====================================
// 7. RAW AUDIO RECEIVE CALLBACK
// =====================================

void handleAudioRaw() {
  Serial.println("RAW CALLBACK CALLED");

  HTTPRaw &raw = server.raw();

  // A new audio request has started
  if (raw.status == RAW_START) {

    audioReceiveOK = true;
    audioReceiveComplete = false;

    audioBytesReceived = 0;
    audioExpectedBytes = 0;

    int contentLength = server.clientContentLength();

    if (!speakerReady ||
        contentLength <= 0 ||
        contentLength > MAX_AUDIO_BYTES ||
        (contentLength % 2 != 0)) {

      audioReceiveOK = false;

      Serial.println("Invalid audio request");
      return;
    }

    audioExpectedBytes = (size_t)contentLength;

    Serial.println("AUDIO_RECEIVE_STARTED");

    Serial.printf(
        "Expected bytes: %u\n",
        (unsigned)audioExpectedBytes
    );
  }

  // Incoming audio data
  else if (raw.status == RAW_WRITE) {

    if (!audioReceiveOK) {
      return;
    }

    size_t offset = 0;

    // Ensure the complete chunk is written to I2S
    while (offset < raw.currentSize) {

      size_t written = 0;

      esp_err_t result = i2s_channel_write(
          txHandle,
          raw.buf + offset,
          raw.currentSize - offset,
          &written,
          portMAX_DELAY
      );

      if (result != ESP_OK || written == 0) {

        audioReceiveOK = false;

        Serial.println("I2S audio write failed");
        return;
      }

      offset += written;
    }

    audioBytesReceived += raw.currentSize;
  }

  // All audio data has arrived
  else if (raw.status == RAW_END) {

    audioReceiveComplete = true;

    Serial.println("AUDIO_RECEIVE_FINISHED");
  }

  // Request was interrupted
  else if (raw.status == RAW_ABORTED) {

    audioReceiveOK = false;
    audioReceiveComplete = false;

    Serial.println("AUDIO_RECEIVE_ABORTED");
  }
}

// =====================================
// 8. AUDIO HTTP RESPONSE HANDLER
// =====================================

void handleAudio() {

  if (!speakerReady) {

    server.send(
        503,
        "text/plain",
        "Speaker not ready"
    );

    return;
  }

  if (!audioReceiveOK ||
      !audioReceiveComplete ||
      audioBytesReceived == 0 ||
      audioBytesReceived != audioExpectedBytes) {

    Serial.println("AUDIO_RECEIVE_FAILED");

    server.send(
        400,
        "text/plain",
        "Audio receive failed"
    );

    return;
  }

  Serial.println("AUDIO_PLAYED");

  Serial.printf(
      "Received bytes: %u\n",
      (unsigned)audioBytesReceived
  );

  server.send(
      200,
      "text/plain",
      "AUDIO_PLAYED"
  );
}

// =====================================
// 9. WIFI CONNECTION
// =====================================

void connectWiFi() {

  WiFi.mode(WIFI_STA);

  WiFi.begin(
      WIFI_SSID,
      WIFI_PASSWORD
  );

  Serial.println("Connecting to WiFi...");

  while (WiFi.status() != WL_CONNECTED) {

    delay(500);
    Serial.print(".");
  }

  Serial.println();

  Serial.println("WIFI_CONNECTED");

  Serial.print("ESP32 IP ADDRESS: ");
  Serial.println(WiFi.localIP());
}

// =====================================
// 10. SETUP
// =====================================

void setup() {

  Serial.begin(115200);

  analogReadResolution(12);

  // Initialize speaker
  setupSpeaker();

  // Connect Wi-Fi
  connectWiFi();

  // Enable raw request-body handling
  server.collectAllHeaders();

  // Sensor endpoint
  server.on(
      "/sensors",
      HTTP_GET,
      handleSensors
  );

  // Audio endpoint:
  // First function sends the HTTP response.
  // Second function receives the raw binary audio.
  server.on(
      "/audio",
      HTTP_POST,
      handleAudio,
      handleAudioRaw
  );

  // Root endpoint
  server.on("/", HTTP_GET, []() {

    server.send(
        200,
        "text/plain",
        "MyoVoice ESP32 is running"
    );
  });

  server.begin();

  Serial.println("MYOVOICE_SERVER_READY");
}

// =====================================
// 11. MAIN LOOP
// =====================================

void loop() {

  server.handleClient();

  int throat = analogRead(throatPin);
  int emgEnv = analogRead(emgEnvPin);
  int emgRaw = analogRead(emgRawPin);

  Serial.print("THROAT:");
  Serial.print(throat);

  Serial.print(" | EMG_ENV:");
  Serial.print(emgEnv);

  Serial.print(" | EMG_RAW:");
  Serial.println(emgRaw);

  delay(100);
}
