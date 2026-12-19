#include "Arduino.h"

MockSerial Serial;
static uint16_t values[3] = {0, 0, 0};
static uint32_t clockUs = 1;

void pinMode(int, int) {}
uint16_t analogRead(int pin) {
    if (pin == 34) return values[0];
    if (pin == 35) return values[1];
    if (pin == 36) return values[2];
    return 0;
}
uint32_t micros() { return clockUs; }
void mockSetAnalogValues(uint16_t raw, uint16_t env, uint16_t throat) {
    values[0] = raw; values[1] = env; values[2] = throat;
}
void mockAdvanceMicros(uint32_t amount) { clockUs += amount; }
void mockResetClock() { clockUs = 1; }
