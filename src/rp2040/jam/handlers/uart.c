/**
 * Copyright (c) 2023-2026 Sven Oliver "SvOlli" Moll
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * This program implements a JAM (Just Another Machine) custom platform
 * for the Sorbus Computer
 */

#include "jam.h"

#include <hardware/uart.h>
#include <pico/util/queue.h>

//#define FIFO256_INLINE FIFO256_INLINE
// include code as inline
//#include "fifo256.c"

//
// internal functions
//


extern uint16_t sorbus_codepage[0x80];

fifo256_t uart_in_queue, uart_out_queue;

void console_set_uart( uint8_t data )
{
   console_crlf_enabled        = data & 1;
   console_flowcontrol_enabled = data & 2;
   console_utf8conv            = data & 4;
   uart_set_translate_crlf( uart0, console_crlf_enabled );
}


//
// API functions
//


void io_irq_uart_write_w( uint32_t in, uint16_t address, uint8_t data )
{
   if( (address & 0x03) == (MEM_ADDR_UART_WRITE & 0x03) )
   {
      if( fifo256_put( &uart_out_queue, data ) )
      {
         ram[MEM_ADDR_UART_WRITE_SIZE] = fifo256_count( &uart_out_queue );
      }
      else
      {
         // buffer overflow... really?
         ram[MEM_ADDR_UART_CONTROL] |= 0x40;
      }
   }
}


void io_irq_uart_ctrl_r( uint32_t in, uint16_t address, uint8_t data )
{
   ram[MEM_ADDR_UART_CONTROL] &= 0x3F;
}


void io_irq_uart_read_r( uint32_t in, uint16_t address, uint8_t data )
{
   // first of all drop first element of queue
   if( fifo256_drop( &uart_in_queue ) )
   {
      // now let's check if there still is data left in queue
      if( fifo256_peek( &uart_in_queue, &data ) )
      {
         // there was something in the queue, let's use it
         ram[MEM_ADDR_UART_READ]      = data;
         ram[MEM_ADDR_UART_READ_SIZE] = fifo256_count( &uart_in_queue );
         // everything is done, success!
         return;
      }
   }
   // nothing in queue: clear everything
   ram[MEM_ADDR_UART_READ]      = 0;
   ram[MEM_ADDR_UART_READ_SIZE] = 0;
}


void uart_reset()
{
   uint8_t i;

   // set up default UTF-8 conversion in non-accessible RAM
   for( i = 0; i < 0x80; ++i )
   {
      ram[MEM_ADDR_UTF8_DEF_PAGE+0x00+i] = sorbus_codepage[i] & 0xFF;
      ram[MEM_ADDR_UTF8_DEF_PAGE+0x80+i] = sorbus_codepage[i] >> 8;
   }
   ram[MEM_ADDR_UTF8MP] = MEM_ADDR_UTF8_DEF_PAGE >> 8;

   fifo256_init( &uart_in_queue );
   fifo256_init( &uart_out_queue );
   ram[MEM_ADDR_UART_CONTROL]    = 0x05;
   console_set_uart( ram[MEM_ADDR_UART_CONTROL] );
}
