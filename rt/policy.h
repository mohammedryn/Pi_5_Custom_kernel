#ifndef RT_POLICY_H
#define RT_POLICY_H

#include <stdbool.h>
#include <stdint.h>

enum { RT_TASKS = 4, RT_IDLE = 0 };
enum rt_state { RT_READY, RT_SLEEPING, RT_BLOCKED, RT_FINISHED };

struct rt_mutex;
struct rt_task {
    uint64_t *frame;
    uint64_t wake;
    struct rt_mutex *waiting_on;
    enum rt_state state;
    unsigned base, effective;
};

struct rt_mutex { struct rt_task *owner; };
void rt_priorities(struct rt_task tasks[RT_TASKS], bool inherit);
struct rt_task *rt_best(struct rt_task tasks[RT_TASKS]);
struct rt_task *rt_waiter(struct rt_task tasks[RT_TASKS], struct rt_mutex *mutex);
bool rt_would_deadlock(struct rt_task *task, const struct rt_mutex *mutex);
#endif
