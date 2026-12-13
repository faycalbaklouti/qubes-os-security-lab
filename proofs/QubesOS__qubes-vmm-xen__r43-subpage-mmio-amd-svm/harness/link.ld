PHDRS {
    text PT_LOAD FLAGS(7);
    note PT_NOTE FLAGS(4);
}
ENTRY(_start32)
SECTIONS {
    . = 0x00100000;
    .note.Xen : { *(.note.Xen) } :text :note
    .text : { *(.text.boot) *(.text*) } :text
    .rodata : { *(.rodata*) } :text
    .data : {
        *(.data*)
        . = ALIGN(4096);
        *(.bss*)
        *(COMMON)
        . = ALIGN(4096);
        LONG(0xdeadc0de);
    } :text
    /DISCARD/ : { *(.eh_frame*) *(.note.GNU-stack*) *(.comment*) }
}
