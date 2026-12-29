#include "emg_capture.h"

// =====================================
// SENSOR PINS
// =====================================

static int rawPin = 34;
static int envPin = 35;
static int throatPin = 36;


// =====================================
// RECENT SENSOR CIRCULAR BUFFER
// =====================================

static uint32_t emgSampleIndexes[EMG_BUFFER_SIZE];
static uint32_t emgTimestampsUs[EMG_BUFFER_SIZE];
static uint16_t emgRawValues[EMG_BUFFER_SIZE];
static uint16_t emgEnvValues[EMG_BUFFER_SIZE];
static uint16_t emgThroatValues[EMG_BUFFER_SIZE];

static size_t bufferHead = 0;
static size_t bufferCount = 0;

static uint32_t sampleIndex = 0;
static uint32_t overrunCount = 0;


// =====================================
// RAW UTTERANCE STORAGE
// =====================================

static uint32_t utteranceSampleIndexes[EMG_SEGMENT_MAX_SAMPLES];
static uint32_t utteranceTimestampsUs[EMG_SEGMENT_MAX_SAMPLES];
static uint16_t utteranceRawValues[EMG_SEGMENT_MAX_SAMPLES];
static uint16_t utteranceEnvValues[EMG_SEGMENT_MAX_SAMPLES];
static uint16_t utteranceThroatValues[EMG_SEGMENT_MAX_SAMPLES];

static size_t utteranceSampleCount = 0;

static uint32_t utteranceFirstIndex = 0;
static uint32_t utteranceLastIndex = 0;

static bool utteranceCapturing = false;
static bool utteranceReady = false;

static bool utteranceError = false;

static uint32_t segmentOverflowCount = 0;
static uint32_t busyAttemptCount = 0;


// =====================================
// CRITICAL SECTION
// =====================================

static portMUX_TYPE emgMux =
    portMUX_INITIALIZER_UNLOCKED;


// =====================================
// INITIALIZE EMG CAPTURE
// =====================================

void emgCaptureBegin(
    int raw,
    int env,
    int throat
)
{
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

    utteranceSampleCount = 0;

    utteranceFirstIndex = 0;
    utteranceLastIndex = 0;

    utteranceCapturing = false;
    utteranceReady = false;

    utteranceError = false;

    segmentOverflowCount = 0;
    busyAttemptCount = 0;

    portEXIT_CRITICAL(&emgMux);

    Serial.println("EMG_CAPTURE_READY");
}


// =====================================
// CAPTURE ONE SENSOR SAMPLE
// =====================================

void emgCaptureSample()
{
    EMGSample sample;

    // Read all three sensors.
    sample.rawValue = analogRead(rawPin);
    sample.envValue = analogRead(envPin);
    sample.throatValue = analogRead(throatPin);

    sample.timestampUs = micros();

    portENTER_CRITICAL(&emgMux);

    sample.sampleIndex = sampleIndex++;

    // Store the latest sample in the circular buffer.
    emgSampleIndexes[bufferHead] = sample.sampleIndex;
    emgTimestampsUs[bufferHead] = sample.timestampUs;
    emgRawValues[bufferHead] = sample.rawValue;
    emgEnvValues[bufferHead] = sample.envValue;
    emgThroatValues[bufferHead] = sample.throatValue;

    bufferHead =
        (bufferHead + 1) % EMG_BUFFER_SIZE;

    if (bufferCount < EMG_BUFFER_SIZE)
    {
        bufferCount++;
    }
    else
    {
        overrunCount++;
    }

    // Append RAW, ENV and throat samples during an active utterance.
    if (utteranceCapturing)
    {
        if (utteranceSampleCount < EMG_SEGMENT_MAX_SAMPLES)
        {
            const size_t index = utteranceSampleCount++;

            utteranceSampleIndexes[index] = sample.sampleIndex;
            utteranceTimestampsUs[index] = sample.timestampUs;
            utteranceRawValues[index] = sample.rawValue;
            utteranceEnvValues[index] = sample.envValue;
            utteranceThroatValues[index] = sample.throatValue;

            utteranceLastIndex = sample.sampleIndex;
        }
        else
        {
            // Stop capture safely on overflow.
            utteranceCapturing = false;
            utteranceReady = false;

            utteranceSampleCount = 0;

            utteranceFirstIndex = 0;
            utteranceLastIndex = 0;

            utteranceError = true;

            segmentOverflowCount++;
        }
    }

    portEXIT_CRITICAL(&emgMux);
}


