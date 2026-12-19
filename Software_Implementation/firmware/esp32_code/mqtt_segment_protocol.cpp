#include "mqtt_segment_protocol.h"
#include <cstdio>
#include <cstring>

namespace {
constexpr size_t TOPIC_BUFFER_SIZE = 160;
constexpr size_t PAYLOAD_BUFFER_SIZE = 2048;

bool validToken(const char *value) {
    if (value == nullptr || value[0] == '\0') return false;
    for (const char *p = value; *p != '\0'; ++p) {
        const char c = *p;
        const bool allowed = (c >= 'a' && c <= 'z') ||
                             (c >= 'A' && c <= 'Z') ||
                             (c >= '0' && c <= '9') ||
                             c == '-' || c == '_';
        if (!allowed) return false;
    }
    return true;
}

bool makeTopic(char *out, size_t capacity, const char *deviceId,
               const char *segmentId, const char *phase) {
    const int written = std::snprintf(
        out, capacity, "myovoice/v1/%s/segments/%s/%s",
        deviceId, segmentId, phase);
    return written > 0 && static_cast<size_t>(written) < capacity;
}

bool publishJson(MyoMqttPublishFn publish, void *context,
                 const char *topic, const char *payload) {
    return publish != nullptr && publish(topic, payload, context);
}
}

