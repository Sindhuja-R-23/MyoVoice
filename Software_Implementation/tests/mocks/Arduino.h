#pragma once
#include <cstddef>
#include <cstdint>

using std::size_t;

struct portMUX_TYPE { int unused; };
#define portMUX_INITIALIZER_UNLOCKED {0}
#define portENTER_CRITICAL(mux) ((void)(mux))
#define portEXIT_CRITICAL(mux) ((void)(mux))

static constexpr int INPUT = 0;

void pinMode(int pin, int mode);
uint16_t analogRead(int pin);
uint32_t micros();
void mockSetAnalogValues(uint16_t raw, uint16_t env, uint16_t throat);
void mockAdvanceMicros(uint32_t amount);
void mockResetClock();

class MockSerial {
public:
    void println(const char*) {}
    template <typename... Args> void printf(const char*, Args...) {}
};
extern MockSerial Serial;