// =====================================
// GET LATEST SAMPLE INDEX
// =====================================

uint32_t emgGetLatestSampleIndex()
{
    uint32_t value;

    portENTER_CRITICAL(&emgMux);

    value = sampleIndex;

    portEXIT_CRITICAL(&emgMux);

    return value;
}


// =====================================
// GET BUFFER OVERRUN COUNT
// =====================================

uint32_t emgGetOverrunCount()
{
    uint32_t value;

    portENTER_CRITICAL(&emgMux);

    value = overrunCount;

    portEXIT_CRITICAL(&emgMux);

    return value;
}


// =====================================
// COPY RECENT SENSOR SAMPLES
// =====================================

size_t emgCopyBuffer(
    EMGSample *destination,
    size_t maxSamples
)
{
    if (destination == nullptr || maxSamples == 0)
    {
        return 0;
    }

    portENTER_CRITICAL(&emgMux);

    size_t copyCount = bufferCount;

    if (copyCount > maxSamples)
    {
        copyCount = maxSamples;
    }

    size_t oldest =
        (bufferHead + EMG_BUFFER_SIZE - bufferCount)
        % EMG_BUFFER_SIZE;

    size_t skip = bufferCount - copyCount;

    size_t start =
        (oldest + skip) % EMG_BUFFER_SIZE;

    for (size_t i = 0; i < copyCount; i++)
    {
        size_t index = (start + i) % EMG_BUFFER_SIZE;

        destination[i].sampleIndex = emgSampleIndexes[index];
        destination[i].timestampUs = emgTimestampsUs[index];
        destination[i].rawValue = emgRawValues[index];
        destination[i].envValue = emgEnvValues[index];
        destination[i].throatValue = emgThroatValues[index];
    }

    portEXIT_CRITICAL(&emgMux);

    return copyCount;
}

// =====================================
// BEGIN UTTERANCE CAPTURE
// =====================================