bool myoMqttPublishSegmentFromReader(
    const char *deviceId,
    const char *segmentId,
    size_t sampleCount,
    uint32_t sampleRateHz,
    MyoMqttReadSamplesFn readSamples,
    void *readContext,
    MyoMqttPublishFn publish,
    void *publishContext) {

    if (!validToken(deviceId) || !validToken(segmentId) ||
        sampleCount == 0 || sampleCount > EMG_SEGMENT_MAX_SAMPLES ||
        sampleRateHz == 0 || readSamples == nullptr || publish == nullptr) {
        return false;
    }

    EMGSegmentSample firstSample{};
    EMGSegmentSample lastSample{};
    if (readSamples(0, &firstSample, 1, readContext) != 1 ||
        readSamples(sampleCount - 1, &lastSample, 1, readContext) != 1 ||
        static_cast<uint64_t>(static_cast<uint32_t>(lastSample.sampleIndex - firstSample.sampleIndex)) + 1ULL != sampleCount) {
        return false;
    }

    char topic[TOPIC_BUFFER_SIZE]{};
    char payload[PAYLOAD_BUFFER_SIZE]{};

    if (!makeTopic(topic, sizeof(topic), deviceId, segmentId, "start")) return false;
    const int startLength = std::snprintf(
        payload, sizeof(payload),
        "{\"type\":\"segment_start\",\"schema_version\":1,\"device_id\":\"%s\",\"segment_id\":\"%s\",\"sample_rate_hz\":%lu,\"sample_count\":%u,\"first_sample_index\":%lu,\"last_sample_index\":%lu,\"columns\":[\"sample_index\",\"timestamp_us\",\"emg_raw\",\"emg_env\",\"throat_adc\"]}",
        deviceId, segmentId, static_cast<unsigned long>(sampleRateHz),
        static_cast<unsigned>(sampleCount),
        static_cast<unsigned long>(firstSample.sampleIndex),
        static_cast<unsigned long>(lastSample.sampleIndex));
    if (startLength <= 0 || static_cast<size_t>(startLength) >= sizeof(payload) ||
        !publishJson(publish, publishContext, topic, payload)) return false;

    const size_t chunkCount = (sampleCount + MYO_MQTT_CHUNK_SAMPLES - 1) /
                              MYO_MQTT_CHUNK_SAMPLES;
    EMGSegmentSample chunkSamples[MYO_MQTT_CHUNK_SAMPLES]{};
    EMGSegmentSample previousSample{};
    bool havePreviousSample = false;
    for (size_t chunkIndex = 0; chunkIndex < chunkCount; ++chunkIndex) {
        if (!makeTopic(topic, sizeof(topic), deviceId, segmentId, "chunk")) return false;

        const size_t offset = chunkIndex * MYO_MQTT_CHUNK_SAMPLES;
        size_t count = sampleCount - offset;
        if (count > MYO_MQTT_CHUNK_SAMPLES) count = MYO_MQTT_CHUNK_SAMPLES;
        if (readSamples(offset, chunkSamples, count, readContext) != count) return false;

        int used = std::snprintf(
            payload, sizeof(payload),
            "{\"type\":\"segment_chunk\",\"schema_version\":1,\"segment_id\":\"%s\",\"chunk_index\":%u,\"samples\":[",
            segmentId, static_cast<unsigned>(chunkIndex));
        if (used <= 0 || static_cast<size_t>(used) >= sizeof(payload)) return false;

        for (size_t i = 0; i < count; ++i) {
            const EMGSegmentSample &sample = chunkSamples[i];
            if (sample.rawValue > 4095 || sample.envValue > 4095 || sample.throatValue > 4095) return false;
            if (havePreviousSample) {
                if (sample.sampleIndex != previousSample.sampleIndex + 1U) return false;
                const uint32_t delta = sample.timestampUs - previousSample.timestampUs;
                if (delta == 0 || delta >= 0x80000000UL) return false;
            }
            previousSample = sample;
            havePreviousSample = true;

            const int added = std::snprintf(
                payload + used, sizeof(payload) - static_cast<size_t>(used),
                "%s[%lu,%lu,%u,%u,%u]",
                i == 0 ? "" : ",",
                static_cast<unsigned long>(sample.sampleIndex),
                static_cast<unsigned long>(sample.timestampUs),
                static_cast<unsigned>(sample.rawValue),
                static_cast<unsigned>(sample.envValue),
                static_cast<unsigned>(sample.throatValue));
            if (added <= 0 || static_cast<size_t>(added) >= sizeof(payload) - static_cast<size_t>(used)) return false;
            used += added;
        }

        const int closing = std::snprintf(
            payload + used, sizeof(payload) - static_cast<size_t>(used), "]}");
        if (closing <= 0 || static_cast<size_t>(closing) >= sizeof(payload) - static_cast<size_t>(used)) return false;
        if (!publishJson(publish, publishContext, topic, payload)) return false;
    }

    if (!makeTopic(topic, sizeof(topic), deviceId, segmentId, "end")) return false;
    const int endLength = std::snprintf(
        payload, sizeof(payload),
        "{\"type\":\"segment_end\",\"schema_version\":1,\"segment_id\":\"%s\",\"chunk_count\":%u,\"sample_count\":%u}",
        segmentId, static_cast<unsigned>(chunkCount), static_cast<unsigned>(sampleCount));
    return endLength > 0 && static_cast<size_t>(endLength) < sizeof(payload) &&
           publishJson(publish, publishContext, topic, payload);
}

namespace {
struct ArrayReaderContext {
    const EMGSegmentSample *samples;
    size_t sampleCount;
};

size_t readArraySamples(size_t offset, EMGSegmentSample *destination,
                        size_t maxSamples, void *context) {
    if (destination == nullptr || context == nullptr) return 0;
    const auto *reader = static_cast<const ArrayReaderContext *>(context);
    if (reader->samples == nullptr || offset >= reader->sampleCount) return 0;
    const size_t available = reader->sampleCount - offset;
    const size_t count = maxSamples < available ? maxSamples : available;
    for (size_t i = 0; i < count; ++i) destination[i] = reader->samples[offset + i];
    return count;
}
}

bool myoMqttPublishSegment(
    const char *deviceId,
    const char *segmentId,
    const EMGSegmentSample *samples,
    size_t sampleCount,
    uint32_t sampleRateHz,
    MyoMqttPublishFn publish,
    void *context) {
    if (samples == nullptr || sampleCount == 0 ||
        sampleCount > EMG_SEGMENT_MAX_SAMPLES) return false;
    ArrayReaderContext reader{samples, sampleCount};
    return myoMqttPublishSegmentFromReader(
        deviceId, segmentId, sampleCount, sampleRateHz,
        readArraySamples, &reader, publish, context);
}
