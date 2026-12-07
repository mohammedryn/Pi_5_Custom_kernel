#ifndef ARGUS_RT_H
#define ARGUS_RT_H
#include "policy.h"

uint64_t rt_now(void);
uint32_t rt_frequency(void);
void rt_platform_init(void);
void rt_set_alarm(uint64_t deadline);
unsigned rt_irq_ack(void);
void rt_irq_eoi(unsigned raw);
void rt_export(const volatile uint32_t *words, unsigned count);

_Noreturn void rt_start(void (*low)(void), void (*medium)(void), void (*high)(void));
_Noreturn void rt_finish(void);
void rt_sleep_until(uint64_t deadline);
void rt_set_inheritance(bool enabled);
bool rt_lock(struct rt_mutex *mutex);
void rt_unlock(struct rt_mutex *mutex);
_Noreturn void rt_panic(void);

extern volatile uint32_t rt_fault;
extern volatile uint32_t rt_preemptions;
extern volatile uint32_t rt_last_irq;
#endif
