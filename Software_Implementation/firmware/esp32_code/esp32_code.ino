#include <Arduino.h>
#include <WiFi.h>
#include <WebServer.h>
#include <driver/i2s_std.h>
#include <string.h>
#include <esp_system.h>

#include "emg_capture.h"
#include "utterance_detector.h"
#include "mqtt_segment_protocol.h"
#include "mqtt_transport_adapter.h"
#include "secrets.h"
#if __has_include("mqtt_config.h")
#include "mqtt_config.h"
#include "mqtt_deadline.h"
#endif
#ifndef MYOVOICE_MQTT_DEVICE_ID
#define MYOVOICE_MQTT_DEVICE_ID "myovoice-esp32"
#endif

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
#define I2S_LRC 25
#define I2S_DIN 27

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
volatile uint32_t mqttPublishFailureCount = 0;
uint32_t mqttBootSessionId = 0;
// =====================================
// UTTERANCE DETECTOR CONFIGURATION
// =====================================

UtteranceConfig utteranceConfig = {
    0,    // ENV threshold - set after calibration
    50,   // Activation confirmation (ms)
    300,  // Quiet period (ms)
    5000, // Maximum duration (ms)
    0     // Release threshold - set after calibration
};

const TickType_t EMG_SAMPLE_INTERVAL = pdMS_TO_TICKS(1);

// =====================================
// 5. AUDIO QUEUE
// =====================================

#define AUDIO_CHUNK_SIZE 512
#define AUDIO_STAGING_SIZE 256
#define AUDIO_QUEUE_LENGTH 8

struct AudioChunk {
  size_t length;
  uint8_t data[AUDIO_CHUNK_SIZE];
};

QueueHandle_t audioQueue = NULL;

static uint8_t audioStaging[AUDIO_STAGING_SIZE];
static size_t audioStagingLength = 0;

volatile bool audioPlaybackComplete = true;
volatile bool audioPlaybackError = false;
volatile bool audioAbortRequested = false;
volatile bool audioAbortCleaned = true;
volatile bool audioPlaybackActive = false;
volatile bool audioSessionActive = false;
volatile bool audioReceiveOK = false;
volatile bool audioReceiveComplete = false;
volatile bool audioRequestAccepted = false;

uint32_t audioSessionStartedMs = 0;
uint32_t audioSessionDeadlineMs = 0;

// Each queue operation and each I2S chunk has a finite deadline.
static const uint32_t AUDIO_QUEUE_DEADLINE_MS = 2000;
static const uint32_t AUDIO_I2S_CHUNK_DEADLINE_MS = 2000;
static const uint32_t AUDIO_SESSION_GRACE_MS = 60000;
static const TickType_t AUDIO_QUEUE_POLL_TICKS = pdMS_TO_TICKS(20);

// =====================================
// 6. AUDIO RECEIVE STATUS
// =====================================

size_t audioBytesReceived = 0;
size_t audioExpectedBytes = 0;

// =====================================
// 7. SPEAKER INITIALIZATION
// =====================================

