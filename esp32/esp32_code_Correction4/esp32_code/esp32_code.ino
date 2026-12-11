#include <Arduino.h>
#include <WiFi.h>
#include <WebServer.h>
#include <driver/i2s_std.h>
#include <string.h>

#include "emg_capture.h"
#include "secrets.h"

// =====================================
// 1. WIFI AND SERVER
// =====================================

WebServer server(80);

// =====================================
// 2. SENSOR PINS
// =====================================

const int throatPin = 36;
const int emgEnvPin = 35;
const int emgRawPin = 34;

// =====================================
// 3. I2S SPEAKER SETTINGS
// =====================================

#define I2S_BCLK 26
#define I2S_LRC  25
#define I2S_DIN  27

#define AUDIO_SAMPLE_RATE 16000
#define MAX_AUDIO_BYTES 2000000

i2s_chan_handle_t txHandle = NULL;
bool speakerReady = false;

// =====================================
// 4. FREERTOS TASKS
// =====================================

TaskHandle_t captureTaskHandle = NULL;
TaskHandle_t networkTaskHandle = NULL;
TaskHandle_t audioTaskHandle = NULL;
// EMG trace logging
TaskHandle_t loggerTaskHandle = NULL;

#define TRACE_QUEUE_LENGTH 512

QueueHandle_t traceQueue = NULL;

volatile uint32_t traceDroppedSamples = 0;

const TickType_t EMG_SAMPLE_INTERVAL = pdMS_TO_TICKS(1);

// =====================================
// 5. AUDIO QUEUE
// =====================================

#define AUDIO_CHUNK_SIZE 512
#define AUDIO_QUEUE_LENGTH 8

struct AudioChunk {
  size_t length;
  uint8_t data[AUDIO_CHUNK_SIZE];
};

QueueHandle_t audioQueue = NULL;

static uint8_t audioStaging[AUDIO_CHUNK_SIZE];
static size_t audioStagingLength = 0;

volatile bool audioPlaybackComplete = true;
volatile bool audioPlaybackError = false;
volatile bool audioAbortRequested = false;


// =====================================
// 6. AUDIO RECEIVE STATUS
// =====================================

bool audioReceiveOK = false;
bool audioReceiveComplete = false;
volatile bool audioUploadActive = false;

size_t audioBytesReceived = 0;
size_t audioExpectedBytes = 0;

// =====================================
// 7. SPEAKER INITIALIZATION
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
// 8. SENSOR HTTP ENDPOINT
// =====================================
void handleSensors() {



    EMGSample latestSample;

    // Get the latest stored EMG sample
    if (emgCopyBuffer(&latestSample, 1) != 1) {
        server.send(
            503,
            "text/plain",
            "EMG data not available"
        );
        return;
    }

    // Keep the existing throat sensor reading
    int throat = latestSample.throatValue;

    String json = "{";

    json += "\"throat\":" + String(throat) + ",";
    json += "\"emg_env\":" + String(latestSample.envValue) + ",";
    json += "\"emg_raw\":" + String(latestSample.rawValue);

    json += "}";

    server.send(
        200,
        "application/json",
        json
    );
}
// Diagnostics endpoint
void handleDiagnostics() {

    uint32_t bufferOverruns = emgGetOverrunCount();
    uint32_t traceDrops = traceDroppedSamples;

    String json = "{";

    json += "\"buffer_overruns\":" + String(bufferOverruns) + ",";
    json += "\"trace_dropped_samples\":" + String(traceDrops);

    json += "}";

    server.send(200, "application/json", json);
}
// =====================================
// 9. AUDIO QUEUE HELPER
// =====================================

bool enqueueAudioChunk(
    const uint8_t *data,
    size_t length
) {

  if (audioQueue == NULL ||
      length == 0 ||
      length > AUDIO_CHUNK_SIZE) {

    return false;
  }

  AudioChunk chunk;

  chunk.length = length;

  memcpy(
      chunk.data,
      data,
      length
  );

  // Wait briefly for queue space.
  // Stop waiting if an abort is requested.
  while (!audioAbortRequested) {

    if (xQueueSend(
            audioQueue,
            &chunk,
            pdMS_TO_TICKS(20)) == pdTRUE) {

      return true;
    }
  }

  return false;
}


// =====================================
// 10. AUDIO PLAYBACK TASK
// =====================================

