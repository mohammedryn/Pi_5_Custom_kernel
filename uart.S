.ifdef ARGUS_UART
.global uart_mark
uart_mark:
    .ifdef ARGUS_UART_PI4
    ldr x11, =0xfe201000
    .else
    ldr x11, =0x107d001000
    .endif
    mov w13, #4096
1:  ldr w12, [x11, #0x18]        // UARTFR.TXFF
    tbz w12, #5, 2f
    subs w13, w13, #1
    b.ne 1b
    ret
2:  str w10, [x11]               // UARTDR, inherit firmware configuration
    dsb sy
    ret
.endif
