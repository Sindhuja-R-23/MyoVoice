#include "mqtt_transport_adapter.h"

#if __has_include(<WiFi.h>) && __has_include(<PubSubClient.h>) && __has_include("mqtt_config.h")
#define MYOVOICE_MQTT_TRANSPORT_ENABLED 1
#include <WiFi.h>
#include <PubSubClient.h>
#include <cstdio>
#include "mqtt_config.h"

#ifndef MYOVOICE_MQTT_PORT
#define MYOVOICE_MQTT_PORT 1883
#endif
#ifndef MYOVOICE_MQTT_DEVICE_ID
#define MYOVOICE_MQTT_DEVICE_ID "myovoice-esp32"
#endif

namespace {
WiFiClient networkClient;
PubSubClient mqttClient(networkClient);
uint32_t lastReconnectAttemptMs = 0;
volatile bool connectionState = false;
const uint32_t RECONNECT_INTERVAL_MS = 5000;

bool connectBroker() {
    if (WiFi.status() != WL_CONNECTED) return false;
    mqttClient.setSocketTimeout(2);
    char clientId[64];
    snprintf(clientId, sizeof(clientId), "%s-%04lx",
             MYOVOICE_MQTT_DEVICE_ID,
             static_cast<unsigned long>(ESP.getEfuseMac() & 0xFFFF));

#if defined(MYOVOICE_MQTT_USERNAME) && defined(MYOVOICE_MQTT_PASSWORD)
    connectionState = mqttClient.connect(clientId, MYOVOICE_MQTT_USERNAME, MYOVOICE_MQTT_PASSWORD);
#else
    connectionState = mqttClient.connect(clientId);
#endif
    return connectionState;
}
}

bool myoMqttTransportBegin() {
    mqttClient.setServer(MYOVOICE_MQTT_HOST, MYOVOICE_MQTT_PORT);
    // 24 samples/chunk fit comfortably in this buffer with JSON metadata.
    if (!mqttClient.setBufferSize(2048)) return false;
    lastReconnectAttemptMs = 0;
    connectionState = false;
    return connectBroker();
}

void myoMqttTransportLoop() {
    if (mqttClient.connected()) {
        mqttClient.loop();
        connectionState = mqttClient.connected();
        return;
    }
    connectionState = false;
    const uint32_t now = millis();
    if ((uint32_t)(now - lastReconnectAttemptMs) >= RECONNECT_INTERVAL_MS) {
        lastReconnectAttemptMs = now;
        connectBroker();
    }
}

bool myoMqttTransportIsConnected() {
    // Read-only cached state so diagnostics can query it from another task.
    return connectionState;
}

bool myoMqttTransportPublish(const char *topic, const char *payload, void *) {
    if (!mqttClient.connected() || topic == nullptr || payload == nullptr) {
        connectionState = false;
        return false;
    }
    // PubSubClient publishes QoS 0. The receiver still validates chunk indexes,
    // counts and the end marker; missing data is rejected rather than accepted.
    const bool accepted = mqttClient.publish(topic, payload, false);
    connectionState = mqttClient.connected();
    return accepted;
}

#else

bool myoMqttTransportBegin() { return false; }
void myoMqttTransportLoop() {}
bool myoMqttTransportIsConnected() { return false; }
bool myoMqttTransportPublish(const char *, const char *, void *) { return false; }

#endif
