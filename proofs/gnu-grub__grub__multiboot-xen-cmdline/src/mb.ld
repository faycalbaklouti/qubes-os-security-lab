ENTRY(_start)
PHDRS {
  seg0 PT_LOAD FLAGS(5);
  seg1 PT_LOAD FLAGS(6);
}
SECTIONS {
  . = 0x04000000;
  .text : {
    *(.multiboot)
    *(.text*)
    *(.rodata*)
    . = ALIGN(0x1000);
  } :seg0
  . = 0x04001000;
  .data : {
    *(.data*)
    . = ALIGN(0x1000);
  } :seg1
  /DISCARD/ : { *(.note*) *(.comment*) *(.eh_frame*) }
}
