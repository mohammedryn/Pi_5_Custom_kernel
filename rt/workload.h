#ifndef RT_WORKLOAD_H
#define RT_WORKLOAD_H
#include <stdint.h>

/* One block of synthetic accelerometer samples, in signed sensor counts. */
static const int32_t rt_trace[] = {
    0, 32, 128, 256, 320, 160, -64, -192,
    -320, -256, -96, 64, 192, 256, 128, 0,
};

static inline uint32_t rt_vibration(const int32_t *samples, unsigned count)
{
    int32_t value = 0, peak = 0;
    for (unsigned i = 0; i < count; ++i) {
        value += (samples[i] - value) / 4;
        int32_t magnitude = value < 0 ? -value : value;
        if (magnitude > peak)
            peak = magnitude;
    }
    return (uint32_t)peak;
}
#endif
