/*
===========================================================================
Copyright (C) 2011 Thilo Schulz <thilo@tjps.eu>

This file is part of Quake III Arena source code.

Quake III Arena source code is free software; you can redistribute it
and/or modify it under the terms of the GNU General Public License as
published by the Free Software Foundation; either version 2 of the License,
or (at your option) any later version.

Quake III Arena source code is distributed in the hope that it will be
useful, but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with Quake III Arena source code; if not, write to the Free Software
Foundation, Inc., 51 Franklin St, Fifth Floor, Boston, MA  02110-1301  USA
===========================================================================
*/

/*
 * ftola.c, snapvector.c and vm_x86_64.asm for the System V ABI, for use with
 * compilers which don't have inline assembly
 */

#define FUNCTION(name) \
	.globl name; \
	.hidden name; \
	.type name, @function; \
	.balign 16; \
	name:

#define END(name) .size name, . - name

	.section .rodata
	.balign 16
ssemask:
	.long 0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF, 0

	.text

/* long qftolsse(float f) */
FUNCTION(qftolsse)
	cvttss2si %xmm0, %rax
	ret
END(qftolsse)

/* int qvmftolsse(void), which is called by compiled QVMs and not by C */
FUNCTION(qvmftolsse)
	movss (%rdi, %rbx, 4), %xmm0
	cvttss2si %xmm0, %eax
	ret
END(qvmftolsse)

/* void qsnapvectorsse(vec3_t vec) */
FUNCTION(qsnapvectorsse)
	movaps ssemask(%rip), %xmm1
	movups (%rdi), %xmm0
	movaps %xmm0, %xmm2
	andps %xmm1, %xmm0
	andnps %xmm2, %xmm1
	cvtps2dq %xmm0, %xmm0
	cvtdq2ps %xmm0, %xmm0
	orps %xmm1, %xmm0
	movups %xmm0, (%rdi)
	ret
END(qsnapvectorsse)

/*
 * uint8_t qvmcall64(int *programStack, int *opStack,
 *	intptr_t *instructionPointers, byte *dataBase)
 *
 * Compiled QVMs have programStack in esi, opStack in rdi, opStackOfs in bl,
 * instructionPointers in r8 and dataBase in r9
 */
FUNCTION(qvmcall64)
	push %rbx
	push %rbp
	push %r12
	push %r13
	push %r14
	push %r15
	push %rdi			/* to write programStack back. This also aligns the stack */

	movq %rdx, %r8
	movq %rcx, %r9
	movl (%rdi), %eax
	movq %rsi, %rdi
	movl %eax, %esi
	xorl %ebx, %ebx

	call *(%r8)			/* the first instruction is the entry point */

	pop %rdi
	movl %esi, (%rdi)
	movzbl %bl, %eax

	pop %r15
	pop %r14
	pop %r13
	pop %r12
	pop %rbp
	pop %rbx
	ret
END(qvmcall64)

	.section .note.GNU-stack, "", @progbits
