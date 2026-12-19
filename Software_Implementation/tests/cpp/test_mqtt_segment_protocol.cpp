#include "mqtt_segment_protocol.h"
#include <cstdlib>
#include <cstring>
#include <iostream>
#include <string>
#include <vector>

struct PublishedMessage { std::string topic; std::string payload; };
struct Capture { std::vector<PublishedMessage> messages; bool failAtChunk = false; };

static bool fakePublish(const char *topic, const char *payload, void *context) {
    auto *capture = static_cast<Capture *>(context);
    if (capture->failAtChunk && std::strstr(topic, "/chunk") != nullptr) return false;
    capture->messages.push_back({topic, payload});
    return true;
}

static void check(bool condition, const char *message) {
    if (!condition) { std::cerr << "FAIL: " << message << '\n'; std::exit(1); }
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

    Capture capture;
    check(myoMqttPublishSegment("esp32-test", "seg_001", samples, 50, 1000,
                               fakePublish, &capture), "publish valid segment");
    check(capture.messages.size() == 5, "start + 3 chunks + end messages");
    check(capture.messages.front().topic == "myovoice/v1/esp32-test/segments/seg_001/start",
          "start topic follows schema");
    check(capture.messages[1].topic.compare(capture.messages[1].topic.size() - 6, 6, "/chunk") == 0,
          "chunk topic follows schema");
    check(capture.messages.back().topic.compare(capture.messages.back().topic.size() - 4, 4, "/end") == 0,
          "end topic follows schema");
    check(capture.messages[0].payload.find("\"sample_count\":50") != std::string::npos,
          "start metadata includes sample count");
    check(capture.messages[1].payload.find("[1000,500000,1000,500,1500]") != std::string::npos,
          "chunk serializes all three sensor channels");
    check(capture.messages.back().payload.find("\"chunk_count\":3") != std::string::npos,
          "end metadata includes chunk count");

    Capture failed;
    failed.failAtChunk = true;
    check(!myoMqttPublishSegment("esp32-test", "seg_002", samples, 50, 1000,
                                fakePublish, &failed), "transport failure stops publication");

    samples[10].sampleIndex += 1;
    Capture invalid;
    check(!myoMqttPublishSegment("esp32-test", "seg_003", samples, 50, 1000,
                                fakePublish, &invalid), "discontinuous sample indexes rejected");

    std::cout << "PASS: MQTT segment protocol tests (3 groups)\n";
    return 0;
}