void audioTask(void *parameter) {

  AudioChunk chunk;

  while (true) {

    // This task alone stops/restarts I2S and clears the audio queue.
    if (audioAbortRequested) {

      esp_err_t disableResult = i2s_channel_disable(txHandle);

      // Discard chunks that were waiting to be played.
      xQueueReset(audioQueue);

      if (disableResult == ESP_OK) {

        esp_err_t enableResult = i2s_channel_enable(txHandle);

        if (enableResult == ESP_OK) {
          audioPlaybackError = false;
          audioPlaybackComplete = true;
          Serial.println("AUDIO_ABORT_CLEANED");
        } else {
          audioPlaybackError = true;
          audioPlaybackComplete = false;
          Serial.println("AUDIO_ABORT_I2S_REENABLE_FAILED");
        }

      } else {
        audioPlaybackError = true;
        audioPlaybackComplete = false;
        Serial.println("AUDIO_ABORT_I2S_DISABLE_FAILED");
      }

      // Release the start lock only after cleanup was attempted.
      audioAbortRequested = false;
      continue;
    }

    // Check for abort regularly while waiting for audio.
    if (xQueueReceive(
            audioQueue,
            &chunk,
            pdMS_TO_TICKS(20)) == pdTRUE) {

      if (audioAbortRequested) {
        continue;
      }

      // End-of-audio marker.
      if (chunk.length == 0) {
        audioPlaybackComplete = true;
        Serial.println("AUDIO_PLAYBACK_FINISHED");
        continue;
      }

      size_t offset = 0;

      while (offset < chunk.length) {

        if (audioAbortRequested) {
          break;
        }

        size_t written = 0;

        esp_err_t result = i2s_channel_write(
            txHandle,
            chunk.data + offset,
            chunk.length - offset,
            &written,
            pdMS_TO_TICKS(50)
        );

        // Retry a timed-out write, unless an abort was requested.
        if (result == ESP_ERR_TIMEOUT && written == 0) {
          continue;
        }

        if (result != ESP_OK || written == 0) {
          audioPlaybackError = true;
          Serial.println("I2S audio write failed");
          break;
        }

        offset += written;
      }
    }
  }
}

// =====================================
// 11. RAW AUDIO RECEIVE CALLBACK
// =====================================

void handleAudioRaw() {

  HTTPRaw &raw = server.raw();

  // -----------------------------------
  // START
  // -----------------------------------

  if (raw.status == RAW_START) {
    // Reject new uploads while abort cleanup is pending.
if (audioAbortRequested) {
  Serial.println("Audio abort cleanup in progress");
  return;
}

    audioReceiveOK = false;
    audioReceiveComplete = false;

    audioBytesReceived = 0;
    audioExpectedBytes = 0;

    audioStagingLength = 0;

    int contentLength = server.clientContentLength();

    if (!speakerReady ||
        audioQueue == NULL ||
        contentLength <= 0 ||
        contentLength > MAX_AUDIO_BYTES ||
        (contentLength % 2 != 0) ||
        !audioPlaybackComplete) {

      Serial.println("Invalid or busy audio request");

      return;
    }

    // Start with an empty queue after the previous playback has completed.
    xQueueReset(audioQueue);

    audioExpectedBytes = (size_t)contentLength;
    audioUploadActive = true;

    audioPlaybackError = false;
    audioPlaybackComplete = false;

    audioReceiveOK = true;

    Serial.println("AUDIO_RECEIVE_STARTED");

    Serial.printf(
        "Expected bytes: %u\n",
        (unsigned)audioExpectedBytes
    );
  }

  // -----------------------------------
  // RECEIVE AUDIO
  // -----------------------------------

  else if (raw.status == RAW_WRITE) {

    if (!audioReceiveOK) {
      return;
    }

    for (size_t i = 0; i < raw.currentSize; i++) {

      audioStaging[audioStagingLength++] = raw.buf[i];

      if (audioStagingLength == AUDIO_CHUNK_SIZE) {

        if (!enqueueAudioChunk(
                audioStaging,
                audioStagingLength)) {

          audioReceiveOK = false;

          Serial.println("Audio queue failed");

          return;
        }

        audioStagingLength = 0;
      }
    }

    audioBytesReceived += raw.currentSize;
  }

  // -----------------------------------
  // END
  // -----------------------------------

  else if (raw.status == RAW_END) {

    if (!audioReceiveOK ||
        audioBytesReceived != audioExpectedBytes ||
        audioStagingLength % 2 != 0) {

      audioReceiveOK = false;

      if (audioUploadActive) {
        audioUploadActive = false;
        audioAbortRequested = true;
      }

      Serial.println("Incomplete audio data");

      return;
    }

    // Queue the final partial chunk.
    if (audioStagingLength > 0) {

      if (!enqueueAudioChunk(
              audioStaging,
              audioStagingLength)) {

        audioReceiveOK = false;

        Serial.println("Final audio chunk failed");

        return;
      }

      audioStagingLength = 0;
    }

    // Send end marker without waiting forever.
AudioChunk endMarker;
endMarker.length = 0;

bool markerSent = false;

while (!audioAbortRequested) {

  if (xQueueSend(
          audioQueue,
          &endMarker,
          pdMS_TO_TICKS(20)) == pdTRUE) {

    markerSent = true;
    break;
  }
}

if (!markerSent) {

  audioReceiveOK = false;

  Serial.println("Audio end marker cancelled");

  return;
}

    audioUploadActive = false;
    audioReceiveComplete = true;

    Serial.println("AUDIO_RECEIVE_FINISHED");
  }

 // -----------------------------------
// ABORT
// -----------------------------------

else if (raw.status == RAW_ABORTED) {

    audioReceiveOK = false;
    audioReceiveComplete = false;
    audioStagingLength = 0;

    if (audioUploadActive) {
      audioUploadActive = false;
      audioAbortRequested = true;
      Serial.println("AUDIO_ABORT_REQUESTED");
    }

    Serial.println("AUDIO_RECEIVE_ABORTED");
  }
}

