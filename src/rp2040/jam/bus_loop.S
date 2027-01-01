
@ =========================================================================
@ Copyright (c) 2026 Sven Oliver "SvOlli" Moll
@
@ SPDX-License-Identifier: GPL-3.0-or-later
@
@ This program implements a JAM (Just Another Machine) custom platform
@ for the Sorbus Computer
@ =========================================================================
@ This file implements the tight loop of the bus core handling the bus of
@ the 65C02 CPU
@ =========================================================================

#if TEST_CODE
#include <hardware/platform_defs.h>
.global SIO_BASE
#else
#include <hardware/regs/addressmap.h>
// #include <hardware/regs/timer.h>
// #include <hardware/regs/io_bank0.h>
// #include <hardware/regs/pads_bank0.h>
// #include <hardware/regs/m0plus.h>

#if (0xD0 << 24) != SIO_BASE
#error SIO_BASE is not set as expected
#endif
#endif
#include <hardware/regs/sio.h>


#ifndef TEST_CODE
#define TEST_CODE 0
#endif


#ifndef BUS_CONFIG_mask_clock
#define BUS_CONFIG_mask_clock 0x02000000
#define BUS_CONFIG_mask_rdy   0x04000000
#endif

@ define first byte in internal I/O page that should not trigger the FIFO
#define FIFO_TRIGGER_BOUNDRY_READ   0x09
#define FIFO_TRIGGER_BOUNDRY_WRITE  0x2C
#define NUMBER_OF_BANKS             0x05

@ input/output is better understandable than clr/set
#define SIO_GPIO_OE_IN_OFFSET       SIO_GPIO_OE_CLR_OFFSET
#define SIO_GPIO_OE_OUT_OFFSET      SIO_GPIO_OE_SET_OFFSET

@ =========================================================================
@ notes that will help with implementation
@ =========================================================================
@ - at 133MHz, each RP2040 clock cycle takes 7.518796992 ns
@ - ideally 32 cycles in each clock high and low state will result in a
@   2MHz clock for the 65c02
@ =========================================================================

@ sanity checks for assumptions made in this code

#if (0x02 << 24) != BUS_CONFIG_mask_clock
#error BUS_CONFIG_mask_clock is not set as expected
#endif

#if BUS_CONFIG_mask_rdy != (BUS_CONFIG_mask_clock << 1)
#error BUS_CONFIG_mask_rdy/BUS_CONFIG_mask_clock are not as expected
#endif


@ =========================================================================
@ assembler set up
@ =========================================================================
.syntax unified
.cpu cortex-m0plus
.thumb

.section .time_critical.bus_run_asm, "ax", %progbits
@.section .text.bus_run_asm, "ax"
.align 2

.global bus_run_asm
.type bus_run_asm, %function

@ =========================================================================
@ macro Definitions
@ =========================================================================
.macro delay count
   .if \count < 5
      .rept \count
         nop
      .endr
   .else
      bl    .L_delay_\count
   .endif
.endm

