.code32
.section .multiboot, "a"
/* Multiboot 1 header */
.align 4
.long 0x1badb002
.long 0x00000000
.long -(0x1badb002 + 0x00000000)

/* Multiboot 2 header */
.align 8
mb2_start:
.long 0xe85250d6
.long 0
.long mb2_end - mb2_start
.long -(0xe85250d6 + 0 + (mb2_end - mb2_start))

/* Relocatable header tag (type=10, flags=0, size=24) */
.align 8
.short 10
.short 0
.long 24
.long 0x04000000 /* min_addr */
.long 0x04002000 /* max_addr */
.long 0x00001000 /* align */
.long 1          /* preference = LOW */

/* End tag (type=0, flags=0, size=8) */
.align 8
.short 0
.short 0
.long 8
mb2_end:

.section .text
.globl _start
_start:
  cli
  movl %eax, %edi        /* save Multiboot magic */

  /* Init COM1 0x3f8 115200 8N1 */
  movw $0x3f9, %dx; movb $0x00, %al; outb %al, %dx
  movw $0x3fb, %dx; movb $0x80, %al; outb %al, %dx
  movw $0x3f8, %dx; movb $0x01, %al; outb %al, %dx
  movw $0x3f9, %dx; movb $0x00, %al; outb %al, %dx
  movw $0x3fb, %dx; movb $0x03, %al; outb %al, %dx
  movw $0x3fa, %dx; movb $0xc7, %al; outb %al, %dx
  movw $0x3fc, %dx; movb $0x0b, %al; outb %al, %dx

  /* Position-independent pointer to msg */
  call 1f
1:
  popl %esi
  addl $(msg - 1b), %esi
2:
  lodsb
  testb %al, %al
  jz 3f
  call putc
  jmp 2b

3:
  /* Print %edi (magic) as 8 hex digits */
  movl $8, %ecx
4:
  roll $4, %edi
  movl %edi, %eax
  andb $0x0f, %al
  cmpb $10, %al
  jl 5f
  addb $( 'a' - 10 ), %al
  jmp 6f
5:
  addb $'0', %al
6:
  call putc
  loop 4b

  movb $'\r', %al; call putc
  movb $'\n', %al; call putc

7:
  hlt
  jmp 7b

putc:
  pushl %eax
  movw $0x3fd, %dx
8:
  inb %dx, %al
  testb $0x20, %al
  jz 8b
  popl %eax
  movw $0x3f8, %dx
  outb %al, %dx
  ret

msg:
  .asciz "MB_TEST_KERNEL_OK magic=0x"

.section .data
.ascii "SEG1_NORMAL_PAYLOAD_1234567890!!"
