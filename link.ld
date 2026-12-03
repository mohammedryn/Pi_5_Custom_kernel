OUTPUT_ARCH(aarch64)
ENTRY(_start)

SECTIONS {
    . = 0x80000;
    .text : { KEEP(*(.text.boot)) *(.text .text.*) }
    /DISCARD/ : { *(.note.GNU-stack) }
}