void setupSpeaker() {

  i2s_chan_config_t channelConfig =
    I2S_CHANNEL_DEFAULT_CONFIG(
      I2S_NUM_0,
      I2S_ROLE_MASTER);

  if (i2s_new_channel(
        &channelConfig,
        &txHandle,
        NULL)
      != ESP_OK) {

    Serial.println("I2S channel creation failed");
    return;
  }

  i2s_std_config_t config = {

    .clk_cfg = I2S_STD_CLK_DEFAULT_CONFIG(
      AUDIO_SAMPLE_RATE),

    .slot_cfg = I2S_STD_PHILIPS_SLOT_DEFAULT_CONFIG(
      I2S_DATA_BIT_WIDTH_16BIT,
      I2S_SLOT_MODE_MONO),

    .gpio_cfg = {
      .mclk = I2S_GPIO_UNUSED,
      .bclk = (gpio_num_t)I2S_BCLK,
      .ws = (gpio_num_t)I2S_LRC,
      .dout = (gpio_num_t)I2S_DIN,
      .din = I2S_GPIO_UNUSED,

      .invert_flags = {
        .mclk_inv = false,
        .bclk_inv = false,
        .ws_inv = false } }
  };

  config.slot_cfg.slot_mask = I2S_STD_SLOT_LEFT;

  if (i2s_channel_init_std_mode(
        txHandle,
        &config)
      != ESP_OK) {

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
      "EMG data not available");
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
    json);
}
// Diagnostics endpoint
void handleDiagnostics() {

  uint32_t bufferOverruns = emgGetOverrunCount();
  uint32_t traceDrops = traceDroppedSamples;
  uint32_t segmentOverflows = emgGetSegmentOverflowCount();
  bool captureError = emgHasUtteranceError();

  String json = "{";

  json += "\"buffer_overruns\":" + String(bufferOverruns) + ",";
  json += "\"trace_dropped_samples\":" + String(traceDrops) + ",";
  json += "\"segment_overflows\":" + String(segmentOverflows) + ",";
  json += "\"storage_busy_attempts\":" + String(emgGetBusyAttemptCount()) + ",";
  json += "\"audio_playback_error\":" + String(audioPlaybackError ? "true" : "false") + ",";
  json += "\"audio_playback_active\":" + String(audioPlaybackActive ? "true" : "false") + ",";
  json += "\"audio_abort_cleaned\":" + String(audioAbortCleaned ? "true" : "false") + ",";
  json += "\"mqtt_connected\":" + String(myoMqttTransportIsConnected() ? "true" : "false") + ",";
  json += "\"mqtt_publish_failures\":" + String(mqttPublishFailureCount) + ",";
  json += "\"capture_error\":" + String(captureError ? "true" : "false");

  json += "}";

  server.send(200, "application/json", json);
}
// =====================================
// 9. AUDIO QUEUE HELPER AND ABORT REQUEST
// =====================================

void requestAudioAbort(const char *reason) {
  audioReceiveOK = false;
  audioReceiveComplete = false;
  audioRequestAccepted = false;
  audioSessionActive = false;
  audioPlaybackError = true;
  audioAbortCleaned = false;
  audioAbortRequested = true;

  if (reason != NULL) {
    Serial.printf("AUDIO_ABORT_REQUESTED: %s\n", reason);
  }
}

bool enqueueAudioChunk(const uint8_t *data, size_t length) {
  if (audioQueue == NULL || data == NULL || length == 0 ||
      length > AUDIO_CHUNK_SIZE || audioAbortRequested) {
    return false;
  }

  AudioChunk chunk;
  chunk.length = length;
  memcpy(chunk.data, data, length);

  const uint32_t startedMs = millis();
  while ((uint32_t)(millis() - startedMs) < AUDIO_QUEUE_DEADLINE_MS) {
    if (audioAbortRequested) return false;
    if (xQueueSend(audioQueue, &chunk, AUDIO_QUEUE_POLL_TICKS) == pdTRUE) {
      return true;
    }
  }

  requestAudioAbort("AUDIO_QUEUE_ENQUEUE_DEADLINE_EXCEEDED");
  return false;
}

bool enqueueAudioEndMarker() {
  if (audioQueue == NULL || audioAbortRequested) return false;

  AudioChunk endMarker;
  endMarker.length = 0;

  const uint32_t startedMs = millis();
  while ((uint32_t)(millis() - startedMs) < AUDIO_QUEUE_DEADLINE_MS) {
    if (audioAbortRequested) return false;
    if (xQueueSend(audioQueue, &endMarker, AUDIO_QUEUE_POLL_TICKS) == pdTRUE) {
      return true;
    }
  }

  requestAudioAbort("AUDIO_END_MARKER_DEADLINE_EXCEEDED");
  return false;
}

// =====================================
// 10. AUDIO PLAYBACK TASK
// =====================================

