#include <limits.h>
#include <stdio.h>
#include <stddef.h>

int main (void)
{
    printf ("%u %u %u %u %u\n", (unsigned) CHAR_BIT,
            (unsigned) (CHAR_BIT * sizeof (int)),
            (unsigned) (CHAR_BIT * sizeof (long)),
            (unsigned) (CHAR_BIT * sizeof (size_t)),
            (unsigned) (CHAR_BIT * sizeof (void*)));
    return 0;
}
