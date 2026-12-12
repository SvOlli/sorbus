
#include <stdlib.h>
#include <unistd.h>

int main()
{
   for(;;)
   {
      char c = 0x80 + rand()%11;
      write( 1, &c, 1 );
      if( (*(char*)(0xDF09) > 0) && (*(char*)(0xDF08) == 3) )
      {
         return 0;
      }
   }
}
