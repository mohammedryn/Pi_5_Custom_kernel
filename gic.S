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
    ret
.endif
