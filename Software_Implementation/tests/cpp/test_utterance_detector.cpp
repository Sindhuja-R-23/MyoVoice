
#include "utterance_detector.h"
#include <cstdlib>
#include <cstdint>
#include <iostream>
#include <limits>
#include <vector>

static void check(bool condition, const char* message) {
    if (!condition) {
        std::cerr << "FAIL: " << message << '\n';
        std::exit(1);
    }
}

static const UtteranceConfig cfg{500, 50, 100, 1000, 300};
static constexpr uint16_t LOW = 100;
static constexpr uint16_t HIGH = 700;

struct RunResult {
    std::vector<uint32_t> onsets;
    std::vector<UtteranceSegment> completed;
    std::vector<uint32_t> completedAt;
};

static RunResult run(const std::vector<uint16_t>& values) {
    check(utteranceDetectorBegin(cfg), "valid detector config accepted");
    RunResult result;

    for (uint32_t i = 0; i < values.size(); ++i) {
        utteranceDetectorProcess(values[i], i, 1000U + i * 1000U);

        uint32_t onset = 0;
        if (utteranceDetectorGetStarted(&onset))
            result.onsets.push_back(onset);

        UtteranceSegment segment{};
        if (utteranceDetectorGetCompleted(&segment)) {
            result.completed.push_back(segment);
            result.completedAt.push_back(i);
        }
    }

    return result;
}

static void append(std::vector<uint16_t>& values,
                   size_t count,
                   uint16_t value) {
    values.insert(values.end(), count, value);
}

static void testQuietAndShortSpike() {
    std::vector<uint16_t> quiet(400, LOW);
    check(run(quiet).completed.empty(),
          "quiet rest produces no segments");

    std::vector<uint16_t> spike(100, LOW);
    append(spike, 20, HIGH);
    append(spike, 200, LOW);

    check(run(spike).onsets.empty(),
          "short burst is rejected");
}

static void testHysteresisAndQuietCompletion() {
    check(utteranceDetectorBegin(cfg),
          "detector initializes for candidate hysteresis test");

    for (uint32_t i = 0; i < 10; ++i)
        utteranceDetectorProcess(HIGH, i, 1000U + i * 1000U);

    for (uint32_t i = 10; i < 80; ++i)
        utteranceDetectorProcess(400, i, 1000U + i * 1000U);

    uint32_t cancelledOnset = 0;

    check(utteranceDetectorGetState() == UTTERANCE_IDLE,
          "candidate is cancelled when signal drops below activation threshold");

    check(!utteranceDetectorGetStarted(&cancelledOnset),
          "cancelled candidate emits no start event");

    std::vector<uint16_t> values(100, LOW);
    append(values, 60, HIGH);
    append(values, 20, 400);
    append(values, 100, LOW);

    const RunResult result = run(values);

    check(result.onsets.size() == 1 && result.onsets[0] == 100,
          "onset event reports first candidate sample");

    check(result.completed.size() == 1,
          "one segment completes");

    check(result.completed[0].startSampleIndex == 100,
          "segment starts at first candidate sample");

    check(result.completedAt[0] == 279,
          "quiet period completes after release threshold stays low");

    check(utteranceDetectorGetState() == UTTERANCE_IDLE,
          "quiet-completed detector re-arms immediately");
}

static void testCloselySpacedAttempts() {
    std::vector<uint16_t> values(100, LOW);
    append(values, 120, HIGH);
    append(values, 100, LOW);
    append(values, 120, HIGH);
    append(values, 120, LOW);

    const RunResult result = run(values);

    check(result.completed.size() == 2,
          "second closely spaced attempt is not blocked by a second refractory delay");

    check(result.completed[1].startSampleIndex == 320,
          "second attempt onset index preserved");
}

static void testMaximumDurationAndRefractory() {
    check(utteranceDetectorBegin(cfg),
          "detector initializes for max duration test");

    for (uint32_t i = 0; i < 1200; ++i) {
        const uint16_t env = (i < 100 || i >= 1101) ? LOW : HIGH;
        utteranceDetectorProcess(env, i, 1000U + i * 1000U);
    }

    UtteranceSegment segment{};

    check(utteranceDetectorGetCompleted(&segment),
          "max duration emits completion");

    check(segment.startSampleIndex == 100,
          "max duration segment onset correct");

    check(segment.endSampleIndex == 1100,
          "max duration boundary correct");

    check(utteranceDetectorGetState() == UTTERANCE_REFRACTORY,
          "continuous activation enters refractory state");
}

