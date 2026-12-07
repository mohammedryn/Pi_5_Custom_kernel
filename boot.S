.section .text.boot, "ax"
.global _start
_start:
    msr daifset, #0xf
    mrs x3, mpidr_el1
    tst x3, #0xffff               // Pi 5 uses Aff1; Pi 4B QEMU uses Aff0
    b.ne .Lpark

    mrs x2, CurrentEL
    lsr x2, x2, #2
    cmp x2, #2
    b.ne .Lpark
    mrs x3, sctlr_el2
    tbnz x3, #0, .Lpark            // M: MMU enabled
    tbnz x3, #2, .Lpark            // C: data cache enabled
    tbnz x3, #25, .Lpark           // EE: big-endian data

    msr spsel, #1
    ldr x3, =__stack_top
    mov sp, x3
    .ifdef ARGUS_UART
    mov w10, #69                 // E: entry checks passed, stack ready
    bl uart_mark
    .endif
    ldr x1, =__mailbox
    str wzr, [x1, #0x100]         // Invalidate any prior crash record
    .ifdef ARGUS_MMU
    str xzr, [x1, #0x300]
    .endif
    .ifdef ARGUS_SMP
    str wzr, [x1, #0x40]          // Clear retained slots before release
    str wzr, [x1, #0x80]
    str wzr, [x1, #0xc0]
    .endif
    bl mailbox_init
    .ifdef ARGUS_SMP
    bl smp_start
    .endif
    b kernel_entry                // x0: firmware arg, x1: mailbox, x2: EL
                                  // w4: sequence, x5: Hz, x6: boot ticks

.Lpark:
    wfe
    b .Lpark
