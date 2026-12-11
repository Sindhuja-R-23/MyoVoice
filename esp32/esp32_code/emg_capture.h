#ifndef EMG_CAPTURE_H
#define EMG_CAPTURE_H

#include <Arduino.h>

// EMG sample structure
struct EMGSample {
    uint32_t sampleIndex;
    uint32_t timestampUs;
    uint16_t rawValue;
    uint16_t envValue;
    uint16_t throatValue;
};

// Fixed-size pre-trigger buffer
#define EMG_BUFFER_SIZE 256

// Initialize EMG capture
void emgCaptureBegin(int rawPin, int envPin, int throatPin);

// Capture one EMG sample
void emgCaptureSample();

// Get the latest sample index
uint32_t emgGetLatestSampleIndex();

// Get the number of buffer overruns
uint32_t emgGetOverrunCount();

// Copy stored samples into another buffer
size_t emgCopyBuffer(
    EMGSample *destination,
    size_t maxSamples
);

#endif