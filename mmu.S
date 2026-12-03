.ifdef ARGUS_MMU
.section .rodata.mmu, "a"
.equ PAGE_CODE, 0x783             // AF, inner shareable, read-only, AttrIdx 0
.equ PAGE_STACK, (1 << 54) | 0x703 // XN, AF, inner shareable, RW, AttrIdx 0
.equ PAGE_MAILBOX, PAGE_STACK | 4   // AttrIdx 1
.balign 4096
.global mmu_l2, mmu_l3
mmu_l2:
    .quad mmu_l3 + 3
    .fill 511, 8, 0
mmu_l3:
    .fill 128, 8, 0
    .set pa, 0x80000
    .rept 128
    .quad pa | PAGE_CODE
    .set pa, pa + 4096
    .endr
    .quad 0x100000 | PAGE_MAILBOX
    .set pa, 0x101000
    .rept 4
    .quad pa | PAGE_STACK
    .set pa, pa + 4096
    .endr
    .fill 251, 8, 0

.text
.global mmu_enable
mmu_enable:
    mov x10, #0x44ff               // Attr 1: Normal NC, Attr 0: Normal WB
    msr mair_el2, x10
    ldr x10, =0x80803522           // 4 KiB granule, 30-bit VA, 32-bit PA
    msr tcr_el2, x10
    adrp x10, mmu_l2
    msr ttbr0_el2, x10
    dsb sy
    tlbi alle2
    dsb sy
    isb

    mrs x10, sctlr_el2
    orr x10, x10, #1               // M: enable translation
    orr x10, x10, #4               // C: use mapping's data cache attributes
    msr sctlr_el2, x10
    isb
    mrs x10, sctlr_el2
    str x10, [x1, #0x300]          // Observed state through the new mapping
    dsb sy
    ret
.endif
