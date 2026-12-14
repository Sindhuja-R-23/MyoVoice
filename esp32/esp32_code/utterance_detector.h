#ifndef UTTERANCE_DETECTOR_H
#define UTTERANCE_DETECTOR_H

#include <Arduino.h>

// =====================================
// DETECTOR STATES
// =====================================

enum UtteranceState
{
    UTTERANCE_IDLE,
    UTTERANCE_CANDIDATE,
    UTTERANCE_ACTIVE,
    UTTERANCE_REFRACTORY
};

// =====================================
// DETECTOR CONFIGURATION
// =====================================

struct UtteranceConfig
{
    uint16_t envThreshold;
    uint32_t activationDurationMs;
    uint32_t quietDurationMs;
    uint32_t maxDurationMs;

    // Optional lower threshold for hysteresis.
    uint16_t releaseThreshold;
};

// =====================================
// COMPLETED UTTERANCE INFORMATION
// =====================================

struct UtteranceSegment
{
    uint32_t startSampleIndex;
    uint32_t endSampleIndex;

    uint32_t startTimestampUs;
    uint32_t endTimestampUs;

    bool completed;
};

// =====================================
// DETECTOR FUNCTIONS
// =====================================

bool utteranceDetectorBegin(
    const UtteranceConfig &config
);

void utteranceDetectorProcess(
    uint16_t envValue,
    uint32_t sampleIndex,
    uint32_t timestampUs
);

bool utteranceDetectorGetStarted(
    uint32_t *onsetSampleIndex
);

bool utteranceDetectorGetCompleted(
    UtteranceSegment *segment
);

void utteranceDetectorAbort();

void utteranceDetectorReset();

UtteranceState utteranceDetectorGetState();

#endif