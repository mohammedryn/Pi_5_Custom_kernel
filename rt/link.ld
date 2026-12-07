OUTPUT_ARCH(aarch64)
ENTRY(_start)
PHDRS {
    text PT_LOAD FLAGS(5);
    ram PT_LOAD FLAGS(6);
}
SECTIONS {
    . = 0x80000;
    .text : { KEEP(*(.text.boot)) *(.text .text.*) } :text
    .rodata : { *(.rodata .rodata.*) } :text
    .data : { *(.data .data.*) } :text
    ASSERT(SIZEOF(.data) == 0, "RT startup expects zero-initialized writable state")
    .mailbox 0x100000 (NOLOAD) : {
        __mailbox = .;
        . = __mailbox + 0x400;
        KEEP(*(.rt_report))
        . = __mailbox + 0x800;
        KEEP(*(.rt_fault))
        . = __mailbox + 0x1000;
    } :ram
    .bss (NOLOAD) : ALIGN(16) {
        __bss_start = .;
        *(.bss .bss.* COMMON)
        . = ALIGN(16);
        __bss_end = .;
    } :ram
    .stack (NOLOAD) : ALIGN(16) {
        . += 0x4000;
        __stack_top = .;
    } :ram
    /DISCARD/ : { *(.note.GNU-stack .comment .eh_frame*) }
}
