#include "rt.h"
#include "workload.h"

enum { SAMPLES = 16, REPORT_WORDS = 6 + SAMPLES * 5 };
static volatile uint32_t report[REPORT_WORDS] __attribute__((section(".rt_report")));
static struct rt_mutex sensor;
static uint64_t epoch;
static uint32_t hz;

static uint64_t ticks(unsigned microseconds)
{
    return (uint64_t)hz * microseconds / 1000000U;
}

static uint64_t trial(unsigned index)
{
    return epoch + ticks(5000U * (index + 1));
}

static uint32_t relative(uint64_t time)
{
    return (uint32_t)(time - epoch);
}

static void spin_until(uint64_t end)
{
    while (rt_now() < end)
        __asm__ volatile("yield");
}

static void low(void)
{
    for (unsigned index = 0; index < SAMPLES; ++index) {
        uint64_t start = trial(index);
        rt_sleep_until(start);
        if (!rt_lock(&sensor))
            rt_panic();
        /* Model a bounded critical section on the sensor data. */
        spin_until(start + ticks(900));
        rt_unlock(&sensor);
    }
    rt_finish();
}

static void medium(void)
{
    for (unsigned index = 0; index < SAMPLES; ++index) {
        uint64_t start = trial(index);
        rt_sleep_until(start + ticks(300));
        spin_until(start + ticks(2400));
    }
    rt_finish();
}

static void high(void)
{
    uint32_t checksum = 0;
    for (unsigned index = 0; index < SAMPLES; ++index) {
        bool enabled = index >= SAMPLES / 2;
        rt_set_inheritance(enabled);
        uint64_t release = trial(index) + ticks(600);
        rt_sleep_until(release);
        uint64_t start = rt_now();
        if (!rt_lock(&sensor))
            rt_panic();
        uint64_t locked = rt_now();
        /* The empty asm forces the job to consume its input on every release. */
        const int32_t *data = rt_trace;
        __asm__ volatile("" : "+r"(data) :: "memory");
        checksum += rt_vibration(data, sizeof(rt_trace) / sizeof(rt_trace[0]));
        rt_unlock(&sensor);
        uint64_t finish = rt_now();
        volatile uint32_t *sample = &report[6 + index * 5];
        sample[0] = enabled;
        sample[1] = relative(release);
        sample[2] = relative(start);
        sample[3] = relative(locked);
        sample[4] = relative(finish);
    }
    report[1] = hz;
    report[2] = rt_last_irq;
    report[3] = rt_preemptions;
    report[4] = SAMPLES;
    report[5] = checksum;
    __asm__ volatile("dsb sy" ::: "memory");
    report[0] = 0x31545241; /* ART1 */
    __asm__ volatile("dsb sy" ::: "memory");
    rt_export(report, REPORT_WORDS);
    rt_finish();
}

_Noreturn void rt_main(void)
{
    report[0] = 0;
    rt_fault = 0;
    hz = rt_frequency();
    if (hz < 1000000U)
        rt_panic();
    epoch = rt_now();
    rt_start(low, medium, high);
}
