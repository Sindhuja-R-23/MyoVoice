#pragma once

// Copy this file to mqtt_config.h (do not commit the real file if it contains
// credentials). Use the LAN IP of the computer running Mosquitto, not localhost.
#define MYOVOICE_MQTT_HOST "192.168.1.100"
#define MYOVOICE_MQTT_PORT 1883
#define MYOVOICE_MQTT_DEVICE_ID "myovoice-esp32"

// Optional broker authentication:
// #define MYOVOICE_MQTT_USERNAME "your_username"
// #define MYOVOICE_MQTT_PASSWORD "your_password"
