#include <xen/elfnote.h>

    .section .note.Xen, "a", @note
    .align 4
    .long 4
    .long 4
    .long XEN_ELFNOTE_PHYS32_ENTRY
    .asciz "Xen"
    .long _start32

    .section .note.GNU-stack, "", @progbits

    .section .text.boot, "ax"
    .code32
    .globl _start32
_start32:
    cli
    movl %ebx, %edi          /* hvm_start_info phys */

    /* Build 4-level identity page tables covering 0..4 GiB with 2 MiB pages */
    movl $pml4, %eax
    movl $(pdpt + 0x7), (%eax)

    movl $pdpt, %eax
    movl $(pd0 + 0x7),  0(%eax)
    movl $(pd1 + 0x7),  8(%eax)
    movl $(pd2 + 0x7), 16(%eax)
    movl $(pd3 + 0x7), 24(%eax)

    movl $pd0, %edx
    movl $0x00000083, %eax   /* PCD(0x10)? Use 0x93 = PS|PCD|RW|P for UC MMIO safety */
    orl  $0x00000010, %eax
    movl $2048, %ecx
1:
    movl %eax, 0(%edx)
    movl $0,   4(%edx)
    addl $0x00200000, %eax
    addl $8, %edx
    loop 1b

    /* Enable PAE */
    movl %cr4, %eax
    orl  $0x20, %eax
    movl %eax, %cr4

    /* Load CR3 */
    movl $pml4, %eax
    movl %eax, %cr3

    /* Enable EFER.LME */
    movl $0xc0000080, %ecx
    rdmsr
    orl  $0x100, %eax
    wrmsr

    /* Load GDT64 via register indirect (avoids gas 64-bit RIP-relative encoding) */
    movl $gdt64_desc, %eax
    lgdt (%eax)
    movl %cr0, %eax
    andl $~0x00000004, %eax  /* clear EM */
    orl  $0x80000001, %eax   /* set PG | PE */
    movl %eax, %cr0

    ljmp $0x08, $_start64

    .code64
_start64:
    movw $0x10, %ax
    movw %ax, %ds
    movw %ax, %es
    movw %ax, %ss
    xorw %ax, %ax
    movw %ax, %fs
    movw %ax, %gs
    leaq stack_top(%rip), %rsp
    call dom0_main
2:  hlt
    jmp 2b

    .align 16
gdt64:
    .quad 0x0000000000000000
    .quad 0x00af9a000000ffff /* 0x08: 64-bit code */
    .quad 0x00cf92000000ffff /* 0x10: data */
gdt64_desc:
    .word gdt64_desc - gdt64 - 1
    .quad gdt64

    .bss
    .align 4096
pml4: .skip 4096
pdpt: .skip 4096
pd0:  .skip 4096
pd1:  .skip 4096
pd2:  .skip 4096
pd3:  .skip 4096
    .globl hypercall_page
hypercall_page: .skip 4096
stack_bot: .skip 32768
stack_top:
