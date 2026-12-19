#ifndef EMG_CAPTURE_H
#define EMG_CAPTURE_H

#include <Arduino.h>

// Normal sensor sample
struct EMGSample {
    uint32_t sampleIndex;
    uint32_t timestampUs;

    uint16_t rawValue;
    uint16_t envValue;
    uint16_t throatValue;
};

// Sample stored in an utterance segment
struct EMGSegmentSample {
    uint32_t sampleIndex;
    uint32_t timestampUs;
    uint16_t rawValue;
    uint16_t envValue;
    uint16_t throatValue;
};

// Circular buffer configuration
#define EMG_BUFFER_SIZE 256
#define EMG_PRETRIGGER_SAMPLES 100

// Maximum utterance segment capacity
#define EMG_SEGMENT_MAX_SAMPLES 5200

// Initialize sensor capture
void emgCaptureBegin(
    int rawPin,
    int envPin,
    int throatPin
);

// Capture one sensor sample
void emgCaptureSample();

// General buffer information
uint32_t emgGetLatestSampleIndex();
uint32_t emgGetOverrunCount();

size_t emgCopyBuffer(
    EMGSample *destination,
    size_t maxSamples
);

// Utterance capture control
bool emgBeginUtterance(uint32_t onsetSampleIndex);

bool emgCompleteUtterance(uint32_t endSampleIndex);

bool emgIsCapturingUtterance();

bool emgIsUtteranceReady();

// Utterance metadata
bool emgGetUtteranceInfo(
    size_t *sampleCount,
    uint32_t *firstSampleIndex,
    uint32_t *lastSampleIndex
);

// Read all captured channels along with sample indexes and timestamps
size_t emgReadUtteranceChunk(
    size_t offset,
    EMGSegmentSample *destination,
    size_t maxSamples
);

// Cleanup and error handling
void emgAbortUtterance();

bool emgHasUtteranceError();

void emgReleaseUtterance();

uint32_t emgGetSegmentOverflowCount();
uint32_t emgGetBusyAttemptCount();

#endif