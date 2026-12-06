
#include <stdint.h>

#ifndef count_of
#define count_of(a) (sizeof(a)/sizeof(a[0]))
#endif

/* fake GPIO and FIFO registers */

typedef struct {
   uint32_t SIO_CPUID;           // 0x00000000
   uint32_t SIO_GPIO_IN;         // 0x00000004
   uint32_t SIO_GPIO_HI_IN;      // 0x00000008
   uint32_t SIO_GPIO_IN_PADDING; // 0x0000000c

   uint32_t SIO_GPIO_OUT;     // 0x00000010
   uint32_t SIO_GPIO_OUT_SET; // 0x00000014
   uint32_t SIO_GPIO_OUT_CLR; // 0x00000018
   uint32_t SIO_GPIO_OUT_XOR; // 0x0000001c

   uint32_t SIO_GPIO_OE;     // 0x00000020
   uint32_t SIO_GPIO_OE_SET; // 0x00000024
   uint32_t SIO_GPIO_OE_CLR; // 0x00000028
   uint32_t SIO_GPIO_OE_XOR; // 0x0000002c

   uint32_t SIO_GPIO_HI_OUT;     // 0x00000030
   uint32_t SIO_GPIO_HI_OUT_SET; // 0x00000034
   uint32_t SIO_GPIO_HI_OUT_CLR; // 0x00000038
   uint32_t SIO_GPIO_HI_OUT_XOR; // 0x0000003c

   uint32_t SIO_GPIO_HI_OE;     // 0x00000040
   uint32_t SIO_GPIO_HI_OE_SET; // 0x00000044
   uint32_t SIO_GPIO_HI_OE_CLR; // 0x00000048
   uint32_t SIO_GPIO_HI_OE_XOR; // 0x0000004c

   uint32_t SIO_FIFO_ST; // 0x00000050
   uint32_t SIO_FIFO_WR; // 0x00000054
   uint32_t SIO_FIFO_RD; // 0x00000058
} sio_t;

sio_t SIO_BASE = { 0 };
uint8_t memory[0x12000];
uint8_t *ram = &memory[0];
uint32_t buslog_states[0x1000];
extern uint8_t *romptr;

uint32_t GPIO_test_values[] = 
{
0x3e00df01,
0x3e42df0e,
0x3f00df0d,
0x3f00df0c,
0x3e01df00,
0x3f000200,
0x3f000201,
0x3f000202,
0x3f000203,
0x3f000204,
0x3f000205,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x1f0001f9,
0x3f0001f9,
0x3f0001f9,
0x3f0001f9,
0x3f0001f8,
0x3f0001f7,
0x3fdafffc,
0x3ffffffd,
0x3fe2ffda,
0x3f30ffdb,
0x3fa2ffdc,
0x3f000226,
0x3f000227,
0x3f000000,
0x3fa2ffdc,
0x3f01ffdd,
0x3f8effde,
0x3f00ffdf,
0x3fdfffe0,
0x3e01df00,
0x3f4cffe1,
0x3f00ffe2,
0x3fe0ffe3,
0x3f4ce000,
0x3f1ce001,
0x3fe1e002,
0x3fd8e11c,
0x3f78e11d,
0x3fe2e11e,
0x3fe2e11e,
0x3f30e11f,
0x3fa2e120,
0x3f000226,
0x3f000227,
0x3f000000,
0x3fa2e120,
0x3f07e121,
0x3fbde122,
0x3fa1e123,
0x3ff8e124,
0x3ffff8a8,
0x3f9de125,
0x3f78e126,
0x3fdfe127,
0x3effdf7f,
0x3fcae128,
0x3f10e129,
0x3ff7e12a,
0x3fbde122,
0x3fa1e123,
0x3ff8e124,
0x3f49f8a7,
0x3f9de125,
0x3f78e126,
0x3fdfe127,
0x3e49df7e,
0x3fcae128,
0x3f10e129,
0x3ff7e12a,
0x3fbde122,
0x3fa1e123,
0x3ff8e124,
0x3ff5f8a6,
0x3f9de125,
0x3f78e126,
0x3fdfe127,
0x3ef5df7d,
0x3fcae128,
0x3f10e129,
0x3ff7e12a,
0x3fbde122,
0x3fa1e123,
0x3ff8e124,
0x3fddf8a5,
0x3f9de125,
0x3f78e126,
0x3fdfe127,
0x3edddf7c,
0x3fcae128,
0x3f10e129,
0x3ff7e12a,
0x3fbde122,
0x3fa1e123,
0x3ff8e124,
0x3ffff8a4,
0x3f9de125,
0x3f78e126,
0x3fdfe127,
0x3effdf7b,
0x3fcae128,
0x3f10e129,
0x3ff7e12a,
0x3fbde122,
0x3fa1e123,
0x3ff8e124,
0x3f9bf8a3,
0x3f9de125,
0x3f78e126,
0x3fdfe127,
0x3e9bdf7a,
0x3fcae128,
0x3f10e129,
0x3ff7e12a,
0x3fbde122,
   0x1f38001a,
   0x7fffe000,
   0x7fffe000,
   0x00ff0000,
   0x00ff0003,
   0x00ff0004,
   0x00ffcfff,
   0x00ffd000,
   0x00ffdeff,
   0x0000df00,
   0x0001df00,
   0x00ffdf01,
   0x00ffdf77,
   0x00ffdf78,
   0x00ffdfff,
   0x00ffe000,
   0x00ffffff
};

