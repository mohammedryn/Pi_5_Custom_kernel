OUTPUT_ARCH(aarch64)
ENTRY(_start)

SECTIONS {
    . = 0x80000;
    .text : { KEEP(*(.text.boot)) *(.text .text.*) }
    .rodata : { *(.rodata .rodata.*) }

    .mailbox 0x100000 (NOLOAD) : {
        __mailbox = .;
        . += 0x1000;
    }
    .stack (NOLOAD) : ALIGN(16) {
        . += 0x4000;
        __stack_top = .;
        . += 0xc000; /* Three 16 KiB secondary stacks. */
    }
    /DISCARD/ : { *(.note.GNU-stack) }
}
