#include "context.h"

.text
.global kernel_entry
kernel_entry:
    adr x0, rt_vectors
    msr vbar_el2, x0
    isb
    ldr x0, =__bss_start
    ldr x1, =__bss_end
1:  cmp x0, x1
    b.hs 2f
    stp xzr, xzr, [x0], #16
    b 1b
2:  b rt_main

.balign 2048
rt_vectors:
    .irp slot,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
    .if \slot == 4
        b rt_sync
    .elseif \slot == 5
        b rt_irq
    .else
        b rt_panic
    .endif
    .balign 128
    .endr

.macro save_context
    sub sp, sp, #RT_FRAME_BYTES
    stp x0, x1, [sp, #0]
    stp x2, x3, [sp, #16]
    stp x4, x5, [sp, #32]
    stp x6, x7, [sp, #48]
    stp x8, x9, [sp, #64]
    stp x10, x11, [sp, #80]
    stp x12, x13, [sp, #96]
    stp x14, x15, [sp, #112]
    stp x16, x17, [sp, #128]
    stp x18, x19, [sp, #144]
    stp x20, x21, [sp, #160]
    stp x22, x23, [sp, #176]
    stp x24, x25, [sp, #192]
    stp x26, x27, [sp, #208]
    stp x28, x29, [sp, #224]
    mrs x0, elr_el2
    mrs x1, spsr_el2
    stp x30, x0, [sp, #RT_FRAME_LR]
    str x1, [sp, #RT_FRAME_PSTATE]
    mov x0, sp
.endm

rt_irq:
    save_context
    bl rt_timer_irq
    b rt_restore

rt_sync:
    save_context
    mrs x1, esr_el2
    ldr x2, =0xf2000701
    cmp x1, x2
    b.ne rt_panic
    ldr x1, [sp, #RT_FRAME_PC]
    add x1, x1, #4
    str x1, [sp, #RT_FRAME_PC]
    bl rt_schedule

.global rt_restore
rt_restore:
    mov sp, x0
    ldp x30, x0, [sp, #RT_FRAME_LR]
    ldr x1, [sp, #RT_FRAME_PSTATE]
    msr elr_el2, x0
    msr spsr_el2, x1
    ldp x0, x1, [sp, #0]
    ldp x2, x3, [sp, #16]
    ldp x4, x5, [sp, #32]
    ldp x6, x7, [sp, #48]
    ldp x8, x9, [sp, #64]
    ldp x10, x11, [sp, #80]
    ldp x12, x13, [sp, #96]
    ldp x14, x15, [sp, #112]
    ldp x16, x17, [sp, #128]
    ldp x18, x19, [sp, #144]
    ldp x20, x21, [sp, #160]
    ldp x22, x23, [sp, #176]
    ldp x24, x25, [sp, #192]
    ldp x26, x27, [sp, #208]
    ldp x28, x29, [sp, #224]
    add sp, sp, #RT_FRAME_BYTES
    eret

.global rt_reschedule
rt_reschedule:
    brk #0x701
    ret