bool emgBeginUtterance(
    uint32_t onsetSampleIndex
)
{
    portENTER_CRITICAL(&emgMux);

    // Do not overwrite an existing capture.
    if (utteranceCapturing || utteranceReady)
    {
        busyAttemptCount++;
        portEXIT_CRITICAL(&emgMux);

        Serial.println("ERROR: UTTERANCE_STORAGE_BUSY");

        return false;
    }

    // Start a fresh capture attempt.
    utteranceError = false;

    // Require sufficient pre-trigger history.
    if (onsetSampleIndex < EMG_PRETRIGGER_SAMPLES)
    {
        portEXIT_CRITICAL(&emgMux);

        Serial.println("ERROR: INSUFFICIENT_PRETRIGGER_HISTORY");

        return false;
    }

    uint32_t firstIndex =
        onsetSampleIndex - EMG_PRETRIGGER_SAMPLES;

    if (sampleIndex == 0 || bufferCount == 0)
    {
        portEXIT_CRITICAL(&emgMux);

        Serial.println("ERROR: PRETRIGGER_DATA_UNAVAILABLE");

        return false;
    }

    uint32_t latestIndex = sampleIndex - 1;

    uint32_t oldestIndex =
        sampleIndex - static_cast<uint32_t>(bufferCount);

    // Verify that the complete requested history exists.
    if (
        firstIndex < oldestIndex ||
        onsetSampleIndex > latestIndex
    )
    {
        portEXIT_CRITICAL(&emgMux);

        Serial.println("ERROR: PRETRIGGER_DATA_UNAVAILABLE");

        return false;
    }

    size_t requestedCount =
        (size_t)(latestIndex - firstIndex) + 1;

    if (requestedCount > EMG_SEGMENT_MAX_SAMPLES)
    {
        portEXIT_CRITICAL(&emgMux);

        Serial.println("ERROR: SEGMENT_TOO_LARGE");

        return false;
    }

    size_t oldestSlot =
        (bufferHead + EMG_BUFFER_SIZE - bufferCount)
        % EMG_BUFFER_SIZE;

    size_t offset =
        firstIndex - oldestIndex;

    size_t startSlot =
        (oldestSlot + offset) % EMG_BUFFER_SIZE;

    // Copy pre-trigger and already-recorded samples.
    for (size_t i = 0; i < requestedCount; i++)
    {
        const size_t currentSlot =
            (startSlot + i) % EMG_BUFFER_SIZE;

        EMGSample current;
        current.sampleIndex = emgSampleIndexes[currentSlot];
        current.timestampUs = emgTimestampsUs[currentSlot];
        current.rawValue = emgRawValues[currentSlot];
        current.envValue = emgEnvValues[currentSlot];
        current.throatValue = emgThroatValues[currentSlot];

        // Ensure sample indexes are continuous and timestamps advance.
        const bool badIndex = current.sampleIndex != firstIndex + i;
        const uint32_t timestampDelta = (i > 0)
            ? static_cast<uint32_t>(current.timestampUs -
                emgTimestampsUs[(startSlot + i - 1) % EMG_BUFFER_SIZE])
            : 1U;
        const bool badTimestamp = (i > 0) &&
            (timestampDelta == 0 || timestampDelta >= 0x80000000UL);
        if (badIndex || badTimestamp)
        {
            utteranceSampleCount = 0;

            portEXIT_CRITICAL(&emgMux);

            Serial.println("ERROR: PRETRIGGER_SAMPLE_SEQUENCE_INVALID");

            return false;
        }

        utteranceSampleIndexes[i] = current.sampleIndex;
        utteranceTimestampsUs[i] = current.timestampUs;
        utteranceRawValues[i] = current.rawValue;
        utteranceEnvValues[i] = current.envValue;
        utteranceThroatValues[i] = current.throatValue;
    }

    utteranceSampleCount = requestedCount;

    utteranceFirstIndex = firstIndex;
    utteranceLastIndex = latestIndex;

    utteranceCapturing = true;
    utteranceReady = false;

    portEXIT_CRITICAL(&emgMux);

    Serial.println("RAW_UTTERANCE_CAPTURE_STARTED");

    Serial.printf(
        "PRETRIGGER_SAMPLES: %u\n",
        (unsigned)EMG_PRETRIGGER_SAMPLES
    );

    Serial.printf(
        "CAPTURE_START_INDEX: %lu\n",
        (unsigned long)firstIndex
    );

    return true;
}


// =====================================
// COMPLETE UTTERANCE CAPTURE
// =====================================

bool emgCompleteUtterance(
    uint32_t endSampleIndex
)
{
    portENTER_CRITICAL(&emgMux);

    if (
        !utteranceCapturing ||
        utteranceSampleCount == 0 ||
        endSampleIndex != utteranceLastIndex
    )
    {
        utteranceError = true;

        portEXIT_CRITICAL(&emgMux);

        Serial.println("ERROR: UTTERANCE_COMPLETION_FAILED");

        return false;
    }

    utteranceCapturing = false;
    utteranceReady = true;

    portEXIT_CRITICAL(&emgMux);

    Serial.println("RAW_UTTERANCE_COMPLETED");

    Serial.printf(
        "RAW_SEGMENT_SAMPLES: %u\n",
        (unsigned)utteranceSampleCount
    );

    return true;
}


// =====================================
// CHECK ACTIVE CAPTURE
// =====================================

bool emgIsCapturingUtterance()
{
    bool value;

    portENTER_CRITICAL(&emgMux);

    value = utteranceCapturing;

    portEXIT_CRITICAL(&emgMux);

    return value;
}


// =====================================
// CHECK COMPLETED SEGMENT
// =====================================

