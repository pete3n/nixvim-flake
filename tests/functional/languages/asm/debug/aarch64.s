	.globl _start
	.text
_start:
	mov x0, #42
	nop
	mov x0, #0
	mov x8, #93
	svc #0
