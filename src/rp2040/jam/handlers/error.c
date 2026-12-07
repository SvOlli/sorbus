/**
 * Copyright (c) 2023-2026 Sven Oliver "SvOlli" Moll
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * This program implements a JAM (Just Another Machine) custom platform
 * for the Sorbus Computer
 */

#include "jam.h"

#include <pico/stdio.h>

#include <string.h>


static const char *_file = "";
static int _line = 0;
static const char *_message = "";
static uint32_t _value = 0;


void internal_error_clear()
{
   _file = "";
   _line = 0;
   _message = "";
   _value = 0;
}


void internal_error( const char *file, int line,
                     const char *message, uint32_t value )
{
   _file = file;
   _line = line;
   _message = message;
   _value = value;
   if( _message && *_message && (*message != ' ') )
   {
      bus_stop_cause = META_INTERNAL_ERROR;
   }
}


int internal_error_info( char *b, size_t bsize )
{
   if( _message && *_message )
   {
      const char *rp2040 = strstr( _file, "/rp2040/" );
      if( !*rp2040 )
      {
         rp2040 = _file;
      }
      return snprintf( b, bsize, "...%s(%d):\n%s (0x%08x)\n",
                       rp2040, _line, _message, _value );
   }
   return snprintf( b, bsize, "no error\n" );
}