static void testInvalidConfigAndAbort() {
    const UtteranceConfig invalid[] = {
        {0, 50, 100, 1000, 100},
        {500, 50, 100, 1000, 0},
        {500, 50, 100, 1000, 600},
        {500, 0, 100, 1000, 300},
        {500, 50, 100, 50, 300},
        {500, 50, 100, 1000, 3001},
        {500, UINT32_MAX / 1000UL + 1UL, 100, 2000, 300}
    };

    for (const auto& item : invalid)
        check(!utteranceDetectorBegin(item),
              "invalid config rejected");

    check(utteranceDetectorBegin(cfg),
          "valid config works after invalid config");

    for (uint32_t i = 0; i < 10; ++i)
        utteranceDetectorProcess(HIGH, i, 1000U + i * 1000U);

    utteranceDetectorAbort();

    check(utteranceDetectorGetState() == UTTERANCE_REFRACTORY,
          "abort enters refractory state");

    uint32_t onset = 0;

    check(!utteranceDetectorGetStarted(&onset),
          "abort clears pending start event");
}

static void testExactThresholdBoundaries() {
    check(utteranceDetectorBegin(cfg),
          "detector initializes for threshold-boundary test");

    utteranceDetectorProcess(499, 10, 10000);

    check(utteranceDetectorGetState() == UTTERANCE_IDLE,
          "value below activation threshold remains idle");

    for (uint32_t i = 0; i <= 50; ++i)
        utteranceDetectorProcess(500, 20 + i, 20000 + i * 1000);

    uint32_t onset = 0;

    check(utteranceDetectorGetStarted(&onset),
          "value equal to activation threshold is accepted");

    check(onset == 20,
          "exact-threshold onset uses first candidate sample");

    for (uint32_t i = 0; i < 150; ++i)
        utteranceDetectorProcess(300, 71 + i, 71000 + i * 1000);

    UtteranceSegment segment{};

    check(!utteranceDetectorGetCompleted(&segment),
          "value equal to release threshold prevents quiet completion");

    for (uint32_t i = 0; i <= 100; ++i)
        utteranceDetectorProcess(299, 221 + i, 221000 + i * 1000);

    check(utteranceDetectorGetCompleted(&segment),
          "value below release threshold permits quiet completion");
}

static void testTimestampRollover() {
    check(utteranceDetectorBegin(cfg),
          "detector initializes for timestamp rollover test");

    const uint32_t startTime = UINT32_MAX - 20000U;

    for (uint32_t i = 0; i <= 50; ++i) {
        utteranceDetectorProcess(
            500, 1000 + i, startTime + i * 1000U
        );
    }

    uint32_t onset = 0;

    check(utteranceDetectorGetStarted(&onset),
          "activation confirmation works across uint32 timestamp rollover");

    check(onset == 1000,
          "rollover onset sample index is preserved");

    for (uint32_t i = 51; i < 60; ++i)
        utteranceDetectorProcess(
            300, 1000 + i, startTime + i * 1000U
        );

    for (uint32_t i = 60; i <= 159; ++i)
        utteranceDetectorProcess(
            299, 1000 + i, startTime + i * 1000U
        );

    UtteranceSegment segment{};

    check(utteranceDetectorGetCompleted(&segment),
          "quiet completion works across uint32 timestamp rollover");

    check(segment.startTimestampUs == startTime,
          "rollover segment retains original start timestamp");

    check(segment.endTimestampUs == startTime + 159U * 1000U,
          "rollover segment retains wrapped end timestamp");
}

static void testResetAndPendingCompletionEvent() {
    check(utteranceDetectorBegin(cfg),
          "detector initializes for reset test");

    for (uint32_t i = 0; i <= 50; ++i)
        utteranceDetectorProcess(HIGH, i, 1000U + i * 1000U);

    for (uint32_t i = 51; i <= 151; ++i)
        utteranceDetectorProcess(LOW, i, 1000U + i * 1000U);

    check(utteranceDetectorGetState() == UTTERANCE_IDLE,
          "detector re-arms after completion");

    check(!utteranceDetectorGetCompleted(nullptr),
          "null completion output is rejected without consuming pending event");

    utteranceDetectorReset();

    check(utteranceDetectorGetState() == UTTERANCE_IDLE,
          "reset restores IDLE state");

    UtteranceSegment segment{};

    check(!utteranceDetectorGetCompleted(&segment),
          "reset clears pending completion event");

    for (uint32_t i = 200; i <= 250; ++i)
        utteranceDetectorProcess(
            HIGH, i, 500000U + (i - 200U) * 1000U
        );

    for (uint32_t i = 251; i <= 351; ++i)
        utteranceDetectorProcess(
            LOW, i, 551000U + (i - 251U) * 1000U
        );

    check(utteranceDetectorGetCompleted(&segment),
          "fresh completion event is available after reset");

    check(segment.startSampleIndex == 200,
          "fresh segment starts from the post-reset onset");

    check(segment.completed,
          "completed flag is set on returned segment");
}

