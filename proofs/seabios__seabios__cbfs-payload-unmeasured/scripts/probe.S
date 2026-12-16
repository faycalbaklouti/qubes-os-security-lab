/*
 * audit-verify measurement-coverage probe. SeaBIOS calls a CBFS payload's
 * entry point as a 32-bit flat near call. This one prints a marker on COM1
 * and returns, so SeaBIOS falls back to INT 18h and boots the next entry in
 * bootorder (the disk). It does nothing else.
 */
	.code32
	.text
	.globl _start
_start:
	pushl	%esi
	pushl	%edx
	pushl	%ebx
	pushl	%eax
	movl	$msg, %esi
1:	movb	(%esi), %bl
	testb	%bl, %bl
	jz	3f
2:	movw	$0x3fd, %dx
	inb	%dx, %al
	testb	$0x20, %al
	jz	2b
	movw	$0x3f8, %dx
	movb	%bl, %al
	outb	%al, %dx
	incl	%esi
	jmp	1b
3:	popl	%eax
	popl	%ebx
	popl	%edx
	popl	%esi
	ret

	.section .rodata
msg:	.asciz	"\r\n[U64-VER] CBFS payload img/u64ver ran, returning to SeaBIOS\r\n"
