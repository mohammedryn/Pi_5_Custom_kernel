#include "rt.h"
#include "context.h"

enum { FRAME_WORDS = RT_FRAME_BYTES / 8, STACK_WORDS = 512 };
static struct rt_task tasks[RT_TASKS];
static _Alignas(16) uint64_t stacks[RT_TASKS][STACK_WORDS];
static struct rt_task *current;
static bool inherit;
volatile uint32_t rt_preemptions, rt_last_irq;
volatile uint32_t rt_fault __attribute__((section(".rt_fault")));

extern _Noreturn void rt_restore(uint64_t *frame);
extern void rt_reschedule(void);

static void irq_disable(void)
{
    __asm__ volatile("msr daifset, #2" ::: "memory");
}

static void irq_enable(void)
{
    __asm__ volatile("msr daifclr, #2" ::: "memory");
}

_Noreturn void rt_panic(void)
{
    irq_disable();
    rt_fault = 1;
    __asm__ volatile("dsb sy" ::: "memory");
    for (;;)
        __asm__ volatile("wfe");
}

static void idle(void)
{
    for (;;)
        __asm__ volatile("wfi");
}

static struct rt_task *select_next(void)
{
    uint64_t now = rt_now(), next = UINT64_MAX;
    for (unsigned i = 1; i < RT_TASKS; ++i) {
        if (tasks[i].state != RT_SLEEPING)
            continue;
        if (tasks[i].wake <= now)
            tasks[i].state = RT_READY;
        else if (tasks[i].wake < next)
            next = tasks[i].wake;
    }
    rt_set_alarm(next);
    return rt_best(tasks);
}

uint64_t *rt_schedule(uint64_t *frame)
{
    current->frame = frame;
    current = select_next();
    return current->frame;
}

uint64_t *rt_timer_irq(uint64_t *frame)
{
    unsigned raw = rt_irq_ack(), id = raw & 1023U;
    if (id >= 1020)
        return frame;
    if (id != 26)
        rt_panic();

    struct rt_task *interrupted = current;
    uint64_t *next = rt_schedule(frame);
    rt_irq_eoi(raw);
    rt_last_irq = id;
    if (interrupted != current && interrupted != &tasks[RT_IDLE])
        ++rt_preemptions;
    return next;
}

_Noreturn void rt_start(void (*low)(void), void (*medium)(void), void (*high)(void))
{
    void (*const entries[])(void) = {idle, low, medium, high};
    for (unsigned i = 0; i < RT_TASKS; ++i) {
        uint64_t *frame = &stacks[i][STACK_WORDS - FRAME_WORDS];
        frame[RT_FRAME_LR / 8] = (uintptr_t)rt_panic;
        frame[RT_FRAME_PC / 8] = (uintptr_t)entries[i];
        frame[RT_FRAME_PSTATE / 8] = RT_SPSR_EL2H; /* IRQ unmasked, D/A/F masked. */
        tasks[i] = (struct rt_task){.frame = frame, .base = i, .effective = i};
    }
    rt_platform_init();
    current = select_next();
    rt_restore(current->frame);
}

void rt_sleep_until(uint64_t deadline)
{
    irq_disable();
    if (deadline > rt_now()) {
        current->wake = deadline;
        current->state = RT_SLEEPING;
        rt_reschedule();
    }
    irq_enable();
}

_Noreturn void rt_finish(void)
{
    irq_disable();
    current->state = RT_FINISHED;
    rt_reschedule();
    rt_panic();
}

void rt_set_inheritance(bool enabled)
{
    irq_disable();
    inherit = enabled;
    rt_priorities(tasks, inherit);
    rt_reschedule();
    irq_enable();
}

bool rt_lock(struct rt_mutex *mutex)
{
    irq_disable();
    if (rt_would_deadlock(current, mutex)) {
        irq_enable();
        return false;
    }
    if (mutex->owner) {
        current->waiting_on = mutex;
        current->state = RT_BLOCKED;
        rt_priorities(tasks, inherit);
        rt_reschedule();
    } else {
        mutex->owner = current;
    }
    irq_enable();
    return true;
}

void rt_unlock(struct rt_mutex *mutex)
{
    irq_disable();
    if (mutex->owner != current)
        rt_panic();
    struct rt_task *waiter = rt_waiter(tasks, mutex);
    mutex->owner = waiter;
    if (waiter) {
        waiter->waiting_on = 0;
        waiter->state = RT_READY;
    }
    rt_priorities(tasks, inherit);
    rt_reschedule();
    irq_enable();
}
