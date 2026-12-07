#include "rt.h"

#define GICD (RT_QEMU ? 0xff841000UL : 0x107fff9000UL)
#define GICC (RT_QEMU ? 0xff842000UL : 0x107fffa000UL)
enum { TIMER_ID = 26 };
#define REG32(address) (*(volatile uint32_t *)(address))

uint64_t rt_now(void)
{
    uint64_t ticks;
    __asm__ volatile("isb; mrs %0, cntpct_el0" : "=r"(ticks) :: "memory");
    return ticks;
}

uint32_t rt_frequency(void)
{
    uint64_t hz;
    __asm__ volatile("mrs %0, cntfrq_el0" : "=r"(hz));
    return hz;
}

void rt_platform_init(void)
{
    __asm__ volatile("msr cnthp_ctl_el2, xzr; isb" ::: "memory");
    *(volatile uint8_t *)(GICD + 0x400 + TIMER_ID) = 0x80;
    REG32(GICD + 0x100) = 1U << TIMER_ID;
    REG32(GICC + 4) = 0xff;
    REG32(GICD) = 1;
    REG32(GICC) = 1;
    uint64_t hcr;
    __asm__ volatile("mrs %0, hcr_el2" : "=r"(hcr));
    hcr |= 1U << 4;
    __asm__ volatile("dsb sy; msr hcr_el2, %0; isb" :: "r"(hcr) : "memory");
}

void rt_set_alarm(uint64_t deadline)
{
    uint64_t enabled = deadline != UINT64_MAX;
    __asm__ volatile("msr cnthp_cval_el2, %0; msr cnthp_ctl_el2, %1; isb"
                     :: "r"(deadline), "r"(enabled) : "memory");
}

unsigned rt_irq_ack(void)
{
    return REG32(GICC + 0xc);
}

void rt_irq_eoi(unsigned raw)
{
    REG32(GICC + 0x10) = raw;
    __asm__ volatile("dsb sy" ::: "memory");
}

void rt_export(const volatile uint32_t *words, unsigned count)
{
    if (RT_QEMU)
        return;
    for (unsigned i = 0; i < count; ++i) {
        uint64_t status;
        do {
            __asm__ volatile("mrs %0, mdccsr_el0" : "=r"(status));
        } while (status & (1U << 29));
        __asm__ volatile("msr dbgdtrtx_el0, %0" :: "r"((uint64_t)words[i]));
    }
}
