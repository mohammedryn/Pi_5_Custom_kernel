.section .text.vectors, "ax"
.balign 2048
.global vectors
vectors:
    .irp slot,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
    .if \slot == 4
        b .Lsync_el2h
    .else
        b .Lpark
    .endif
    .balign 128
    .endr
.Lsync_el2h:
    stp x0, x1, [sp, #-16]!       // Preserve the two scratch registers first
    ldr x0, =__mailbox + 0x100
    ldr w1, [x0]
    cbnz w1, .Lpark               // First terminal capture owns this record
    mov w1, #1
    str w1, [x0]
    dsb sy

    stp x2, x3, [x0, #0x50]
    stp x4, x5, [x0, #0x60]
    stp x6, x7, [x0, #0x70]
    stp x8, x9, [x0, #0x80]
    stp x10, x11, [x0, #0x90]
    stp x12, x13, [x0, #0xa0]
    stp x14, x15, [x0, #0xb0]
    stp x16, x17, [x0, #0xc0]
    stp x18, x19, [x0, #0xd0]
    stp x20, x21, [x0, #0xe0]
    stp x22, x23, [x0, #0xf0]
    stp x24, x25, [x0, #0x100]
    stp x26, x27, [x0, #0x110]
    stp x28, x29, [x0, #0x120]
    ldp x2, x3, [sp], #16
    stp x2, x3, [x0, #0x40]
    mov x1, sp
    stp x30, x1, [x0, #0x130]     // LR and SP before exception entry

    mov w1, #0x200
    str w1, [x0, #4]             // Current EL synchronous, SP_EL2
    mrs x1, esr_el2
    mrs x2, elr_el2
    stp x1, x2, [x0, #8]
    mrs x1, spsr_el2
    ldur x2, [x0, #-0xe0]         // Boot-stage tick at mailbox +0x20
    stp x1, x2, [x0, #0x18]
    dsb sy
    mov w1, #2
    str w1, [x0]
    dsb sy
.Lpark:
    wfe
    b .Lpark
