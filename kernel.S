.text
.global kernel_entry
kernel_entry:
    adr x3, vectors
    msr vbar_el2, x3
    isb
    .ifdef ARGUS_MMU
    mrs x10, hcr_el2
    tbnz x10, #34, .Lpark         // This table uses the non-VHE EL2 regime
    bl mmu_enable
    .endif
    cbz x5, .Lpark                // Firmware did not report counter frequency
    .ifdef ARGUS_GIC
    bl gic_setup
    .endif
    lsr x5, x5, #2                // One publication per quarter second
    mov w3, #2                    // Milestone 2: kernel heartbeat
    mov x9, #0
.Lheartbeat:
    mov x7, x6                    // Last physical-counter sample
.Lwait:
    isb
    mrs x6, cntpct_el0
    sub x8, x6, x7
    cmp x8, x5
    b.lo .Lwait

    add w4, w4, #1                // Odd sequence: update in progress
    str w4, [x1]
    dsb sy
    .ifdef ARGUS_INCOMPLETE
    cbnz x9, .Lpark               // Stop after invalidating the second update
    .endif
    str w3, [x1, #12]
    add x9, x9, #1
    stp x9, x6, [x1, #16]         // Heartbeat and its timestamp
    bl mailbox_commit
    .ifdef ARGUS_UART
    cmp x9, #1
    b.ne .Lheartbeat
    mov w10, #72                 // H: first heartbeat committed
    bl uart_mark
    .endif
    .ifdef ARGUS_DCC
    mrs x10, mdccsr_el0
    tbnz x10, #29, .Lheartbeat    // Leave a pending word for the probe
    msr dbgdtrtx_el0, x9          // Send low 32 bits of the committed heartbeat
    .endif
    .ifdef ARGUS_STALL
    b .Lpark
    .endif
    .ifdef ARGUS_BRK
    .ifdef ARGUS_BAD_VECTOR
    adr x10, bad_vectors
    msr vbar_el2, x10
    isb
    .endif
    brk #0x432
    .endif
    .ifdef ARGUS_PAGE_FAULT
    ldr x10, =__stack_top           // First unmapped page above the boot stack
    ldr x10, [x10]
    .endif
    b .Lheartbeat

.Lpark:
    wfe
    b .Lpark