bool emgIsUtteranceReady()
{
    bool value;

    portENTER_CRITICAL(&emgMux);

    value = utteranceReady;

    portEXIT_CRITICAL(&emgMux);

    return value;
}


// =====================================
// GET UTTERANCE INFORMATION
// =====================================

bool emgGetUtteranceInfo(
    size_t *sampleCount,
    uint32_t *firstSampleIndex,
    uint32_t *lastSampleIndex
)
{
    if (
        sampleCount == nullptr ||
        firstSampleIndex == nullptr ||
        lastSampleIndex == nullptr
    )
    {
        return false;
    }

    portENTER_CRITICAL(&emgMux);

    if (!utteranceReady)
    {
        portEXIT_CRITICAL(&emgMux);

        return false;
    }

    *sampleCount = utteranceSampleCount;

    *firstSampleIndex = utteranceFirstIndex;

    *lastSampleIndex = utteranceLastIndex;

    portEXIT_CRITICAL(&emgMux);

    return true;
}


// =====================================
// READ RAW SEGMENT IN CHUNKS
// =====================================

size_t emgReadUtteranceChunk(
    size_t offset,
    EMGSegmentSample *destination,
    size_t maxSamples
)
{
    if (destination == nullptr || maxSamples == 0)
    {
        return 0;
    }

    portENTER_CRITICAL(&emgMux);

    if (
        !utteranceReady ||
        offset >= utteranceSampleCount
    )
    {
        portEXIT_CRITICAL(&emgMux);
        return 0;
    }

    size_t remaining = utteranceSampleCount - offset;

    size_t copyCount = remaining;

    if (copyCount > maxSamples)
    {
        copyCount = maxSamples;
    }

    for (size_t i = 0; i < copyCount; i++)
    {
        const size_t index = offset + i;

        destination[i].sampleIndex = utteranceSampleIndexes[index];
        destination[i].timestampUs = utteranceTimestampsUs[index];
        destination[i].rawValue = utteranceRawValues[index];
        destination[i].envValue = utteranceEnvValues[index];
        destination[i].throatValue = utteranceThroatValues[index];
    }

    portEXIT_CRITICAL(&emgMux);

    return copyCount;
}

// =====================================
// ABORT INCOMPLETE UTTERANCE
// =====================================

void emgAbortUtterance()
{
    portENTER_CRITICAL(&emgMux);

    utteranceCapturing = false;
    utteranceReady = false;

    utteranceSampleCount = 0;

    utteranceFirstIndex = 0;
    utteranceLastIndex = 0;

    // Keep the error flag until the next capture attempt
    // so the application can inspect the failure.

    portEXIT_CRITICAL(&emgMux);

    Serial.println("UTTERANCE_CAPTURE_ABORTED");
}


// =====================================
// CHECK CAPTURE ERROR
// =====================================

bool emgHasUtteranceError()
{
    bool value;

    portENTER_CRITICAL(&emgMux);

    value = utteranceError;

    portEXIT_CRITICAL(&emgMux);

    return value;
}


// =====================================
// RELEASE COMPLETED SEGMENT
// =====================================

void emgReleaseUtterance()
{
    portENTER_CRITICAL(&emgMux);

    if (!utteranceCapturing)
    {
        utteranceReady = false;

        utteranceSampleCount = 0;

        utteranceFirstIndex = 0;
        utteranceLastIndex = 0;
    }

    portEXIT_CRITICAL(&emgMux);

    Serial.println("UTTERANCE_STORAGE_RELEASED");
}


// =====================================
// GET SEGMENT OVERFLOW COUNT
// =====================================

uint32_t emgGetSegmentOverflowCount()
{
    uint32_t value;

    portENTER_CRITICAL(&emgMux);

    value = segmentOverflowCount;

    portEXIT_CRITICAL(&emgMux);

    return value;
}

// =====================================
// GET STORAGE-BUSY ATTEMPT COUNT
// =====================================

uint32_t emgGetBusyAttemptCount()
{
    uint32_t value;

    portENTER_CRITICAL(&emgMux);
    value = busyAttemptCount;
    portEXIT_CRITICAL(&emgMux);

    return value;
}
