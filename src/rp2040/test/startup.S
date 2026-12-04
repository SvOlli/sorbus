/*
 * MIT License
 *
 * Copyright (c) 2018 Andres Amaya Garcia
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to
 * deal in the Software without restriction, including without limitation the
 * rights to use, copy, modify, merge, publish, distribute, sublicense, and/or
 * sell copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in
 * all copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
 * FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
 * IN THE SOFTWARE.
 */

#include <hardware/regs/sio.h>

    .section .vectors, "a", %progbits
.syntax unified
.cpu cortex-m0plus
    .thumb

.word   _stack_end  /* stack top address */
.word   _start      /* 1 Reset */
.word   die         /* 2 NMI */
.word   die         /* 3 HardFault */
.word   die         /* 4 MemManage */
.word   die         /* 5 BusFault */
.word   die         /* 6 UsageFault */
.word   die         /* 7 RESERVED */
.word   die         /* 8 RESERVED */
.word   die         /* 9 RESERVED*/
.word   die         /* 10 RESERVED */
.word   die         /* 11 SVCall */
.word   die         /* 12 Debug Monitor */
.word   die         /* 13 RESERVED */
.word   die         /* 14 PendSV */
.word   die         /* 15 SysTick */
.word   die         /* 16 External Interrupt(0) */
.word   die         /* 17 External Interrupt(1) */
.word   die         /* 18 External Interrupt(2) */
.word   die         /* 19 ...   */


    .text
    .thumb_func
die:
    bkpt 0x01

    .thumb_func
        .global putchar
putchar:
    /*
     * The simulator has repurposed the CPS thumb instruction to print to
     * STDOUT the character in r0
     */
    cpsid i
    bx lr

    .thumb_func
        .global fail
fail:
    svc 10

    .thumb_func
        .global success
success:
    bkpt 0

    .thumb_func
        .global _start
_start:
    /* Execute the benchmark */
    bkpt 0x10
    bl main
    bl success

.end

SIO_BASE:
SIO_CPUID: @ 0x00000000
   .word 0
SIO_GPIO_IN: @ 0x00000004
   .word 0
SIO_GPIO_HI_IN: @ 0x00000008
   .word 0
@ 0x0000000c
   .word 0

SIO_GPIO_OUT: @ 0x00000010
   .word 0
SIO_GPIO_OUT_SET: @ 0x00000014
   .word 0
SIO_GPIO_OUT_CLR: @ 0x00000018
   .word 0
SIO_GPIO_OUT_XOR: @ 0x0000001c
   .word 0

SIO_GPIO_OE: @ 0x00000020
   .word 0
SIO_GPIO_OE_SET: @ 0x00000024
   .word 0
SIO_GPIO_OE_CLR: @ 0x00000028
   .word 0
SIO_GPIO_OE_XOR: @ 0x0000002c
   .word 0

SIO_GPIO_HI_OUT: @ 0x00000030
   .word 0
SIO_GPIO_HI_OUT_SET: @ 0x00000034
   .word 0
SIO_GPIO_HI_OUT_CLR: @ 0x00000038
   .word 0
SIO_GPIO_HI_OUT_XOR: @ 0x0000003c
   .word 0

SIO_GPIO_HI_OE: @ 0x00000040
   .word 0
SIO_GPIO_HI_OE_SET: @ 0x00000044
   .word 0
SIO_GPIO_HI_OE_CLR: @ 0x00000048
   .word 0
SIO_GPIO_HI_OE_XOR: @ 0x0000004c
   .word 0

SIO_FIFO_ST: @ 0x00000050
   .word 0
SIO_FIFO_WR: @ 0x00000054
   .word 0
SIO_FIFO_RD: @ 0x00000058
   .word 0
@ 0x0000005c
   .word 0

SIO_DIV_UDIVIDEND: @ 0x00000060
   .word 0
SIO_DIV_UDIVISOR: @ 0x00000064
   .word 0
SIO_DIV_SDIVIDEND: @ 0x00000068
   .word 0
SIO_DIV_SDIVISOR: @ 0x0000006c
   .word 0

SIO_DIV_QUOTIENT: @ 0x00000070
   .word 0
SIO_DIV_REMAINDER: @ 0x00000074
   .word 0
SIO_DIV_CSR: @ 0x00000078
   .word 0
@ 0x0000007c
   .word 0