.macro strx reg, variable
   str \reg, [sp, #(\variable - .L_sp_base)]
.endm

@ =========================================================================
@ C variables defined here
@ =========================================================================
.global cycle_counter
.global romptr

@ =========================================================================
@ external C variables
@ =========================================================================
.extern bankptrs
.extern buslog_states
.extern cycle_counter
.extern multicore_lockout_victim_init
.extern ram

@ =========================================================================
@ register usage
@ =========================================================================

@  r0: 65c02 cpu bus as read by GPIOs
@  r1: 65c02 addressbus
@  r2: constant #0x00FF0000: 65C02 data bus mask
@  r3: constant #0x02000000: 65C02 CLK mask
@  r4: constant #0xD0000000: RP2040 SIO bank start
@  r5: memptr
@  r6: scratch
@  r7: scratch
@  r8: marker for FIFO
@  r9: constant #0x0000DF09: 65C02 internal I/O read end
@ r10: constant #0x0000D000: 65C02 I/O start
@ r11: constant #0x0000DF00: 65C02 internal I/O start
@ r12: constant #0x0000E000: 65C02 ROM start
@ r13/sp: variables base (required for writing)
@ r14/lr:
@ r15/pc:

@ r8: =r10/$D000: no FIFO
@     =r11/$DF00: FIFO
@     =r9 /$DF09: FIFO + TRAP (write to $DF01)

@ =========================================================================
@ assembly code section
@ =========================================================================

.thumb_func
bus_run_asm:
@ -------------------------------------------------------------------------
@ entry: setup the loop
@ -------------------------------------------------------------------------

#if TEST_CODE
   push  {r0, r1, r2, r3, r4, r5, r6, r7, lr}
   mov   r0, r8
   mov   r1, r9
   mov   r2, r10
   mov   r3, r11
   mov   r4, r12
   push  {r0, r1, r2, r3, r4}
   bkpt  0x10  @enable tracing output

   @ use sp as the base for the variables
   mov   r4, sp
   ldr   r1, .L_sp_base
   mov   sp, r1
   strx  r4, saved_stack
#else
   @ use sp as the base for the variables
   ldr   r1, .L_sp_base
   mov   sp, r1
#endif

   @ set constant: GPIO data bus mask (0x00FF0000)
   movs  r2, #0xFF
   lsls  r2, r2, #16
   @ from here on r3 is always 65C02 CLK
   movs  r3, #0x02
   lsls  r3, r3, #24
   @ from here on r4 is always SIO_BASE
   movs  r4, #0xD0
   lsls  r4, r4, #24

   @ copy the start of ram to cache to save an indirection
   ldr   r6, =ram
   ldr   r5, [r6]
   strx  r5, ramstart

   ldr   r6, =buslog_states
   strx  r6, buslog

   @ set constant: start of external I/O
   @movs  r7, #0xD0
   @lsls  r7, r7, #8
   lsrs  r7, r4, #16
   mov   r10, r7
   @ set constant: start of internal I/O
   movs  r7, #0xDF
   lsls  r7, r7, #8
   mov   r11, r7
   @ set constant: end of internal read I/O
   adds  r7, #FIFO_TRIGGER_BOUNDRY_READ
   mov   r9, r7
   @ set constant: start of ROM
   movs  r7, #0xE0
   lsls  r7, r7, #8
   mov   r12, r7

#if TEST_CODE
   @ in test environment SIO is just RAM
   ldr   r4, =SIO_BASE
#endif

   b     .L_main_loop

.L_delay_22:
   nop                                       @ 1cy
.L_delay_21:
   nop                                       @ 1cy
.L_delay_20:
   nop                                       @ 1cy
.L_delay_19:
   nop                                       @ 1cy
.L_delay_18:
   nop                                       @ 1cy
.L_delay_17:
   nop                                       @ 1cy
.L_delay_16:
   nop                                       @ 1cy
.L_delay_15:
   nop                                       @ 1cy
.L_delay_14:
   nop                                       @ 1cy
.L_delay_13:
   nop                                       @ 1cy
.L_delay_12:
   nop                                       @ 1cy
.L_delay_11:
   nop                                       @ 1cy
.L_delay_10:
   nop                                       @ 1cy
.L_delay_9:
   nop                                       @ 1cy
.L_delay_8:
   nop                                       @ 1cy
.L_delay_7:
   nop                                       @ 1cy
.L_delay_6:
   nop                                       @ 1cy
.L_delay_5:
   bx    lr                                  @ 2cy


.L_main_loop:
@ --> 30cy
   @ r2 = 65C02 data bus mask
   @ data bus direction: read
   str   r2, [r4, #SIO_GPIO_OE_IN_OFFSET]    @ 1cy

@ -------------------------------------------------------------------------
@ end of clock low phase
@ -------------------------------------------------------------------------

   @ r3 = 65C02 CLK, r4 = SIO_BASE
   str   r3, [r4, #SIO_GPIO_OUT_SET_OFFSET]  @ 1cy

@ =========================================================================
@ clock high phase starts here
@ =========================================================================

   @ r5 = start of RAM
   ldr   r5, ramstart                        @ 2cy

   @ CLK: pin 26 -> R/W: pin 25
   lsrs  r7, r3, #1                          @ 1cy

   @ marker for no fifo
   mov   r8, r10                             @ 1cy

   @ r0 = GPIO (without data bus), r1 = data bus
   @ should be accessed at 6cy
   ldr   r0, [r4, #SIO_GPIO_IN_OFFSET]       @ 1cy
   uxth  r1, r0                              @ 1cy
                                             @ --> 6cy

   @ mask 65C02 R/W
   tst   r7, r0                              @ 1cy
   beq   .L_65c02_writing                    @ 1cy --> 9cy
                                             @ --> 8cy

@ =========================================================================
@ handling memory read cases critical path
@ =========================================================================
@ --> 8cy
.L_65c02_reading:
   cmp   r1, r11  @ #0xDF00                  @ 1cy
   bcc   .L_read_l_df00                      @ 1cy --> 11cy
   cmp   r1, r12  @ #0xE000                  @ 1cy
   bcc   .L_read_l_e000                      @ 1cy --> 13cy
@ -------------------------------------------------------------------------
@ switch memory pointer to ROM bank pointer
@ -------------------------------------------------------------------------
   ldr   r5, romptr                          @ 2cy
   b     .L_dataoutput                       @ 2cy --> 16cy

   @ --> 13cy
.L_read_l_e000:
   cmp   r1, r9   @ #0xDF09                  @ 1cy
   bcs   .L_dataoutput                       @ 1cy --> 16cy
                                             @ --> 15cy

@ -------------------------------------------------------------------------
@ at the entry of high phase, r6 marks, if multicore fifo is used:
@ r6=0 use fifo, r6!=0 no fifo, unless explicitly cleared r6 is never 0
@ -------------------------------------------------------------------------
@ --> 15cy
   mov   r8, r11                             @ 1cy
                                             @ --> 16cy

@ -------------------------------------------------------------------------
@ get from RAM/ROM to data bus
@ -------------------------------------------------------------------------
@ assumption: r0 = GPIOs
@ assumption: r1 = address bus
@ assumption: r2 = 65C02 data bus mask
@ assumption: r4 = SIO_BASE
@ assumption: r5 = memory pointer
@ using r7
@ --> 16cy
.L_dataoutput:

   @ data bus direction: write -> SET
   str   r2, [r4, #SIO_GPIO_OE_OUT_OFFSET]   @ 1cy

   @ remove data bus data from GPIO shadow
   bics  r0, r0, r2   @ r0 = r0 & ~r2        @ 1cy

   @ get data from memory
   ldrb  r7, [r5, r1]                        @ 2cy

   @ clear out the data bus
   str   r2, [r4, #SIO_GPIO_OUT_CLR_OFFSET]  @ 1cy

   @ combine with GPIO shadow
   lsls  r7, r7, #16                         @ 1cy
   orrs  r0, r0, r7                          @ 1cy
   str   r0, [r4, #SIO_GPIO_OUT_SET_OFFSET]  @ 1cy
                                             @ --> 24cy

.L_dataoutput_done:
   delay 6                                   @ 6cy
   b     .L_clock_high_done                  @ 2cy --> 32cy

@ =========================================================================
@ less critical parts: read
@ =========================================================================

@ -------------------------------------------------------------------------
@ check if read is within external I/O ranges
@ -------------------------------------------------------------------------
@ --> 11cy
.L_read_l_df00:
   cmp   r1, r10  @ #0xD000                  @ 1cy
   bcs   .L_read_g_d000                      @ 1cy --> 14cy
   cmp   r1, #0x0004                         @ 1cy
   bcs   .L_dataoutput                       @ 1cy --> 16cy
                                             @ --> 15cy

@ --> 15cy
.L_read_l_0004:
   delay 7                                   @ 7cy
   b     .L_dataoutput_done                  @ 2cy --> 24cy

@ --> 14cy
.L_read_g_d000:
   delay 8                                   @ 8cy
   b     .L_dataoutput_done                  @ 2cy --> 24cy

@ =========================================================================
@ less critical parts: write
@ =========================================================================

@ -------------------------------------------------------------------------
@ testing addresses
@ -------------------------------------------------------------------------
@ --> 14cy
.L_no_bank:
   @ coming in from cmp #0xDF00
   bcc   .L_write_l_df00                     @ 1cy --> 16cy
                                             @ --> 15cy

   @ are we in the area for a fifo trigger?
   mov   r6, r11                             @ 1cy
   adds  r6, #FIFO_TRIGGER_BOUNDRY_WRITE     @ 1cy
   cmp   r1, r6   @ #0xDF2C                  @ 1cy
   bcs   .L_no_fifo_marker                   @ 1cy
   @ yes we are
   mov   r8, r11                             @ 1cy
.L_no_fifo_marker:
                                             @ --> 20cy

   @ are we also triggering the trap?
   mov   r6, r11                             @ 1cy
   adds  r6, #1                              @ 1cy
   cmp   r1, r6   @ #0xDF01                  @ 1cy
   bne   .L_no_trap_marker                   @ 1cy
   @ yes we are
   mov   r8, r9                              @ 1cy
.L_no_trap_marker:
                                             @ --> 25cy

@ -------------------------------------------------------------------------
@ re-read the GPIOs at 25cy
@ -------------------------------------------------------------------------
@ --> 25cy
.L_read_gpio_at25:
   @ read GPIOs @ 25cy
   ldr   r0, [r4, #SIO_GPIO_IN_OFFSET]       @ 1cy
   lsrs  r7, r0, #16                         @ 1cy
   uxtb  r7, r7                              @ 1cy

   b     .L_write_to_ram                     @ 2cy --> 30cy

@ -------------------------------------------------------------------------
@ write is in $D000-$DEFF: do nothing
@ -------------------------------------------------------------------------
@ --> 16cy
.L_write_l_df00:
   delay 14                                  @ 14cy
   b     .L_clock_high_done                  @ 2cy --> 32cy

@ -------------------------------------------------------------------------
@ write is in $0000-$CFFF: write to ram after respecting timing
@ -------------------------------------------------------------------------
@ --> 12cy
.L_write_l_d000:
   delay 11                                  @ 11cy
   b     .L_read_gpio_at25                   @ 2cy --> 25cy

@ =========================================================================
@ handling memory write cases critical path
@ =========================================================================
@ --> 9cy
.L_65c02_writing:
   cmp   r1, r10  @ #0xD000                  @ 1cy
   bcc   .L_write_l_d000                     @ 1cy --> 12cy
   cmp   r1, r11  @ #0xDF00                  @ 1cy
   bne   .L_no_bank                          @ 1cy --> 14cy
                                             @ --> 13cy

@ -------------------------------------------------------------------------
@ set bank
@ -------------------------------------------------------------------------
@ assumption: r0 = GPIO data
@ on leave: r7 = databus
@ --> 13cy
   delay 7                                   @ 7cy
   @ no need trigger the fifo, as the bankswitch is fully handled here

   @ read GPIOs @ 20cy
   ldr   r0, [r4, #SIO_GPIO_IN_OFFSET]       @ 1cy
   lsrs  r7, r0, #16                         @ 1cy
   uxtb  r7, r7                              @ 1cy

   @ check for bank overflow
   cmp   r7, #NUMBER_OF_BANKS                @ 1cy
   @ skip instruction if okay
   bcc   .L_bank_valid                       @ 1cy
   @ overflow -> reset to first rom bank
   movs  r7, #1                              @ 1cy
.L_bank_valid:
   @ 0x2000 * bank number
   lsls  r6, r7, #13                         @ 1cy
   @ add to start aka ramptr
   adds  r6, r5, r6                          @ 1cy
   @ write to variable
   strx  r6, romptr                          @ 2cy
                                             @ --> 30cy

@ -------------------------------------------------------------------------
@ write data to RAM
@ -------------------------------------------------------------------------
@ assumption: r1 = address bus
@ assumption: r5 = memory pointer RAM
@ assumption: r7 = data
@ --> 30cy
.L_write_to_ram:
   strb  r7, [r5, r1]                        @ 2cy
                                             @ --> 32cy

@ -------------------------------------------------------------------------
@ end of clock high phase
@ -------------------------------------------------------------------------
@ --> 32cy
.L_clock_high_done:

   @ r3 = 65C02 CLK, r4 = SIO_BASE
   str   r3, [r4, #SIO_GPIO_OUT_CLR_OFFSET]  @ 1cy

@ =========================================================================
@ clock low phase starts here
@ =========================================================================
@ assumption: r0 = GPIO data for logging
@ assumption: r3 = 65C02 CLK mask
@ assumption: r8 = r11 --> trigger fifo

   @ RDY = low --> no logging
   lsls  r7, r3, #1                          @ 1cy
   tst   r7, r0                              @ 1cy
   beq   .L_no_rdy                           @ 1cy --> 4cy

   @ second: check if something needs to be send to other core
   cmp   r8, r10                             @ 1cy
   beq   .L_no_multicore_fifo                @ 1cy --> 6cy
                                             @ --> 5cy

@ -------------------------------------------------------------------------
@ Send GPIO state via FIFO
@ -------------------------------------------------------------------------
@ assumption: r0 = GPIO data for logging
@ assumption: r4 = SIO_BASE
@ using: r6
@ using: r7
@ --> 5cy

   movs  r7, #SIO_FIFO_ST_RDY_BITS           @ 1cy
   ldr   r6, [r4, #SIO_FIFO_ST_OFFSET]       @ 1cy
   tst   r6, r7                              @ 1cy
   @ timing error here
   @ in case of a full fifo, 65c02 cycle will take extra RP2040 cycles
   @ as this should not happen (but could), this must be accepted
   beq   .L_multicore_overflow               @ 1cy --> 11cy (breaks timing)
   str   r0, [r4, #SIO_FIFO_WR_OFFSET]       @ 1cy
                                             @ --> 10cy

@ -------------------------------------------------------------------------
@ check if trap trigger mark was set
@ -------------------------------------------------------------------------
@ assumption: r4 = SIO_BASE
@ assumption: r3 = 65C02 CLK mask
@ using: r7
@ --> 10cy
.L_multicore_fifo_done:
   cmp   r8, r9                              @ 1cy
   bne   .L_no_trap                          @ 1cy -> 13cy
   lsls  r7, r3, #1                          @ 1cy
   str   r7, [r4, #SIO_GPIO_OUT_CLR_OFFSET]  @ 1cy
   bics  r0, r0, r7   @ r0 = r0 & ~r7        @ 1cy

@ -------------------------------------------------------------------------
@ cycle counter and logging
@ -------------------------------------------------------------------------
@ assumption: r0 = bus/GPIO data
@ assumption: r3 = 65C02 CLK mask
@ using: r5 (will be reset at start of next loop, this is at the end)
@ using: r6
@ using: r7
@ --> 15cy
.L_trap_done:
   @ increase cycle counter
   ldr   r7, cycle_counter                   @ 2cy
   @ move bits up to discard bits and get them down again
   @ --> and #0x00000FFF (4096 entries)
   lsls  r5, r7, #20                         @ 1cy
   @ move back and align index to 32bit addressing
   lsrs  r5, r5, #18                         @ 1cy
   ldr   r6, buslog                          @ 2cy
   str   r0, [r6, r5]                        @ 2cy
   adds  r7, #1                              @ 1cy
   strx  r7, cycle_counter                   @ 2cy
                                             @ --> 26cy

@ -------------------------------------------------------------------------
@ rinse and repeat
@ -------------------------------------------------------------------------
@ --> 26cy
.L_skip_logging:

#if TEST_CODE
   bkpt  0x22
   bkpt  0x23
   bkpt  0x24
   bkpt  0x28
   bkpt  0x29
   bkpt  0x2a
   bkpt  0x2b
   bkpt  0x2c
   bkpt  0x1f
   ldr   r7, saved_stack
   mov   sp, r7
   bkpt  0x10  @disable tracing output
   pop   {r0, r1, r2, r3, r4}
   mov   r8,  r0
   mov   r9,  r1
   mov   r10, r2
   mov   r11, r3
   mov   r12, r4
   pop   {r0, r1, r2, r3, r4, r5, r6, r7, pc}
#else
   @ the delay below can be removed.
   @ only here for having clock high and low using roughly the same time
   delay 2                                   @ 2cy
   b     .L_main_loop                        @ 2cy --> 30cy
#endif


@ =========================================================================
@ less critical parts: post process
@ =========================================================================
@ --> 4cy
.L_no_rdy:
   delay 20                                  @ 20cy
   b     .L_skip_logging                     @ 2cy --> 26cy

@ --> 6cy
.L_no_multicore_fifo:
   delay 2                                   @ 2cy
   b     .L_multicore_fifo_done              @ 2cy --> 10cy

@ --> 13cy
.L_no_trap:
   b     .L_trap_done                        @ 2cy --> 15cy

@ -------------------------------------------------------------------------
@ handling FIFO overflow
@ since the is a loop waiting for a place in the fifo, counting cycles does
@ make sense here - also bit 31 is set as an indication
@ -------------------------------------------------------------------------
@ assumption: r0 = GPIO data
@ assumption: r3 = 65C02 CLK mask
@ assumption: r4 = SIO_BASE
@ assumption: r7 = SIO_FIFO_ST_RDY_BITS
@ using: r6
.L_multicore_overflow:
   lsls  r6, r3, #6
   orrs  r0, r6
   movs  r7, #SIO_FIFO_ST_RDY_BITS
.L_multicore_wait:
   ldr   r6, [r4, #SIO_FIFO_ST_OFFSET]
   tst   r6, r7
   beq   .L_multicore_wait
   str   r0, [r4, #SIO_FIFO_WR_OFFSET]
   b     .L_multicore_fifo_done

@ =========================================================================
@ exported variables
@ =========================================================================

.balign 4
.L_sp_base:
   .word .L_sp_base
cycle_counter:
   .word 0x00000000
ramstart:
   .word 0x00c0ffee
romptr:
   .word 0xdeadbeef
buslog:
   .word 0x00000000
#if TEST_CODE
saved_stack:
   .word 0
#endif
