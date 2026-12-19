#ifndef MYOVOICE_MQTT_TRANSPORT_ADAPTER_H
#define MYOVOICE_MQTT_TRANSPORT_ADAPTER_H

#include <stdbool.h>

// PubSubClient-backed MQTT transport. The transport is optional: when the
// library or mqtt_config.h is absent, begin returns false and calls are safe.
bool myoMqttTransportBegin();
void myoMqttTransportLoop();
bool myoMqttTransportIsConnected();
bool myoMqttTransportPublish(const char *topic, const char *payload, void *context);

#endif
