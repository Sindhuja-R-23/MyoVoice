
#ifndef MYOVOICE_MQTT_TRANSPORT_ADAPTER_H
#define MYOVOICE_MQTT_TRANSPORT_ADAPTER_H

#include <stdbool.h>
#include <stdint.h>

// PubSubClient-backed MQTT transport.
// The transport is optional when ESP32 MQTT libraries are unavailable.
bool myoMqttTransportBegin();

void myoMqttTransportLoop();

bool myoMqttTransportIsConnected();

bool myoMqttTransportPublish(
    const char *topic,
    const char *payload,
    void *context
);

// Set an absolute deadline in the ESP32 millis() time domain.
// New MQTT publications will be rejected after this deadline.
void myoMqttTransportSetPublishDeadline(uint32_t deadlineMs);

// Disable the publication deadline.
void myoMqttTransportClearPublishDeadline();

#endif
