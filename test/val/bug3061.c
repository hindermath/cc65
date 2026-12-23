/* #3061: Convert constants to the common target type before comparing. */

#include <stdio.h>
#include <stdlib.h>

static unsigned Failures;

#define CHECK(Expr)                         \
    do {                                    \
        if (!(Expr)) {                      \
            printf ("Failed: %s\n", #Expr); \
            ++Failures;                     \
        }                                   \
    } while (0)

int main (void)
{
    unsigned U = 42000U;
    unsigned long UL = 4294967295UL;

    /* With a variable operand, the code generator sees a constant RHS. */
    CHECK (U > -30000);
    CHECK (!(U <= -30000));
    CHECK (U >= -30000);
    CHECK (UL > -255L);
    CHECK (!(UL <= -255L));

    /* Fold both operand orders using 16-bit int and 32-bit long. */
    CHECK (42000U > -30000);
    CHECK (-30000 < 42000U);
    CHECK (35536U == -30000);
    CHECK (-1 == 65535U);
    CHECK (4294967295UL > -255L);
    CHECK (-255L == 4294967041UL);
    CHECK (4294967295UL == -1);

    /* A signed long represents every unsigned int. Char promotes to int. */
    CHECK (0U > -1L);
    CHECK (-1L < 0U);
    CHECK ((unsigned char) 255 > -1);

    printf ("Failures: %u\n", Failures);
    return Failures ? EXIT_FAILURE : EXIT_SUCCESS;
}
