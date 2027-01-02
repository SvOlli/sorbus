
#include "../rp2040/mcurses/mcurses.h"

#include <fcntl.h>
#include <stdio.h>
#include <sys/ioctl.h>
#include <termios.h>
#include <unistd.h>

/*
 *------------------------------------------------------------------------------
 * PHYIO: init, done, putc, getc, nodelay, halfdelay, flush for UNIX or LINUX
 *------------------------------------------------------------------------------
 */
static struct termios   mcurses_oldmode;
static struct termios   mcurses_newmode;
static uint8_t          mcurses_nodelay   = 0;

/*
 *------------------------------------------------------------------------------
 * PHYIO: init (unix/linux)
 *------------------------------------------------------------------------------
 */
uint8_t mcurses_phyio_init (void)
{
   uint8_t  rtc = 0;
   int      fd = fileno (stdin);

   if( tcgetattr( fd, &mcurses_oldmode ) >= 0 )
   {
      mcurses_newmode = mcurses_oldmode;
      mcurses_newmode.c_lflag &= ~ICANON;             // switch off canonical input
      mcurses_newmode.c_lflag &= ~ECHO;               // switch off echo
      mcurses_newmode.c_iflag &= ~ICRNL;              // switch off CR->NL mapping
      mcurses_newmode.c_oflag &= ~TAB3;               // switch off TAB conversion
      mcurses_newmode.c_cc[VINTR] = _POSIX_VDISABLE;  // disable VINTR VQUIT
      mcurses_newmode.c_cc[VQUIT] = _POSIX_VDISABLE;  // but don't touch VSWTCH
      mcurses_newmode.c_cc[VMIN]  = 1;                // block input:
      mcurses_newmode.c_cc[VTIME] = 0;                // one character
      if( tcsetattr( fd, TCSANOW, &mcurses_newmode ) >= 0 )
      {
         rtc = 1;
      }
   }

   return rtc;
}

/*
 *------------------------------------------------------------------------------
 * PHYIO: done (unix/linux)
 *------------------------------------------------------------------------------
 */
void mcurses_phyio_done (void)
{
   int      fd = fileno (stdin);

   (void)tcsetattr( fd, TCSADRAIN, &mcurses_oldmode );
}

/*
 *------------------------------------------------------------------------------
 * PHYIO: putc (unix/linux)
 *------------------------------------------------------------------------------
 */
void mcurses_phyio_putc( uint8_t ch )
{
   putchar( ch );
}

/*
 *------------------------------------------------------------------------------
 * PHYIO: getc (unix/linux)
 *------------------------------------------------------------------------------
 */
uint8_t mcurses_phyio_getc()
{
   uint8_t ch;

   ch = getchar ();

   return (ch);
}

/*
 *------------------------------------------------------------------------------
 * PHYIO: set/reset nodelay (unix/linux)
 *------------------------------------------------------------------------------
 */
void mcurses_phyio_nodelay( uint8_t flag )
{
   int    fd;
   int    fl;

   fd = fileno( stdin );

   if ((fl = fcntl (fd, F_GETFL, 0)) >= 0)
   {
      if (flag)
      {
         fl |= O_NDELAY;
      }
      else
      {
         fl &= ~O_NDELAY;
      }
      (void) fcntl (fd, F_SETFL, fl);
      mcurses_nodelay = flag;
   }
}

/*
 *------------------------------------------------------------------------------
 * PHYIO: set/reset halfdelay (unix/linux)
 *------------------------------------------------------------------------------
 */
void mcurses_phyio_halfdelay( uint16_t tenths )
{
   if( tenths == 0 )
   {
      mcurses_newmode.c_cc[VMIN]  = 1;       /* block input:     */
      mcurses_newmode.c_cc[VTIME] = 0;       /* one character    */
   }
   else
   {
      mcurses_newmode.c_cc[VMIN]  = 0;       /* set timeout      */
      mcurses_newmode.c_cc[VTIME] = tenths;  /* in tenths of sec */
   }

   (void)tcsetattr( 0, TCSADRAIN, &mcurses_newmode );
}

/*
 *------------------------------------------------------------------------------
 * PHYIO: flush output (unix/linux)
 *------------------------------------------------------------------------------
 */
void mcurses_phyio_flush_output ()
{
   fflush( stdout );
}

