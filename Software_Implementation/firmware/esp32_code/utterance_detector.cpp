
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
static bool refractoryQuietStarted = false;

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

static void enterRefractory()
{
    detectorState = UTTERANCE_REFRACTORY;

    // Start the quiet timer only when an actual quiet sample arrives.
    refractoryStartTimeUs = 0;
    refractoryQuietStarted = false;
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
    refractoryQuietStarted = false;

    clearDetectorEvents();
}


// ============================================================
// INITIALIZE DETECTOR
// ============================================================

bool utteranceDetectorBegin(const UtteranceConfig &config)
{
    // Reject invalid thresholds and durations.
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
    // IDLE: wait for activation threshold.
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

            // Preserve the first candidate sample as the onset.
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
    // ACTIVE: track activity and detect completion.
    // --------------------------------------------------------

    if (detectorState == UTTERANCE_ACTIVE)
    {
        if (releaseDetected)
        {
            lastActiveTimeUs = timestampUs;
            lastActiveSampleIndex = sampleIndex;
        }

        // Maximum-duration protection.
        if (
            (uint32_t)(timestampUs - utteranceStartTimeUs)
            >= maxDurationUs
        )
        {
            completeUtterance(sampleIndex, timestampUs);

            if (releaseDetected)
            {
                // Signal is still active; wait for quiet samples.
                enterRefractory();
            }
            else
            {
                // Preserve the quiet interval already elapsed.
                const uint32_t quietElapsedUs =
                    (uint32_t)(timestampUs - lastActiveTimeUs);

                if (quietElapsedUs >= quietDurationUs)
                {
                    detectorState = UTTERANCE_IDLE;
                    refractoryStartTimeUs = 0;
                    refractoryQuietStarted = false;
                }
                else
                {
                    detectorState = UTTERANCE_REFRACTORY;
                    refractoryStartTimeUs = lastActiveTimeUs;
                    refractoryQuietStarted = true;
                }
            }

            return;
        }

        // Complete after the signal remains below release threshold.
        if (
            !releaseDetected &&
            (uint32_t)(timestampUs - lastActiveTimeUs)
            >= quietDurationUs
        )
        {
            completeUtterance(sampleIndex, timestampUs);

            // Quiet interval has already elapsed.
            detectorState = UTTERANCE_IDLE;
            refractoryStartTimeUs = 0;
            refractoryQuietStarted = false;

            return;
        }

        return;
    }


    // --------------------------------------------------------
    // REFRACTORY: require a complete quiet interval.
    // --------------------------------------------------------

    if (detectorState == UTTERANCE_REFRACTORY)
    {
        // Activity resets the quiet timer.
        if (releaseDetected)
        {
            refractoryStartTimeUs = 0;
            refractoryQuietStarted = false;
            return;
        }

        // Start timing at the first quiet sample.
        // Boolean flag allows timestamp zero to be valid.
        if (!refractoryQuietStarted)
        {
            refractoryStartTimeUs = timestampUs;
            refractoryQuietStarted = true;
            return;
        }

        // Check elapsed quiet time using rollover-safe subtraction.
        if (
            (uint32_t)(timestampUs - refractoryStartTimeUs)
            >= quietDurationUs
        )
        {
            detectorState = UTTERANCE_IDLE;

            refractoryStartTimeUs = 0;
            refractoryQuietStarted = false;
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

    // Require a fresh quiet interval after abort.
    enterRefractory();
}


// ============================================================
// GET CURRENT DETECTOR STATE
// ============================================================

UtteranceState utteranceDetectorGetState()
{
    return detectorState;
}