// NEW TEST 9
// Verify that refractory timing starts when the signal becomes quiet.
static void testMaximumDurationWaitsForQuietInterval() {
    check(utteranceDetectorBegin(cfg),
          "detector initializes for refractory boundary test");

    for (uint32_t i = 0; i <= 1000; ++i) {
        utteranceDetectorProcess(
            HIGH, i, 1000000U + i * 1000U
        );
    }

    UtteranceSegment segment{};

    check(utteranceDetectorGetCompleted(&segment),
          "maximum duration produces completion");

    check(utteranceDetectorGetState() == UTTERANCE_REFRACTORY,
          "maximum duration enters refractory while signal is active");

    // First quiet sample: 2,001,000 us.
    utteranceDetectorProcess(LOW, 1001, 2001000U);

    // 99 ms of quiet time is not enough.
    for (uint32_t i = 1002; i <= 1100; ++i) {
        utteranceDetectorProcess(
            LOW, i, 1000000U + i * 1000U
        );
    }

    check(utteranceDetectorGetState() == UTTERANCE_REFRACTORY,
          "detector remains refractory before full quiet interval");

    // Exactly 100 ms after the first quiet sample.
    utteranceDetectorProcess(LOW, 1101, 2101000U);

    check(utteranceDetectorGetState() == UTTERANCE_IDLE,
          "detector returns to idle after full quiet interval");
}

// NEW TEST 10
// Verify refractory timing when the first quiet timestamp is zero.
static void testRefractoryTimestampZero() {
    check(utteranceDetectorBegin(cfg),
          "detector initializes for zero timestamp test");

    // Maximum-duration completion occurs at UINT32_MAX.
    const uint32_t startTime = UINT32_MAX - 1000000U;

    for (uint32_t i = 0; i <= 1000; ++i) {
        utteranceDetectorProcess(
            HIGH, i, startTime + i * 1000U
        );
    }

    check(utteranceDetectorGetState() == UTTERANCE_REFRACTORY,
          "maximum duration enters refractory before timestamp rollover");

    // First quiet sample occurs at timestamp zero after rollover.
    utteranceDetectorProcess(LOW, 1001, 0U);

    // At 99 ms after zero, detector must still be refractory.
    for (uint32_t i = 1002; i <= 1100; ++i) {
        utteranceDetectorProcess(
            LOW, i, (i - 1001U) * 1000U
        );
    }

    check(utteranceDetectorGetState() == UTTERANCE_REFRACTORY,
          "detector remains refractory before 100 ms quiet interval");

    // At exactly 100 ms after timestamp zero.
    utteranceDetectorProcess(LOW, 1101, 100000U);

    check(utteranceDetectorGetState() == UTTERANCE_IDLE,
          "refractory timer completes correctly after timestamp zero");
}


// NEW TEST 11
// Maximum duration must preserve a partially elapsed quiet interval.
static void testMaximumDurationWithPartialQuietInterval() {
    check(utteranceDetectorBegin(cfg),
          "detector initializes for partial quiet interval test");

    // Start an utterance at timestamp zero and keep it active through 901 ms.
    for (uint32_t i = 0; i <= 901; ++i) {
        utteranceDetectorProcess(HIGH, i, i * 1000U);
    }

    // Signal becomes quiet at 902 ms. At 1000 ms, only 99 ms of
    // the required 100 ms quiet interval has elapsed.
    for (uint32_t i = 902; i <= 1000; ++i) {
        utteranceDetectorProcess(LOW, i, i * 1000U);
    }

    UtteranceSegment segment{};

    check(utteranceDetectorGetCompleted(&segment),
          "maximum duration emits completion");

    check(segment.endSampleIndex == 1000,
          "maximum-duration boundary is preserved");

    check(utteranceDetectorGetState() == UTTERANCE_REFRACTORY,
          "detector remains refractory after only 99 ms of quiet");

    // One additional millisecond completes the required quiet interval.
    utteranceDetectorProcess(LOW, 1001, 1001000U);

    check(utteranceDetectorGetState() == UTTERANCE_IDLE,
          "detector returns to idle after remaining quiet interval");
}

int main() {
    testQuietAndShortSpike();
    testHysteresisAndQuietCompletion();
    testCloselySpacedAttempts();
    testMaximumDurationAndRefractory();
    testInvalidConfigAndAbort();
    testExactThresholdBoundaries();
    testTimestampRollover();
    testResetAndPendingCompletionEvent();
    testMaximumDurationWaitsForQuietInterval();
    testRefractoryTimestampZero();
    testMaximumDurationWithPartialQuietInterval();

    std::cout << "PASS: utterance detector tests (11 groups)\n";
    return 0;
}