// =====================================
// 12. AUDIO HTTP RESPONSE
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

  Serial.println("AUDIO_QUEUED");

  server.send(
      200,
      "text/plain",
      "AUDIO_QUEUED"
  );
}

// =====================================
// 13. WIFI CONNECTION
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
// 14. EMG CAPTURE TASK
// =====================================

void captureTask(void *parameter) {

  emgCaptureBegin(
    emgRawPin,
    emgEnvPin,
    throatPin
);

  TickType_t lastWakeTime = xTaskGetTickCount();

  while (true) {

    emgCaptureSample();
    EMGSample latestSample;

if (emgCopyBuffer(&latestSample, 1) == 1) {
  if (xQueueSend(traceQueue, &latestSample, 0) != pdTRUE) {
    traceDroppedSamples++;
  }
}

    vTaskDelayUntil(
        &lastWakeTime,
        EMG_SAMPLE_INTERVAL
    );
  }
}
// EMG trace logger task
void loggerTask(void *parameter) {
  EMGSample sample;

  Serial.println("TRACE_START");
  Serial.println("index,timestamp_us,raw,env");

  while (true) {
    if (xQueueReceive(traceQueue, &sample, portMAX_DELAY) == pdTRUE) {
      Serial.printf(
        "%lu,%lu,%u,%u\n",
        (unsigned long)sample.sampleIndex,
        (unsigned long)sample.timestampUs,
        sample.rawValue,
        sample.envValue
      );
    }
  }
}
// =====================================
// 15. NETWORK TASK
// =====================================

void networkTask(void *parameter) {

  while (true) {

    server.handleClient();

    vTaskDelay(pdMS_TO_TICKS(2));
  }
}

// =====================================
// 16. SETUP
// =====================================

void setup() {

 Serial.begin(460800);

  analogReadResolution(12);
  // Create EMG trace queue
traceQueue = xQueueCreate(
    TRACE_QUEUE_LENGTH,
    sizeof(EMGSample)
);

if (traceQueue == NULL) {
  Serial.println("Trace queue creation failed");
}

  // Initialize speaker.
  setupSpeaker();

  // Create audio queue.
  if (speakerReady) {

    audioQueue = xQueueCreate(
        AUDIO_QUEUE_LENGTH,
        sizeof(AudioChunk)
    );

    if (audioQueue == NULL) {

      Serial.println("Audio queue creation failed");

    } else {

      BaseType_t result = xTaskCreate(
          audioTask,
          "Audio Playback",
          4096,
          NULL,
          2,
          &audioTaskHandle
      );

      if (result != pdPASS) {

        Serial.println("Audio task creation failed");

        vQueueDelete(audioQueue);

        audioQueue = NULL;
      }
    }
  }

  // Connect Wi-Fi.
  connectWiFi();

  server.collectAllHeaders();

  // Sensor endpoint.
  server.on(
      "/sensors",
      HTTP_GET,
      handleSensors
  );
  server.on(
    "/diagnostics",
    HTTP_GET,
    handleDiagnostics
);

  // Audio endpoint.
  server.on(
      "/audio",
      HTTP_POST,
      handleAudio,
      handleAudioRaw
  );

  // Root endpoint.
  server.on("/", HTTP_GET, []() {

    server.send(
        200,
        "text/plain",
        "MyoVoice ESP32 is running"
    );
  });

  server.begin();

  Serial.println("MYOVOICE_SERVER_READY");
  // Start EMG trace logger task
if (traceQueue != NULL) {
  BaseType_t loggerResult = xTaskCreate(
      loggerTask,
      "EMG Logger",
      4096,
      NULL,
      1,
      &loggerTaskHandle
  );

  if (loggerResult != pdPASS) {
    Serial.println("Logger task creation failed");
  }
}

  // Start EMG capture task.
  BaseType_t captureResult = xTaskCreate(
      captureTask,
      "EMG Capture",
      4096,
      NULL,
      3,
      &captureTaskHandle
  );

  if (captureResult != pdPASS) {
    Serial.println("EMG capture task creation failed");
  }

  // Start network task.
  BaseType_t networkResult = xTaskCreate(
      networkTask,
      "Network",
      4096,
      NULL,
      2,
      &networkTaskHandle
  );

  if (networkResult != pdPASS) {
    Serial.println("Network task creation failed");
  }
}

// =====================================
// 17. MAIN LOOP
// =====================================

void loop() {

  vTaskDelay(pdMS_TO_TICKS(1000));
}