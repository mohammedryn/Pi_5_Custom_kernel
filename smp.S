.ifdef ARGUS_SMP
.text
.global smp_start, secondary_entry
smp_start:
    mov x10, #0xd8                // QEMU Pi 4B firmware spin table
    adr x11, secondary_entry
    stp x11, x11, [x10, #8]
    str x11, [x10, #24]
    dsb sy
    sev
    ret

secondary_entry:
    msr daifset, #0xf
    mrs x3, mpidr_el1
    and x3, x3, #0xff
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
