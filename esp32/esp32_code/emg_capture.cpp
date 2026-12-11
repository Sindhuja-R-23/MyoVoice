#include "emg_capture.h"

// EMG sensor pins
static int rawPin = 34;
static int envPin = 35;
static int throatPin = 36;

// Fixed-size circular buffer
static EMGSample emgBuffer[EMG_BUFFER_SIZE];

static size_t bufferHead = 0;
static size_t bufferCount = 0;

static uint32_t sampleIndex = 0;
static uint32_t overrunCount = 0;

// Protect shared buffer data
static portMUX_TYPE emgMux = portMUX_INITIALIZER_UNLOCKED;


// Initialize EMG capture
void emgCaptureBegin(int raw, int env, int throat) {
    rawPin = raw;
    envPin = env;
    throatPin = throat;

    pinMode(rawPin, INPUT);
    pinMode(envPin, INPUT);
    pinMode(throatPin, INPUT);

    portENTER_CRITICAL(&emgMux);

    bufferHead = 0;
    bufferCount = 0;
    sampleIndex = 0;
    overrunCount = 0;

    portEXIT_CRITICAL(&emgMux);
}


// Capture one EMG sample
void emgCaptureSample() {
    EMGSample sample;

    sample.rawValue = analogRead(rawPin);
    sample.envValue = analogRead(envPin);
    sample.throatValue = analogRead(throatPin);

    sample.timestampUs = micros();

    portENTER_CRITICAL(&emgMux);

    sample.sampleIndex = sampleIndex++;

    emgBuffer[bufferHead] = sample;

    bufferHead = (bufferHead + 1) % EMG_BUFFER_SIZE;

    if (bufferCount < EMG_BUFFER_SIZE) {
        bufferCount++;
    } else {
        overrunCount++;
    }

    portEXIT_CRITICAL(&emgMux);
}


// Get latest sample index
uint32_t emgGetLatestSampleIndex() {

    uint32_t value;

    portENTER_CRITICAL(&emgMux);
    value = sampleIndex;
    portEXIT_CRITICAL(&emgMux);

    return value;
}


// Get buffer overrun count
uint32_t emgGetOverrunCount() {

    uint32_t value;

    portENTER_CRITICAL(&emgMux);
    value = overrunCount;
    portEXIT_CRITICAL(&emgMux);

    return value;
}


// Copy stored samples in chronological order
size_t emgCopyBuffer(
    EMGSample *destination,
    size_t maxSamples
) {

    if (destination == nullptr || maxSamples == 0) {
        return 0;
    }

    portENTER_CRITICAL(&emgMux);

    size_t copyCount = bufferCount;

    if (copyCount > maxSamples) {
        copyCount = maxSamples;
    }

    size_t oldest =
        (bufferHead + EMG_BUFFER_SIZE - bufferCount)
        % EMG_BUFFER_SIZE;

    size_t skip = bufferCount - copyCount;

    size_t start =
        (oldest + skip) % EMG_BUFFER_SIZE;

    for (size_t i = 0; i < copyCount; i++) {

        destination[i] =
            emgBuffer[(start + i) % EMG_BUFFER_SIZE];
    }

    portEXIT_CRITICAL(&emgMux);

    return copyCount;
}