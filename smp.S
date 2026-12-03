.ifdef ARGUS_SMP
.text
.global smp_start, secondary_entry
smp_start:
    .ifdef ARGUS_SMP_PSCI
    adr x10, vectors
    msr vbar_el2, x10
    isb
    stp x19, x30, [sp, #-64]!
    stp x0, x1, [sp, #16]
    stp x2, x4, [sp, #32]
    stp x5, x6, [sp, #48]
    ldr x10, =__mailbox + 0x31c
    mov w11, #0x80000000             // PSCI result not observed
    stp w11, w11, [x10, #4]
    str w11, [x10, #12]
    dsb sy
    mov x19, #1
.Lcpu_on:
    movz w0, #3
    movk w0, #0xc400, lsl #16       // PSCI CPU_ON, 64-bit calling convention
    lsl x1, x19, #8                 // BCM2712 puts the CPU index in Aff1
    adr x2, secondary_entry
    mov x3, x19                     // Returned to the secondary in x0
    smc #0
    ldr x10, =__mailbox + 0x31c
    str w0, [x10, x19, lsl #2]
    dsb sy
    add x19, x19, #1
    cmp x19, #4
    b.lo .Lcpu_on
    ldp x5, x6, [sp, #48]
    ldp x2, x4, [sp, #32]
    ldp x0, x1, [sp, #16]
    ldp x19, x30, [sp], #64
    .else
    mov x10, #0xd8                // QEMU Pi 4B firmware spin table
    adr x11, secondary_entry
    stp x11, x11, [x10, #8]
    str x11, [x10, #24]
    dsb sy
    sev
    .endif
    ret

secondary_entry:
    msr daifset, #0xf
    mrs x3, mpidr_el1
    .ifdef ARGUS_SMP_PSCI
    ubfx x3, x3, #8, #8
    cmp x3, x0
    b.ne .Lpark                    // Context ID must match the awakened core
    .else
    and x3, x3, #0xff
    .endif
    sub x10, x3, #1
    cmp x10, #2
    b.hi .Lpark
    mrs x2, CurrentEL
    lsr x2, x2, #2
    cmp x2, #2
    b.ne .Lpark
    mrs x10, sctlr_el2
    tbnz x10, #0, .Lpark
    tbnz x10, #2, .Lpark
    tbnz x10, #25, .Lpark
    ldr x10, =__stack_top
    add x10, x10, x3, lsl #14
    msr spsel, #1
    mov sp, x10
    ldr x1, =__mailbox
    add x1, x1, x3, lsl #6
    bl mailbox_init
    b kernel_entry

.Lpark:
    wfe
    b .Lpark
.endif
