	.globl _start
	.text
_start:
	mov $42, %rax
	nop
	mov $60, %eax
	xor %edi, %edi
	syscall
