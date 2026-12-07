#include "policy.h"
#include <assert.h>

int main(void)
{
    struct rt_task tasks[RT_TASKS] = {
        {.base = 0}, {.base = 1}, {.base = 2}, {.base = 3},
    };
    struct rt_mutex first = {.owner = &tasks[1]}, second = {.owner = &tasks[2]};
    tasks[3].state = RT_BLOCKED;
    tasks[3].waiting_on = &first;
    rt_priorities(tasks, false);
    assert(rt_best(tasks) == &tasks[2]);
    rt_priorities(tasks, true);
    assert(rt_best(tasks) == &tasks[1]);
    assert(rt_waiter(tasks, &first) == &tasks[3]);

    tasks[1].state = RT_BLOCKED;
    tasks[1].waiting_on = &second;
    assert(rt_would_deadlock(&tasks[2], &first));
    rt_priorities(tasks, true);
    assert(tasks[2].effective == 3 && rt_best(tasks) == &tasks[2]);

    tasks[1].state = RT_READY;
    tasks[1].waiting_on = 0;
    tasks[3].state = RT_READY;
    tasks[3].waiting_on = 0;
    rt_priorities(tasks, true);
    assert(tasks[1].effective == 1 && tasks[2].effective == 2);
    assert(rt_best(tasks) == &tasks[3] && !rt_waiter(tasks, &first));
}
