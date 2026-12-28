/**
 * Copyright (c) 2023-2026 Sven Oliver "SvOlli" Moll
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * This program implements a JAM (Just Another Machine) custom platform
 * for the Sorbus Computer
 */

#include "jam.h"
#include "bus.h"
#include "dhara_flash.h"
#include "3rdparty/dhara/error.h"

#include <pico/stdlib.h>


static alarm_id_t flush_alarm = 0;
static uint16_t _lba = 0;
static uint16_t _mem = 0;
uint32_t internaldrive_job = 0;

static int64_t intdrive_flush( __unused alarm_id_t id,
                               __unused void *user_data )
{
   if( !internaldrive_job )
   {
      // trigger the actual sync
      internaldrive_job = MEM_ADDR_ID_SYNC;
   }

   // alarm is done
   return 0;
}


static inline void intdrive_delayed_flush()
{
   if( flush_alarm )
   {
      cancel_alarm( flush_alarm );
   }
   flush_alarm = add_alarm_in_ms( 250, intdrive_flush, NULL, true );
}


//
// API functions
//


void io_irq_intdrive_w( uint32_t in, uint16_t address, uint8_t data )
{
   // unused gap
   if( (address & 0x03) == 2 )
   {
      return;
   }

   if( internaldrive_job )
   {
      return;
   }

   // cache parameters, just in case
   _lba = *(uint16_t*)&ram[MEM_ADDR_ID_LBA];
   _mem = *(uint16_t*)&ram[MEM_ADDR_ID_MEM];
   internaldrive_job = address;
}


void internaldrive_check_job()
{
   if( !internaldrive_job )
   {
      return;
   }

   int retval = 0;   // no error code set -> all ok

   // flush is now available via API
   // but will be also run automatically after write and trim via an alarm
   if( (internaldrive_job & 0x07) == 6 )
   {
      dhara_flash_sync();
      // only after the flush a new alarm would make sense
      flush_alarm = 0;
      internaldrive_job = 0;
      return;
   }

   // sanity checks
   if( !dhara_flash_size )
   {
      // size = 0: no dhara image found
      ram[internaldrive_job] = 0xF0;
      internaldrive_job = 0;
      return;
   }

   // signalize that work was started
   ram[internaldrive_job] = 0x00;

   // filter out bad ranges, removing second line would write protect ROM
   if( (_mem < 0x0004) ||                                    // zeropage I/O
       ((_mem > (0xD000-SECTOR_SIZE)) && (_mem < 0xDF80)) || // $Dxxx I/O
       (_mem > (0x10000-SECTOR_SIZE)) )                      // would go out of bounds
   {
      // DMA would run into I/O which is not possible, only RAM works
      ram[internaldrive_job] = 0xF1;
      internaldrive_job = 0;
      return;
   }

   if( _lba >= 0x9000 ) // could also be if( *lba >= dhara_flash_size )
   {
      // only 36864 sectors are available
      // sectors up to 32767 are used with CP/M-fs
      // sectors 32768 to 36863 are only accessable via raw sector read write
      ram[internaldrive_job] = 0xF2;
      internaldrive_job = 0;
      return;
   }

   switch( internaldrive_job & 7 )
   {
      case 4: // read
         retval = dhara_flash_read( _lba, &ram[_mem] );
         break;
      case 5: // write
         // make sure 65C02 is stopped, to minimize chance of FIFO overflow
         gpio_clr_mask( BUS_CONFIG_mask_rdy );
         retval = dhara_flash_write( _lba, &ram[_mem] );
         gpio_set_mask( BUS_CONFIG_mask_rdy );
         intdrive_delayed_flush();
         break;
      case 6: // flush
         // make sure 65C02 is stopped, to minimize chance of FIFO overflow
         gpio_clr_mask( BUS_CONFIG_mask_rdy );
         dhara_flash_sync();
         gpio_set_mask( BUS_CONFIG_mask_rdy );
         break;
      case 7: // trim
         // make sure 65C02 is stopped, to minimize chance of FIFO overflow
         gpio_clr_mask( BUS_CONFIG_mask_rdy );
         retval = dhara_flash_trim( _lba );
         gpio_set_mask( BUS_CONFIG_mask_rdy );
         intdrive_delayed_flush();
         break;
      default:
         internal_error( __FILE__, __LINE__, "unhandled switch", internaldrive_job );
         break;
   }

   if( retval )
   {
      // report error, do not continue
      ram[internaldrive_job] = 0xF4;
      internaldrive_job = 0;
      return;
   }

   // increment pointers
   *(uint16_t*)&ram[MEM_ADDR_ID_LBA] = _lba + 1;
   *(uint16_t*)&ram[MEM_ADDR_ID_MEM] = _mem + SECTOR_SIZE;
   // signalize that operation was completed successfully
   ram[internaldrive_job] = 0x80;

   // alarm is done
   internaldrive_job = 0;
   return;
}


int info_internaldrive( char *buffer, size_t size )
{
   dhara_flash_info_t dhara_info;
   uint16_t *lba = (uint16_t*)&ram[MEM_ADDR_ID_LBA];
   uint16_t *mem = (uint16_t*)&ram[MEM_ADDR_ID_MEM];

   dhara_flash_info( &dhara_info );
   uint64_t hw_size  = dhara_info.erase_cells * dhara_info.erase_size;
   uint64_t lba_size = dhara_info.sectors * dhara_info.sector_size;

   return snprintf( buffer, size,
      /*01*/ "hw sector size:  %08lx (%lu)\n"
      /*02*/ "hw num sectors:  %08lx (%lu)\n"
      /*03*/ "hw size:         %6.2fMB\n"
      /*04*/ "page size:       %08lx (%lu)\n"
      /*05*/ "pages:           %08lx (%lu)\n"
      /*06*/ "lba sector size: %08lx (%lu)\n"
      /*07*/ "lba num sectors: %08lx (%lu)\n"
      /*08*/ "lba size:        %6.2fMB\n"
      /*09*/ "gc ratio         %08lx (%lu)\n"
      /*10*/ "read status:     %lu\n"
      /*11*/ "read error:      %s\n"
      /*12*/ "ID_LBA ($%04x):  %04x (sector used for next transfer)\n"
      /*13*/ "ID_MEM ($%04x):  %04x (memory used for next transfer)\n"
      /*14*/ "last LBA:        %04x (sector used for last transfer)\n"
      /*15*/ "last MEM:        %04x (memory used for last transfer)\n"
      /*01*/ , dhara_info.erase_size, dhara_info.erase_size
      /*02*/ , dhara_info.erase_cells, dhara_info.erase_cells
      /*03*/ , (float)hw_size / (0x100000)   // convert to megabytes
      /*04*/ , dhara_info.page_size, dhara_info.page_size
      /*05*/ , dhara_info.pages, dhara_info.pages
      /*06*/ , dhara_info.sector_size, dhara_info.sector_size
      /*07*/ , dhara_info.sectors, dhara_info.sectors
      /*08*/ , (float)lba_size / (0x100000)  // convert to megabytes
      /*09*/ , dhara_info.gc_ratio, dhara_info.gc_ratio
      /*10*/ , dhara_info.read_status
      /*11*/ , dhara_strerror( dhara_info.read_errcode )
      /*12*/ , MEM_ADDR_ID_LBA, *lba
      /*13*/ , MEM_ADDR_ID_MEM, *mem
      /*14*/ , _lba
      /*15*/ , _mem
   );
}