void audioTask(void *parameter) {
  AudioChunk chunk;

  while (true) {
    // Cleanup is deliberately owned by the audio task. The HTTP callback
    // only requests abort; this task stops playback and clears queued data.
    if (audioAbortRequested) {
      // Only the audio task touches the I2S channel during abort cleanup.
      // Missing resources or any failed cleanup operation leave the pipeline
      // locked so a new upload cannot start with uncertain/stale audio state.
      bool cleanupOK = true;

      if (audioQueue == NULL) {
        cleanupOK = false;
      } else if (xQueueReset(audioQueue) != pdPASS) {
        cleanupOK = false;
      }

      if (txHandle == NULL) {
        cleanupOK = false;
      } else {
        const esp_err_t disableResult = i2s_channel_disable(txHandle);
        if (disableResult != ESP_OK) {
          cleanupOK = false;
        } else {
          // Re-enable only after a successful disable.
          if (i2s_channel_enable(txHandle) != ESP_OK) {
            cleanupOK = false;
          }
        }
      }

      audioPlaybackActive = false;
      audioSessionActive = false;
      audioAbortCleaned = cleanupOK;
      audioPlaybackComplete = cleanupOK;

      // The abort request is consumed once. On failure, the false cleanup
      // and completion flags keep RAW_START from accepting another upload.
      audioAbortRequested = false;

      if (cleanupOK) {
        Serial.println("AUDIO_ABORT_CLEANED");
      } else {
        audioPlaybackError = true;
        Serial.println("AUDIO_ABORT_CLEANUP_FAILED");
      }
      continue;
    }

    if (audioSessionActive &&
        (uint32_t)(millis() - audioSessionStartedMs) >= audioSessionDeadlineMs) {
      requestAudioAbort("AUDIO_SESSION_DEADLINE_EXCEEDED");
      continue;
    }

    if (audioQueue == NULL ||
        xQueueReceive(audioQueue, &chunk, AUDIO_QUEUE_POLL_TICKS) != pdTRUE) {
      continue;
    }

    if (audioAbortRequested) continue;

    // End-of-audio marker: all queued PCM bytes have been written.
    if (chunk.length == 0) {
      audioPlaybackActive = false;
      audioSessionActive = false;
      audioPlaybackComplete = true;
      Serial.println("AUDIO_PLAYBACK_FINISHED");
      continue;
    }

    audioPlaybackActive = true;
    size_t offset = 0;
    const uint32_t chunkStartedMs = millis();

    while (offset < chunk.length) {
      if (audioAbortRequested) break;
      if (audioSessionActive &&
          (uint32_t)(millis() - audioSessionStartedMs) >= audioSessionDeadlineMs) {
        requestAudioAbort("AUDIO_SESSION_DEADLINE_EXCEEDED");
        break;
      }

      if ((uint32_t)(millis() - chunkStartedMs) >=
          AUDIO_I2S_CHUNK_DEADLINE_MS) {
        requestAudioAbort("AUDIO_I2S_CHUNK_DEADLINE_EXCEEDED");
        break;
      }

      if (txHandle == NULL) {
        requestAudioAbort("I2S_CHANNEL_UNAVAILABLE");
        break;
      }

      size_t written = 0;
      // ESP-IDF i2s_channel_write timeout is milliseconds, not FreeRTOS ticks.
      esp_err_t result = i2s_channel_write(
        txHandle,
        chunk.data + offset,
        chunk.length - offset,
        &written,
        50
      );

      if (result == ESP_ERR_TIMEOUT || (result == ESP_OK && written == 0)) {
        taskYIELD();
        continue;
      }

      if (result != ESP_OK) {
        audioPlaybackError = true;
        requestAudioAbort("I2S_WRITE_FAILED");
        break;
      }

      offset += written;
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

    // Validate ownership and resources before changing shared session state.
    // A rejected request must not reset counters or flags belonging to a
    // currently accepted upload or an audio session that is still playing.
    const int contentLength = server.clientContentLength();

    if (!speakerReady || txHandle == NULL || audioQueue == NULL ||
        contentLength <= 0 || contentLength > MAX_AUDIO_BYTES ||
        (contentLength % 2 != 0) || !audioPlaybackComplete ||
        !audioAbortCleaned || audioAbortRequested ||
        audioSessionActive || audioRequestAccepted) {

      Serial.println("Invalid or busy audio request");
      return;
    }

    // This request has passed validation and now owns the audio pipeline.
    audioRequestAccepted = false;
    audioReceiveOK = false;
    audioReceiveComplete = false;
    audioBytesReceived = 0;
    audioExpectedBytes = 0;
    audioStagingLength = 0;

    if (xQueueReset(audioQueue) != pdPASS) {
      audioPlaybackError = true;
      audioPlaybackComplete = false;
      audioAbortCleaned = false;
      Serial.println("AUDIO_QUEUE_RESET_FAILED");
      return;
    }

    audioExpectedBytes = (size_t)contentLength;
    audioSessionStartedMs = millis();
    // 16-bit mono PCM at 16 kHz consumes 32,000 bytes/second. Allow
    // the nominal clip duration plus a 60-second network/playback margin.
    audioSessionDeadlineMs =
      static_cast<uint32_t>((audioExpectedBytes * 1000ULL) / 32000ULL) +
      AUDIO_SESSION_GRACE_MS;
    audioSessionActive = true;

    // Queue reset succeeded; the fresh session can now be accepted.
    audioPlaybackError = false;
    audioPlaybackComplete = false;
    audioPlaybackActive = false;
    audioAbortCleaned = true;

    audioReceiveOK = true;
    audioRequestAccepted = true;

    Serial.println("AUDIO_RECEIVE_STARTED");

    Serial.printf(
      "Expected bytes: %u\n",
      (unsigned)audioExpectedBytes);
  }

  // -----------------------------------
  // RECEIVE AUDIO
  // -----------------------------------

  else if (raw.status == RAW_WRITE) {

    if (!audioRequestAccepted || !audioReceiveOK) {
      return;
    }
    if ((uint32_t)(millis() - audioSessionStartedMs) >= audioSessionDeadlineMs) {
      requestAudioAbort("AUDIO_UPLOAD_DEADLINE_EXCEEDED");
      audioStagingLength = 0;
      return;
    }

    for (size_t i = 0; i < raw.currentSize; i++) {

      audioStaging[audioStagingLength++] = raw.buf[i];

      if (audioStagingLength == AUDIO_STAGING_SIZE) {

        if (!enqueueAudioChunk(
              audioStaging,
              audioStagingLength)) {

          requestAudioAbort("AUDIO_QUEUE_FAILED_DURING_UPLOAD");
          audioStagingLength = 0;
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

    if (!audioRequestAccepted) {
      // Invalid/busy requests do not own this audio session.
      Serial.println("AUDIO_END_IGNORED: REQUEST_NOT_ACCEPTED");
      return;
    }

    if (!audioReceiveOK) {
      requestAudioAbort("INCOMPLETE_AUDIO_UPLOAD");
      audioStagingLength = 0;
      return;
    }

    if (audioBytesReceived != audioExpectedBytes ||
        audioStagingLength % 2 != 0 ||
        (uint32_t)(millis() - audioSessionStartedMs) >= audioSessionDeadlineMs) {
      requestAudioAbort("INCOMPLETE_OR_EXPIRED_AUDIO_UPLOAD");
      audioStagingLength = 0;
      Serial.println("Incomplete audio data");
      return;
    }

    // Queue the final partial chunk.
    if (audioStagingLength > 0) {

      if (!enqueueAudioChunk(
            audioStaging,
            audioStagingLength)) {

        requestAudioAbort("FINAL_AUDIO_CHUNK_FAILED");
        audioStagingLength = 0;
        Serial.println("Final audio chunk failed");
        return;
      }

      audioStagingLength = 0;
    }

    // Send end marker with the same bounded queue deadline.
    if (!enqueueAudioEndMarker()) {
      requestAudioAbort("AUDIO_END_MARKER_FAILED");
      Serial.println("Audio end marker failed");
      return;
    }

    audioReceiveComplete = true;
    audioRequestAccepted = false;

    Serial.println("AUDIO_RECEIVE_FINISHED");
  }

  // -----------------------------------
  // ABORT
  // -----------------------------------

  else if (raw.status == RAW_ABORTED) {

    audioStagingLength = 0;
    if (audioRequestAccepted) {
      requestAudioAbort("HTTP_CLIENT_ABORTED_UPLOAD");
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
      "Speaker not ready");

    return;
  }

  if (!audioReceiveOK || !audioReceiveComplete || audioBytesReceived == 0 || audioBytesReceived != audioExpectedBytes) {

    Serial.println("AUDIO_RECEIVE_FAILED");

    server.send(
      400,
      "text/plain",
      "Audio receive failed");

    return;
  }

  Serial.println("AUDIO_QUEUED");

  server.send(
    200,
    "text/plain",
    "AUDIO_QUEUED");
}

// =====================================
// 13. WIFI CONNECTION
// =====================================

void connectWiFi() {

  WiFi.mode(WIFI_STA);

  WiFi.begin(
    WIFI_SSID,
    WIFI_PASSWORD);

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
// =====================================
// 14. EMG CAPTURE TASK
// =====================================
// =====================================
// 14. EMG CAPTURE TASK
// =====================================

volatile bool rawSegmentLoggerReady = false;

void captureTask(void *parameter) {

  // Initialize EMG sensors and the rolling sample buffer.
  emgCaptureBegin(
    emgRawPin,
    emgEnvPin,
    throatPin
  );

  // The logger must be available before segment detection is enabled.
  if (!rawSegmentLoggerReady) {
    Serial.println(
      "WARNING: RAW SEGMENT LOGGER UNAVAILABLE - DETECTION DISABLED"
    );
  }

  // Threshold 0 is intentionally rejected by the detector.
  // Calibrate the ENV sensor and set a non-zero threshold first.
  bool detectorReady = false;

  if (rawSegmentLoggerReady) {
    detectorReady = utteranceDetectorBegin(utteranceConfig);
  }

  if (!detectorReady) {
    Serial.println(
      "WARNING: UTTERANCE DETECTION DISABLED - CHECK LOGGER AND ENV THRESHOLD"
    );
  } else {
    Serial.println("UTTERANCE_DETECTOR_READY");
  }

  bool segmentCaptureStarted = false;

  TickType_t lastWakeTime = xTaskGetTickCount();

  while (true) {

    // Capture the current RAW, ENV and throat sensor readings.
    emgCaptureSample();

    EMGSample latestSample;

    if (emgCopyBuffer(&latestSample, 1) == 1) {

      // ---------------------------------
      // HANDLE CAPTURE OVERFLOW / FAILURE
      // ---------------------------------

      if (segmentCaptureStarted && emgHasUtteranceError()) {

        Serial.println("ERROR: EMG_SEGMENT_CAPTURE_ERROR");

        emgAbortUtterance();
        utteranceDetectorAbort();

        segmentCaptureStarted = false;
      }

      // ---------------------------------
      // RUN THE UTTERANCE DETECTOR
      // ---------------------------------

      if (detectorReady) {

        utteranceDetectorProcess(
          latestSample.envValue,
          latestSample.sampleIndex,
          latestSample.timestampUs
        );

        // ---------------------------------
        // CHECK ATTEMPT START
        // ---------------------------------

        uint32_t onsetSampleIndex = 0;

        if (utteranceDetectorGetStarted(&onsetSampleIndex)) {

          Serial.println("UTTERANCE_START_DETECTED");

          segmentCaptureStarted =
            emgBeginUtterance(onsetSampleIndex);

          if (!segmentCaptureStarted) {

            Serial.printf(
              "ERROR: RAW_SEGMENT_START_FAILED; STORAGE_BUSY_ATTEMPTS=%lu\n",
              (unsigned long)emgGetBusyAttemptCount()
            );

            // Do not leave the detector ACTIVE when storage
            // could not begin recording this attempt.
            utteranceDetectorAbort();
          } else {

            Serial.printf(
              "RAW_CAPTURE_STARTED_AT: %lu\n",
              (unsigned long)onsetSampleIndex
            );
          }
        }

        // ---------------------------------
        // CHECK ATTEMPT COMPLETION
        // ---------------------------------

        UtteranceSegment segment;

        if (utteranceDetectorGetCompleted(&segment)) {

          Serial.println("DETECTOR_SEGMENT_COMPLETED");

          Serial.printf(
            "DETECTOR_START_INDEX: %lu | DETECTOR_END_INDEX: %lu\n",
            (unsigned long)segment.startSampleIndex,
            (unsigned long)segment.endSampleIndex
          );

          if (segmentCaptureStarted) {

            // emgCaptureSample() ran at the top of this loop.
            // The storage buffer therefore includes samples through
            // latestSample.sampleIndex, including the quiet-confirmation
            // interval. Complete against the actual last stored sample.
            if (emgCompleteUtterance(latestSample.sampleIndex)) {

              Serial.println("RAW_SEGMENT_PRESERVED");

              Serial.printf(
                "RAW_CAPTURE_END_INDEX: %lu\n",
                (unsigned long)latestSample.sampleIndex
              );

            } else {

              Serial.println("ERROR: RAW_SEGMENT_COMPLETION_FAILED");

              emgAbortUtterance();
              utteranceDetectorAbort();
            }

          } else {

            // A detector event without an active storage capture
            // cannot produce a valid RAW segment.
            Serial.println(
              "ERROR: DETECTOR_COMPLETED_WITHOUT_RAW_CAPTURE"
            );

            emgAbortUtterance();
            utteranceDetectorAbort();
          }

          segmentCaptureStarted = false;
        }
      }

      // ---------------------------------
      // EXISTING TRACE LOGGING
      // ---------------------------------

      if (traceQueue != NULL) {

        if (xQueueSend(
              traceQueue,
              &latestSample,
              0
            ) != pdTRUE) {

          traceDroppedSamples++;
        }
      }
    }

    vTaskDelayUntil(
      &lastWakeTime,
      EMG_SAMPLE_INTERVAL
    );
  }
}


// Adapter: stream completed segment chunks directly from the capture store.
// This avoids allocating a second full-size segment buffer for MQTT.
size_t readSegmentSamplesForMqtt(
  size_t offset,
  EMGSegmentSample *destination,
  size_t maxSamples,
  void *context
) {
  (void)context;
  return emgReadUtteranceChunk(offset, destination, maxSamples);
}

// =====================================
// EMG TRACE AND RAW SEGMENT LOGGER TASK
// =====================================

void loggerTask(void *parameter) {

  const bool mqttStarted = myoMqttTransportBegin();
  Serial.println(mqttStarted ? "MQTT_TRANSPORT_CONNECTED" :
                               "MQTT_TRANSPORT_NOT_CONNECTED_OR_NOT_CONFIGURED");

  const size_t CHUNK_SIZE = 64;

  EMGSegmentSample rawChunk[CHUNK_SIZE];

  uint32_t traceLogCounter = 0;

  while (true) {

    // MQTT client is owned by this task only; PubSubClient is not thread-safe.
    myoMqttTransportLoop();

    // ---------------------------------
    // 1. DRAIN TRACE QUEUE
    // ---------------------------------

    EMGSample traceSample;

    if (traceQueue != NULL) {

      if (xQueueReceive(
            traceQueue,
            &traceSample,
            0
          ) == pdTRUE) {

        traceLogCounter++;

        // Print one sample out of every 10 to reduce Serial load.
        if (traceLogCounter % 100 == 0) {

          Serial.printf(
            "TRACE,%lu,%lu,%u,%u,%u\n",
            (unsigned long)traceSample.sampleIndex,
            (unsigned long)traceSample.timestampUs,
            traceSample.rawValue,
            traceSample.envValue,
            traceSample.throatValue
          );
        }
      }
    }

    // ---------------------------------
    // 2. PROCESS COMPLETED RAW SEGMENT
    // ---------------------------------

    if (emgIsUtteranceReady()) {

      size_t totalSamples = 0;

      uint32_t firstIndex = 0;
      uint32_t lastIndex = 0;

      bool infoAvailable = emgGetUtteranceInfo(
        &totalSamples,
        &firstIndex,
        &lastIndex
      );

      if (!infoAvailable || totalSamples == 0) {

        Serial.println("ERROR: RAW_SEGMENT_INFO_UNAVAILABLE");

        // Prevent a bad completed segment from blocking all
        // future attempts indefinitely.
        emgReleaseUtterance();

      } else {

        size_t offset = 0;

        uint16_t minimum = 4095;
        uint16_t maximum = 0;

        uint32_t checksum = 0;

        bool retrievalOK = true;

        while (offset < totalSamples) {

          size_t copied = emgReadUtteranceChunk(
            offset,
            rawChunk,
            CHUNK_SIZE
          );

          if (copied == 0) {
            retrievalOK = false;
            break;
          }

          for (size_t i = 0; i < copied; i++) {

            EMGSegmentSample sample = rawChunk[i];
uint16_t value = sample.rawValue;

            if (value < minimum) {
              minimum = value;
            }

            if (value > maximum) {
              maximum = value;
            }

            checksum = checksum * 31UL + value;
          }

          offset += copied;
        }

        // ---------------------------------
        // 3. VERIFY AND RELEASE RAW SEGMENT
        // ---------------------------------

        bool sequenceValid = retrievalOK && offset == totalSamples &&
          ((uint32_t)(lastIndex - firstIndex) + 1ULL == totalSamples);

        // Validate every sample before declaring or exporting the segment.
        uint32_t previousTimestamp = 0;
        for (size_t i = 0; sequenceValid && i < totalSamples; i++) {
          EMGSegmentSample sample;
          if (emgReadUtteranceChunk(i, &sample, 1) != 1) {
            sequenceValid = false;
            break;
          }
          if (sample.sampleIndex != firstIndex + static_cast<uint32_t>(i)) sequenceValid = false;
          if (i > 0) {
            const uint32_t deltaUs = sample.timestampUs - previousTimestamp;
            if (deltaUs == 0 || deltaUs >= 0x80000000UL) {
              sequenceValid = false;
            }
          }
          previousTimestamp = sample.timestampUs;
        }

        if (sequenceValid) {
          Serial.println();
          Serial.println("===== EMG SEGMENT CSV BEGIN =====");
          Serial.println("sample_index,timestamp_us,emg_raw,emg_env,throat_adc");

          for (size_t i = 0; i < totalSamples; i++) {
            EMGSegmentSample sample;
            if (emgReadUtteranceChunk(i, &sample, 1) != 1) {
              sequenceValid = false;
              break;
            }
            Serial.printf(
              "%lu,%lu,%u,%u,%u\n",
              (unsigned long)sample.sampleIndex,
              (unsigned long)sample.timestampUs,
              (unsigned)sample.rawValue,
              (unsigned)sample.envValue,
              (unsigned)sample.throatValue
            );
          }

          if (sequenceValid) {
            Serial.println("===== EMG SEGMENT CSV END =====");
            Serial.printf("FIRST_INDEX: %lu\n", (unsigned long)firstIndex);
            Serial.printf("LAST_INDEX: %lu\n", (unsigned long)lastIndex);
            Serial.printf("SAMPLE_COUNT: %u\n", (unsigned)totalSamples);
            Serial.printf("RAW_MIN: %u\n", minimum);
            Serial.printf("RAW_MAX: %u\n", maximum);
            Serial.printf("RAW_CHECKSUM: %lu\n", (unsigned long)checksum);
            Serial.println("RAW_DATA_RETRIEVAL_COMPLETE");

            char segmentId[40];
            snprintf(segmentId, sizeof(segmentId), "%08lx-%08lx-%08lx",
                     (unsigned long)mqttBootSessionId,
                     (unsigned long)firstIndex, (unsigned long)lastIndex);

            // Keep the completed capture buffer locked while MQTT reconnects
            // and retries this complete segment, but never beyond 30 seconds.
            // The logger task remains the sole owner of the PubSubClient.
            const uint32_t MQTT_RETRY_DEADLINE_MS = 30000UL;
            const uint32_t mqttDeadline = millis() + MQTT_RETRY_DEADLINE_MS;
            bool mqttPublished = false;
            uint32_t attempt = 0;

            myoMqttTransportSetPublishDeadline(mqttDeadline);

            while (!myoMqttDeadlineExpired(millis(), mqttDeadline)) {
              attempt++;

              // Process the MQTT client and allow its reconnect schedule to run.
              myoMqttTransportLoop();

              if (myoMqttTransportIsConnected()) {
                mqttPublished = myoMqttPublishSegmentFromReader(
                  MYOVOICE_MQTT_DEVICE_ID,
                  segmentId,
                  totalSamples,
                  1000, // nominal rate only; measure actual rate during bench validation
                  readSegmentSamplesForMqtt,
                  NULL,
                  myoMqttTransportPublish,
                  NULL
                );
              }

              if (mqttPublished) {
                Serial.printf("MQTT_SEGMENT_PUBLISHED: %s (attempt %lu)\n",
                              segmentId, (unsigned long)attempt);
                break;
              }

              // Retry at a controlled rate while the original deadline remains active.
              vTaskDelay(pdMS_TO_TICKS(1000));
            }

            myoMqttTransportClearPublishDeadline();

            if (!mqttPublished) {
              mqttPublishFailureCount++;
              Serial.printf("ERROR: MQTT_SEGMENT_DEADLINE_EXPIRED: %s\n",
                            segmentId);
            }

            emgReleaseUtterance();
            Serial.println("UTTERANCE_RELEASED");
            Serial.println("================================");
          } else {
            Serial.println("ERROR: CSV_EXPORT_READ_FAILED");
            emgReleaseUtterance();
            Serial.println("FAILED_SEGMENT_RELEASED");
          }

        } else {

          Serial.println("ERROR: RAW_DATA_RETRIEVAL_FAILED");

          // Release the failed segment so the capture task can
          // recover and accept a later attempt. The failed segment
          // is explicitly reported as lost, not as verified.
          emgReleaseUtterance();

          Serial.println("FAILED_SEGMENT_RELEASED");
        }
      }
    }

    vTaskDelay(pdMS_TO_TICKS(1));
  }
}
// =================================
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

  mqttBootSessionId = esp_random();
  Serial.printf("MQTT_BOOT_SESSION_ID: %08lx\n",
                (unsigned long)mqttBootSessionId);

  analogReadResolution(12);
  // Create EMG trace queue
  traceQueue = xQueueCreate(
    TRACE_QUEUE_LENGTH,
    sizeof(EMGSample));

  if (traceQueue == NULL) {
    Serial.println("Trace queue creation failed");
  }

  // Initialize speaker.
  setupSpeaker();

  // Create audio queue.
  if (speakerReady) {

    audioQueue = xQueueCreate(
      AUDIO_QUEUE_LENGTH,
      sizeof(AudioChunk));

    if (audioQueue == NULL) {

      Serial.println("Audio queue creation failed");

    } else {

      BaseType_t result = xTaskCreate(
        audioTask,
        "Audio Playback",
        4096,
        NULL,
        2,
        &audioTaskHandle);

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
    handleSensors);
  server.on(
    "/diagnostics",
    HTTP_GET,
    handleDiagnostics);

  // Audio endpoint.
  server.on(
    "/audio",
    HTTP_POST,
    handleAudio,
    handleAudioRaw);

  // Root endpoint.
  server.on("/", HTTP_GET, []() {
    server.send(
      200,
      "text/plain",
      "MyoVoice ESP32 is running");
  });

  server.begin();

  Serial.println("MYOVOICE_SERVER_READY");
  // Start the logger independently of the optional trace queue.
  // It is also responsible for releasing completed RAW segments.
  BaseType_t loggerResult = xTaskCreate(
    loggerTask,
    "EMG Logger",
    8192,
    NULL,
    1,
    &loggerTaskHandle
  );

  rawSegmentLoggerReady = (loggerResult == pdPASS);

  if (!rawSegmentLoggerReady) {
    Serial.println(
      "ERROR: EMG LOGGER TASK CREATION FAILED - UTTERANCE DETECTION WILL BE DISABLED"
    );
  } else {
    Serial.println("EMG LOGGER TASK STARTED");
  }

  // Start EMG capture task.
  BaseType_t captureResult = xTaskCreate(
    captureTask,
    "EMG Capture",
    4096,
    NULL,
    3,
    &captureTaskHandle);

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
    &networkTaskHandle);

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