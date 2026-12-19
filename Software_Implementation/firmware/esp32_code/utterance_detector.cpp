#include "utterance_detector.h"

// ============================================================
// INTERNAL DETECTOR CONFIGURATION
// ============================================================

static UtteranceConfig detectorConfig = {};
static UtteranceState detectorState = UTTERANCE_IDLE;

static uint32_t candidateStartTimeUs = 0;
static uint32_t candidateStartSampleIndex = 0;

static uint32_t utteranceStartTimeUs = 0;
static uint32_t utteranceStartSampleIndex = 0;

static uint32_t lastActiveTimeUs = 0;
static uint32_t lastActiveSampleIndex = 0;

static uint32_t refractoryStartTimeUs = 0;

static bool startEventReady = false;
static uint32_t startedOnsetSampleIndex = 0;

static bool completedEventReady = false;
static UtteranceSegment completedSegment = {0, 0, 0, 0, false};


// ============================================================
// CLEAR PENDING EVENTS
// ============================================================

static void clearDetectorEvents()
{
    startEventReady = false;
    completedEventReady = false;

    startedOnsetSampleIndex = 0;
    completedSegment = {0, 0, 0, 0, false};
}


// ============================================================
// ENTER REFRACTORY STATE
// ============================================================

static void enterRefractory(uint32_t timestampUs)
{
    detectorState = UTTERANCE_REFRACTORY;
    refractoryStartTimeUs = timestampUs;
}


// ============================================================
// COMPLETE UTTERANCE
// ============================================================

static void completeUtterance(
    uint32_t endSampleIndex,
    uint32_t endTimestampUs
)
{
    if (completedEventReady)
    {
        return;
    }

    completedSegment.startSampleIndex = utteranceStartSampleIndex;
    completedSegment.endSampleIndex = endSampleIndex;
    completedSegment.startTimestampUs = utteranceStartTimeUs;
    completedSegment.endTimestampUs = endTimestampUs;
    completedSegment.completed = true;

    completedEventReady = true;
}


// ============================================================
// RESET DETECTOR
// ============================================================

void utteranceDetectorReset()
{
    detectorState = UTTERANCE_IDLE;

    candidateStartTimeUs = 0;
    candidateStartSampleIndex = 0;

    utteranceStartTimeUs = 0;
    utteranceStartSampleIndex = 0;

    lastActiveTimeUs = 0;
    lastActiveSampleIndex = 0;

    refractoryStartTimeUs = 0;

    clearDetectorEvents();
}


// ============================================================
// INITIALIZE DETECTOR
// ============================================================

bool utteranceDetectorBegin(const UtteranceConfig &config)
{
    // Reject invalid thresholds and durations. A zero release threshold
    // would make every sample look active because envValue >= 0 is true.
    if (
        config.envThreshold == 0 ||
        config.envThreshold > 4095 ||
        config.releaseThreshold == 0 ||
        config.releaseThreshold > config.envThreshold ||
        config.activationDurationMs == 0 ||
        config.quietDurationMs == 0 ||
        config.maxDurationMs == 0 ||
        config.activationDurationMs >= config.maxDurationMs ||
        config.activationDurationMs > (UINT32_MAX / 1000UL) ||
        config.quietDurationMs > (UINT32_MAX / 1000UL) ||
        config.maxDurationMs > (UINT32_MAX / 1000UL)
    )
    {
        detectorConfig = {};
        utteranceDetectorReset();
        return false;
    }

    detectorConfig = config;
    utteranceDetectorReset();

    return true;
}


// ============================================================
// PROCESS ONE ENV SAMPLE
// ============================================================

