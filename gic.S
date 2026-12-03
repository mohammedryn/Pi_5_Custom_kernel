.ifdef ARGUS_GIC
.text
.ifdef ARGUS_GIC_PI4
.equ GICD, 0xff841000
.equ GICC, 0xff842000
.else
.equ GICD, 0x107fff9000
.equ GICC, 0x107fffa000
.endif
.equ TIMER_INTID, 26

.global gic_setup
gic_setup:
    str wzr, [x1, #0x308]               // Clear the IRQ observation
    ldr x10, =GICD
    ldr x11, =GICC
    mov w12, #0x80
    strb w12, [x10, #(0x400 + TIMER_INTID)] // GICD_IPRIORITYR
    mov w12, #(1 << TIMER_INTID)
    str w12, [x10, #0x100]               // GICD_ISENABLER0, banked per core
    mov w12, #0xff
    str w12, [x11, #4]                   // GICC_PMR
    mov w12, #1
    str w12, [x10]                       // GICD_CTLR, non-secure view
    str w12, [x11]                       // GICC_CTLR, EOI also deactivates
    dsb sy
    ldr w12, [x10, #0x100]
    str w12, [x1, #0x314]
    ldr w12, [x11, #4]
    str w12, [x1, #0x318]
    dsb sy
    lsr x12, x5, #3                    // One-shot in about 125 ms
    msr cnthp_tval_el2, x12
    mov w12, #1
    msr cnthp_ctl_el2, x12
    mrs x12, hcr_el2
    .ifdef ARGUS_IRQ_UNROUTED
    bic x12, x12, #0x10               // Reproduce the missing route to EL2
    .else
    orr x12, x12, #0x10               // IMO routes physical IRQ to EL2
    .endif
    msr hcr_el2, x12
    isb
    msr daifclr, #2
    ret

.global gic_irq
gic_irq:
    stp x0, x1, [sp, #-32]!
    str x2, [sp, #16]
    ldr x0, =GICC
    ldr w1, [x0, #0xc]                 // GICC_IAR
    and w2, w1, #0x3ff
    cmp w2, #1020
    b.hs .Lirq_return                  // Spurious/other group: no EOI
    msr cnthp_ctl_el2, xzr             // Deassert timer before EOI
    isb
    str w1, [x0, #0x10]               // GICC_EOIR takes the raw IAR value
    ldr x0, =__mailbox
    str w1, [x0, #0x308]
    dsb sy
    mrs x0, spsr_el2
    orr x0, x0, #0x80                  // One interrupt per boot
    msr spsr_el2, x0
.Lirq_return:
    ldr x2, [sp, #16]
    ldp x0, x1, [sp], #32
    eret
.endif
