#ifndef MYOVOICE_MQTT_SEGMENT_PROTOCOL_H
#define MYOVOICE_MQTT_SEGMENT_PROTOCOL_H

#include "emg_capture.h"
#include <cstddef>
#include <cstdint>

// Transport adapter supplied by the application. It should return true only
// when the MQTT library accepted the publication (and, for QoS 1, PUBACK was
// received if the library exposes that synchronously).
typedef bool (*MyoMqttPublishFn)(
    const char *topic,
    const char *payload,
    void *context);

typedef size_t (*MyoMqttReadSamplesFn)(
    size_t offset,
    EMGSegmentSample *destination,
    size_t maxSamples,
    void *context);

static constexpr size_t MYO_MQTT_CHUNK_SAMPLES = 24;

// Streaming form: reads small chunks from the capture store and does not
// allocate a second 5,200-sample segment buffer.
bool myoMqttPublishSegmentFromReader(
    const char *deviceId,
    const char *segmentId,
    size_t sampleCount,
    uint32_t sampleRateHz,
    MyoMqttReadSamplesFn readSamples,
    void *readContext,
    MyoMqttPublishFn publish,
    void *publishContext);

// Convenience form for an already-contiguous segment buffer.
bool myoMqttPublishSegment(
    const char *deviceId,
    const char *segmentId,
    const EMGSegmentSample *samples,
    size_t sampleCount,
    uint32_t sampleRateHz,
    MyoMqttPublishFn publish,
    void *context);

#endif