void utteranceDetectorProcess(
    uint16_t envValue,
    uint32_t sampleIndex,
    uint32_t timestampUs
)
{
    const uint32_t activationDurationUs =
        detectorConfig.activationDurationMs * 1000UL;

    const uint32_t quietDurationUs =
        detectorConfig.quietDurationMs * 1000UL;

    const uint32_t maxDurationUs =
        detectorConfig.maxDurationMs * 1000UL;

    // Separate activation and release thresholds provide hysteresis.
    const bool activationDetected =
        envValue >= detectorConfig.envThreshold;

    const bool releaseDetected =
        envValue >= detectorConfig.releaseThreshold;


    // --------------------------------------------------------
    // IDLE: wait for the activation threshold.
    // --------------------------------------------------------

    if (detectorState == UTTERANCE_IDLE)
    {
        if (activationDetected)
        {
            detectorState = UTTERANCE_CANDIDATE;
            candidateStartTimeUs = timestampUs;
            candidateStartSampleIndex = sampleIndex;
        }

        return;
    }


    // --------------------------------------------------------
    // CANDIDATE: require sustained activity before starting.
    // --------------------------------------------------------

    if (detectorState == UTTERANCE_CANDIDATE)
    {
        // Activation confirmation must remain above the activation
        // threshold. The lower release threshold applies only after ACTIVE.
        if (!activationDetected)
        {
            detectorState = UTTERANCE_IDLE;
            candidateStartTimeUs = 0;
            candidateStartSampleIndex = 0;
            return;
        }

        if (
            (uint32_t)(timestampUs - candidateStartTimeUs)
            >= activationDurationUs
        )
        {
            detectorState = UTTERANCE_ACTIVE;

            // Preserve the first candidate sample as the utterance onset.
            utteranceStartTimeUs = candidateStartTimeUs;
            utteranceStartSampleIndex = candidateStartSampleIndex;

            lastActiveTimeUs = timestampUs;
            lastActiveSampleIndex = sampleIndex;

            startedOnsetSampleIndex = candidateStartSampleIndex;
            startEventReady = true;
        }

        return;
    }


    // --------------------------------------------------------
    // ACTIVE: track activity and detect utterance completion.
    // --------------------------------------------------------

    if (detectorState == UTTERANCE_ACTIVE)
    {
        if (releaseDetected)
        {
            lastActiveTimeUs = timestampUs;
            lastActiveSampleIndex = sampleIndex;
        }

        // Maximum-duration protection. End at the current sample so the
        // detector boundary matches the capture task's completed segment.
        if (
            (uint32_t)(timestampUs - utteranceStartTimeUs)
            >= maxDurationUs
        )
        {
            completeUtterance(sampleIndex, timestampUs);
            if (releaseDetected) {
                enterRefractory(timestampUs);
            } else {
                // The configured quiet interval has already elapsed.
                // Re-arm now rather than requiring a second quiet interval.
                detectorState = UTTERANCE_IDLE;
                refractoryStartTimeUs = 0;
            }
            return;
        }

        // Complete after the signal remains below the release threshold
        // for the configured quiet period. Include that quiet tail in the
        // segment boundary so it matches the RAW capture completion index.
        if (
            !releaseDetected &&
            (uint32_t)(timestampUs - lastActiveTimeUs)
            >= quietDurationUs
        )
        {
            completeUtterance(sampleIndex, timestampUs);
            // Quiet completion means the signal has already been quiet
            // for quietDurationMs. Re-arm immediately to avoid dropping
            // the next closely-spaced attempt.
            detectorState = UTTERANCE_IDLE;
            refractoryStartTimeUs = 0;
            return;
        }

        return;
    }


    // --------------------------------------------------------
    // REFRACTORY: require a quiet interval before re-arming.
    // --------------------------------------------------------

    if (detectorState == UTTERANCE_REFRACTORY)
    {
        // Any signal at/above the release threshold means activity is
        // still present, so restart the quiet interval.
        if (releaseDetected)
        {
            refractoryStartTimeUs = 0;
            return;
        }

        // Start measuring quiet time from the first quiet sample.
        if (refractoryStartTimeUs == 0)
        {
            refractoryStartTimeUs = timestampUs;
            return;
        }

        if (
            (uint32_t)(timestampUs - refractoryStartTimeUs)
            >= quietDurationUs
        )
        {
            detectorState = UTTERANCE_IDLE;
            refractoryStartTimeUs = 0;
        }

        return;
    }
}


// ============================================================
// GET START EVENT
// ============================================================

bool utteranceDetectorGetStarted(uint32_t *onsetSampleIndex)
{
    if (!startEventReady || onsetSampleIndex == nullptr)
    {
        return false;
    }

    *onsetSampleIndex = startedOnsetSampleIndex;
    startEventReady = false;

    return true;
}


// ============================================================
// GET COMPLETED SEGMENT EVENT
// ============================================================

bool utteranceDetectorGetCompleted(UtteranceSegment *segment)
{
    if (!completedEventReady || segment == nullptr)
    {
        return false;
    }

    *segment = completedSegment;
    completedEventReady = false;

    return true;
}


// ============================================================
// ABORT DETECTOR
// ============================================================

void utteranceDetectorAbort()
{
    clearDetectorEvents();

    candidateStartTimeUs = 0;
    candidateStartSampleIndex = 0;

    utteranceStartTimeUs = 0;
    utteranceStartSampleIndex = 0;

    lastActiveTimeUs = 0;
    lastActiveSampleIndex = 0;

    // Require a fresh quiet interval before accepting another utterance.
    detectorState = UTTERANCE_REFRACTORY;
    refractoryStartTimeUs = 0;
}


// ============================================================
// GET CURRENT DETECTOR STATE
// ============================================================

UtteranceState utteranceDetectorGetState()
{
    return detectorState;
}
