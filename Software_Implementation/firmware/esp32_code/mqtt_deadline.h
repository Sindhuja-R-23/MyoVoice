#ifndef MYOVOICE_MQTT_DEADLINE_H
#define MYOVOICE_MQTT_DEADLINE_H

#include <stdint.h>

// Returns true when the deadline has been reached or passed.
//
// Uses unsigned subtraction to safely handle millis() rollover.
// Deadline intervals must be less than half the uint32_t range.
inline bool myoMqttDeadlineExpired(
    uint32_t now,
    uint32_t deadline
) {
    return static_cast<uint32_t>(now - deadline) < 0x80000000UL;
}

#endif
