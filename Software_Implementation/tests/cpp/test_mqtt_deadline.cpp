
#include "mqtt_deadline.h"

#include <cstdlib>
#include <iostream>
#include <cstdint>

static void check(bool condition, const char *message) {
    if (!condition) {
        std::cerr << "FAIL: " << message << '\n';
        std::exit(1);
    }
}

int main() {
    const uint32_t deadline = 30000UL;

    // Test 1: Before deadline.
    check(
        !myoMqttDeadlineExpired(29999UL, deadline),
        "deadline not expired before 30 seconds"
    );

    // Test 2: Exactly at deadline.
    check(
        myoMqttDeadlineExpired(30000UL, deadline),
        "deadline expires exactly at 30 seconds"
    );

    // Test 3: After deadline.
    check(
        myoMqttDeadlineExpired(31000UL, deadline),
        "deadline remains expired after 30 seconds"
    );

    // Test 4: Millis rollover.
    const uint32_t rolloverDeadline = 0x00000020UL;
    const uint32_t beforeRolloverDeadline = 0xFFFFFFF0UL;

    check(
        !myoMqttDeadlineExpired(
            beforeRolloverDeadline,
            rolloverDeadline
        ),
        "deadline not expired before rollover deadline"
    );

    check(
        myoMqttDeadlineExpired(
            rolloverDeadline,
            rolloverDeadline
        ),
        "deadline expires at rollover deadline"
    );

    check(
        myoMqttDeadlineExpired(
            0x00000030UL,
            rolloverDeadline
        ),
        "deadline remains expired after rollover"
    );

    std::cout << "PASS: MQTT deadline tests (4 groups)\n";

    return 0;
}