void bus_run_asm();

int putchar(int character);

int puthex(uint32_t value, uint32_t start)
{
   char hexdigits[] = "0123456789abcdef";
   putchar('0');
   putchar('x');
   for( int i = start*4; i >= 0; i -= 4 )
   {
#if 1
      putchar( hexdigits[(value >> i) & 0xF] );
#else
      char c = (value >> i) & 0xF;
      if( c < 10 )
      {
         putchar(c+'0');
      }
      else
      {
         putchar(c+'a'-10);
      }
#endif
   }
}

int puthex2(uint32_t value)
{
   puthex( value, 1 );
}

int puthex4(uint32_t value)
{
   puthex( value, 3 );
}

int puthex8(uint32_t value)
{
   puthex( value, 7 );
}

int putstring(const char *s)
{
   for( const char *c = s; *c; ++c )
   {
      putchar(*c);
   }
}


uint8_t peek( uint16_t address )
{
   if( address < 0xE000 )
   {
      return memory[address];
   }
   return romptr[address];
}


void runtest( uint32_t bus, int setbank )
{
   static int logidx = 0;

   if( setbank )
   {
      romptr = (bus & 0x40000000) ? &memory[0x2000] : &memory[0x0000];
   }
   
   SIO_BASE.SIO_GPIO_IN = bus & 0x3fffffff;
   SIO_BASE.SIO_FIFO_WR = 0xffffffff;


   bus_run_asm();

   putstring( "GPIO=" );
   puthex8( bus );
   putchar('/');
   puthex8( buslog_states[logidx++] );
   putchar('/');
   puthex2( peek( bus & 0xFFFF ) );
   putstring( " bs=" );
   puthex4( (uint32_t)(romptr - &memory[0x0000]) );
   putstring( " FIFO=" );
   puthex8( SIO_BASE.SIO_FIFO_WR );
   putchar('\n');
}


int main()
{
   int i;
   memory[0x10000] = 0x4c;
   romptr = &memory[0x2000];
   memory[0x200] = 'S';
   memory[0x201] = 'v';
   memory[0x202] = 'O';
   memory[0x203] = 'l';
   memory[0x204] = 'l';
   memory[0x205] = 'i';
#if 0
   putstring( " bankstart=" );
   puthex8( (uint32_t)romptr );
   putchar(' ');
   puthex8( (uint32_t)&memory[0x0000] );
   putchar(' ');
   puthex8( (uint32_t)&memory[0x2000] );
   putchar('\n');
#endif

   for( i = 0; i < count_of(GPIO_test_values); ++i )
   {
      uint32_t GPIO = GPIO_test_values[i];
      
      if( GPIO < 0x1000000 )
      {
         runtest( 0x7f000000 | GPIO, 1 );
         runtest( 0x7e000000 | GPIO, 1 );
         runtest( 0x3f000000 | GPIO, 1 );
         runtest( 0x3e000000 | GPIO, 1 );
      }
      else
      {
         runtest( GPIO, 0 );
      }
      
   }
   return 0;
}
