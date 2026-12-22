#include "mqtt_segment_protocol.h"
#include <cstdlib>
#include <cstring>
#include <iostream>
#include <string>
#include <vector>

struct PublishedMessage {
    std::string topic;
    std::string payload;
};

struct Capture {
    std::vector<PublishedMessage> messages;
    bool failAtChunk = false;
    bool failChunkOnce = false;
};

static bool fakePublish(
    const char *topic,
    const char *payload,
    void *context
) {
    auto *capture = static_cast<Capture *>(context);

    if (std::strstr(topic, "/chunk") != nullptr) {
        if (capture->failAtChunk) {
            return false;
        }

        if (capture->failChunkOnce) {
            capture->failChunkOnce = false;
            return false;
        }
    }

    capture->messages.push_back({topic, payload});
    return true;
}

static void check(bool condition, const char *message) {
    if (!condition) {
        std::cerr << "FAIL: " << message << '\n';
        std::exit(1);
    }
}

int main() {
    EMGSegmentSample samples[50]{};

    for (uint32_t i = 0; i < 50; ++i) {
        samples[i].sampleIndex = 1000 + i;
        samples[i].timestampUs = 500000 + i * 1000;
        samples[i].rawValue = static_cast<uint16_t>(1000 + i);
        samples[i].envValue = static_cast<uint16_t>(500 + i);
        samples[i].throatValue = static_cast<uint16_t>(1500 + i);
    }

    // Test 1: Normal segment publication.
    Capture capture;

    check(
        myoMqttPublishSegment(
            "esp32-test", "seg_001", samples, 50, 1000,
            fakePublish, &capture
        ),
        "publish valid segment"
    );

    check(
        capture.messages.size() == 5,
        "start + 3 chunks + end messages"
    );

    check(
        capture.messages.front().topic ==
        "myovoice/v1/esp32-test/segments/seg_001/start",
        "start topic follows schema"
    );

    check(
        capture.messages[1].topic.compare(
            capture.messages[1].topic.size() - 6, 6, "/chunk"
        ) == 0,
        "chunk topic follows schema"
    );

    check(
        capture.messages.back().topic.compare(
            capture.messages.back().topic.size() - 4, 4, "/end"
        ) == 0,
        "end topic follows schema"
    );

    check(
        capture.messages[0].payload.find("\"sample_count\":50") !=
        std::string::npos,
        "start metadata includes sample count"
    );

    check(
        capture.messages[1].payload.find(
            "[1000,500000,1000,500,1500]"
        ) != std::string::npos,
        "chunk serializes all three sensor channels"
    );

    check(
        capture.messages.back().payload.find("\"chunk_count\":3") !=
        std::string::npos,
        "end metadata includes chunk count"
    );

    // Test 2: Transport failure stops publication.
    Capture failed;
    failed.failAtChunk = true;

    check(
        !myoMqttPublishSegment(
            "esp32-test", "seg_002", samples, 50, 1000,
            fakePublish, &failed
        ),
        "transport failure stops publication"
    );

    // Test 3: Discontinuous sample indexes are rejected.
    samples[10].sampleIndex += 1;

    Capture invalid;

    check(
        !myoMqttPublishSegment(
            "esp32-test", "seg_003", samples, 50, 1000,
            fakePublish, &invalid
        ),
        "discontinuous sample indexes rejected"
    );

    // Restore the sample index before the retry test.
    samples[10].sampleIndex -= 1;

    // Test 4: Failed publication followed by successful replay.
    Capture retry;
    retry.failChunkOnce = true;

    const char *retrySegmentId = "seg_retry_001";

    const bool firstAttempt = myoMqttPublishSegment(
        "esp32-test",
        retrySegmentId,
        samples,
        50,
        1000,
        fakePublish,
        &retry
    );

    check(
        !firstAttempt,
        "first attempt fails when a chunk publication fails"
    );

    check(
        retry.messages.size() == 1,
        "first attempt stops after successful start and failed first chunk"
    );

    const bool secondAttempt = myoMqttPublishSegment(
        "esp32-test",
        retrySegmentId,
        samples,
        50,
        1000,
        fakePublish,
        &retry
    );

    check(
        secondAttempt,
        "second attempt successfully republishes complete segment"
    );

    check(
        retry.messages.size() == 6,
        "retry produces a complete start + 3 chunks + end sequence"
    );

    check(
        retry.messages[0].topic == retry.messages[1].topic,
        "retry uses the same start topic and segment ID"
    );

    check(
        retry.messages[0].payload.find(
            "\"segment_id\":\"seg_retry_001\""
        ) != std::string::npos,
        "first attempt uses expected segment ID"
    );

    check(
        retry.messages[1].payload.find(
            "\"segment_id\":\"seg_retry_001\""
        ) != std::string::npos,
        "retry uses the same segment ID"
    );

    check(
        retry.messages.back().topic.find("/seg_retry_001/end") !=
        std::string::npos,
        "successful retry finishes with segment end"
    );

    std::cout << "PASS: MQTT segment protocol tests (4 groups)\n";

    return 0;
}
