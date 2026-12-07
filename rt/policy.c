#include "policy.h"

void rt_priorities(struct rt_task tasks[RT_TASKS], bool inherit)
{
    for (unsigned i = 0; i < RT_TASKS; ++i)
        tasks[i].effective = tasks[i].base;
    if (!inherit)
        return;
    /* Each pass propagates donations by at least one link in the wait graph. */
    for (unsigned pass = 1; pass < RT_TASKS; ++pass)
        for (unsigned i = 1; i < RT_TASKS; ++i) {
            struct rt_task *task = &tasks[i];
            struct rt_task *owner = task->waiting_on ? task->waiting_on->owner : 0;
            if (owner && owner->effective < task->effective)
                owner->effective = task->effective;
        }
}

struct rt_task *rt_best(struct rt_task tasks[RT_TASKS])
{
    struct rt_task *best = &tasks[RT_IDLE];
    for (unsigned i = 1; i < RT_TASKS; ++i)
        if (tasks[i].state == RT_READY && tasks[i].effective > best->effective)
            best = &tasks[i];
    return best;
}

struct rt_task *rt_waiter(struct rt_task tasks[RT_TASKS], struct rt_mutex *mutex)
{
    struct rt_task *best = 0;
    for (unsigned i = 1; i < RT_TASKS; ++i)
        if (tasks[i].waiting_on == mutex && (!best || tasks[i].effective > best->effective))
            best = &tasks[i];
    return best;
}

bool rt_would_deadlock(struct rt_task *task, const struct rt_mutex *mutex)
{
    for (struct rt_task *owner = mutex->owner; owner;) {
        if (owner == task)
            return true;
        owner = owner->waiting_on ? owner->waiting_on->owner : 0;
    }
    return false;
}
