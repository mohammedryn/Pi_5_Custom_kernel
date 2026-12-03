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
    ldr x0, =__mailbox + 0x100
    mrs x1, esr_el2
    mrs x2, elr_el2
    stp x1, x2, [x0, #8]
    dsb sy
    mov w1, #2
    str w1, [x0]
    dsb sy
.Lpark:
    wfe
    b .Lpark
