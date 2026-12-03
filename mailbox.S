.text
.global mailbox_init, mailbox_commit
mailbox_init:
    mov w4, #1
    str w4, [x1]                   // Invalidate retained RAM before writing
    dsb sy
    movz w3, #0x4752
    movk w3, #0x5355, lsl #16       // "RGUS" in little-endian RAM
    stp w3, w4, [x1, #4]           // Magic, ABI version 1
    str w4, [x1, #12]              // Milestone 1: boot stage
    str xzr, [x1, #16]             // Heartbeat
    str wzr, [x1, #0x100]         // Invalidate any prior crash record
    .ifdef ARGUS_MMU
    str xzr, [x1, #0x300]
    .endif
    mrs x5, cntfrq_el0
    isb
    mrs x6, cntpct_el0
    stp x6, x6, [x1, #24]          // Sample ticks, boot ticks
    stp w5, w2, [x1, #40]          // Counter frequency, incoming EL
    stp x0, xzr, [x1, #48]         // Firmware x0, reserved
mailbox_commit:
    dsb sy
    add w4, w4, #1
    cbnz w4, 1f
    mov w4, #2                    // Zero is reserved for unpublished data
1:  str w4, [x1]
    dsb sy
    ret
