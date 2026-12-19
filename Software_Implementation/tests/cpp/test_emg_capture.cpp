#include "emg_capture.h"
#include "Arduino.h"
#include <cstdlib>
#include <iostream>

static void check(bool condition, const char* message) {
    if (!condition) { std::cerr << "FAIL: " << message << '\n'; std::exit(1); }
}

static uint32_t generated = 0;
static void sampleOnce() {
    const uint16_t raw = static_cast<uint16_t>(100 + (generated % 1000));
    const uint16_t env = static_cast<uint16_t>(200 + (generated % 1000));
    const uint16_t throat = static_cast<uint16_t>(300 + (generated % 1000));
    mockSetAnalogValues(raw, env, throat);
    emgCaptureSample();
    mockAdvanceMicros(1000);
    ++generated;
}

static void testAllChannelsInPretriggerAndActiveSegment() {
    generated = 0;
    mockResetClock();
    emgCaptureBegin(34, 35, 36);
    for (int i = 0; i < 300; ++i) sampleOnce();

    // Candidate onset at 250; pre-trigger begins at sample 150.
    check(emgBeginUtterance(250), "begin utterance with 100 pre-trigger samples");
    size_t count = 0;
    uint32_t first = 0, last = 0;
    check(!emgIsUtteranceReady(), "segment is not ready while capturing");
    check(emgIsCapturingUtterance(), "capture state set");

    for (int i = 0; i < 2; ++i) sampleOnce();
    check(emgCompleteUtterance(301), "complete at last stored sample");
    check(emgGetUtteranceInfo(&count, &first, &last), "segment metadata available");
    check(count == 152, "pre-trigger plus already captured and active samples counted");
    check(first == 150 && last == 301, "segment index boundaries preserved");

    EMGSegmentSample chunk[4]{};
    check(emgReadUtteranceChunk(0, chunk, 4) == 4, "read first segment chunk");
    check(chunk[0].sampleIndex == 150, "first pre-trigger index correct");
    check(chunk[0].rawValue == 250, "pre-trigger RAW copied");
    check(chunk[0].envValue == 350, "pre-trigger ENV copied");
    check(chunk[0].throatValue == 450, "pre-trigger throat copied");

    EMGSegmentSample active{};
    check(emgReadUtteranceChunk(151, &active, 1) == 1, "read active tail sample");
    check(active.sampleIndex == 301, "active sample index correct");
    check(active.rawValue == static_cast<uint16_t>(100 + (301 % 1000)), "active RAW copied");
    check(active.envValue == static_cast<uint16_t>(200 + (301 % 1000)), "active ENV copied");
    check(active.throatValue == static_cast<uint16_t>(300 + (301 % 1000)), "active throat copied");

    check(!emgBeginUtterance(250), "completed storage rejects overwrite");
    check(emgGetBusyAttemptCount() == 1, "busy attempt is counted");
    emgReleaseUtterance();
    check(!emgIsUtteranceReady(), "release clears completed segment");
}

static void testBufferOverrunAndSegmentOverflow() {
    generated = 0;
    mockResetClock();
    emgCaptureBegin(34, 35, 36);
    for (int i = 0; i < 300; ++i) sampleOnce();
    check(emgGetOverrunCount() == 44, "rolling buffer overwrites are counted");

    const uint32_t onset = emgGetLatestSampleIndex() - 50;
    check(emgBeginUtterance(onset), "start segment for overflow test");
    // At this point the copied pre-trigger plus onset-confirmation history
    // contains latestIndex - (onset - 100) + 1 = 150 samples.
    const size_t initialCount = 150;
    const size_t remaining = EMG_SEGMENT_MAX_SAMPLES - initialCount;
    for (size_t i = 0; i < remaining + 1; ++i) sampleOnce();
    check(emgHasUtteranceError(), "overflow sets capture error");
    check(emgGetSegmentOverflowCount() == 1, "segment overflow counter increments");
    check(!emgIsCapturingUtterance(), "overflow stops active capture");
}

int main() {
    testAllChannelsInPretriggerAndActiveSegment();
    testBufferOverrunAndSegmentOverflow();
    std::cout << "PASS: EMG capture tests (2 groups)\n";
    return 0;
}
