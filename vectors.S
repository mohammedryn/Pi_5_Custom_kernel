.section .text.vectors, "ax"
.balign 2048
.global vectors
vectors:
    .irp slot,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15
    .if \slot == 4
        b .Lsync_el2h
    .elseif \slot == 5
        .ifdef ARGUS_GIC
        b gic_irq
        .else
        b .Lpark
        .endif
    .else
        b .Lpark
    .endif
    .balign 128
    .endr
.Lsync_el2h:
    stp x0, x1, [sp, #-16]!       // Preserve the two scratch registers first
    .ifdef ARGUS_SMP
    mrs x0, mpidr_el1
    tst x0, #0xffff
    b.ne .Lpark                  // Core 0 owns the single crash record
    .endif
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
    mov x4, #0                    // FAR validity flag
    mov x5, #0
    ubfx x3, x1, #26, #6          // ESR exception class
    cmp x3, #0x21                // EL2 instruction abort
    b.eq .Lcheck_fsc
    cmp x3, #0x25                // EL2 data abort
    b.ne .Lsave_far
.Lcheck_fsc:
    tbnz x1, #10, .Lsave_far     // FnV: fault address not valid
    and x3, x1, #0x3f
    cmp x3, #0x0f                // Address size, translation, access, permission
    b.hi .Lsave_far
    mrs x5, far_el2
    mov x4, #1
.Lsave_far:
    stp x4, x5, [x0, #0x28]
    movz w3, #0x4752
    movk w3, #0x5845, lsl #16     // "RGEX"
    mov w4, #1
    stp w3, w4, [x0, #0x38]      // Magic, crash ABI version
    mrs x1, spsr_el2
    ldur x2, [x0, #-0xe0]         // Boot-stage tick at mailbox +0x20
    stp x1, x2, [x0, #0x18]
    dsb sy
    mov w1, #2
    str w1, [x0]
    dsb sy
    .ifdef ARGUS_DCC
    mov w2, w3                    // Frame starts with RGEX
    add x3, x0, #0x140           // One past the committed crash record
.Ldcc_wait:
    mrs x1, mdccsr_el0
    tbnz x1, #29, .Ldcc_wait      // Preserve the pending word until read
    msr dbgdtrtx_el0, x2
    cmp x0, x3
    b.eq .Lpark
    ldr w2, [x0], #4
    b .Ldcc_wait
    .endif
.Lpark:
    wfe
    b .Lpark

.ifdef ARGUS_BAD_VECTOR
.balign 2048
.global bad_vectors
bad_vectors:
    .rept 16
    b .Lpark
    .balign 128
    .endr
.endif
