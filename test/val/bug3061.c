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

    /* Additional constant comparisons from avolkov76's #3066 example.
    ** Promote signed char to int before converting to the unsigned type.
    */
    CHECK ((signed char) -127 > 65408U);
    CHECK ((signed char) -127 > -128U);
    CHECK ((signed char) -127 == -127U);
    CHECK ((signed char) -127 < -126U);
    CHECK ((signed char) -127 > 65408UL);
    CHECK ((signed char) -127 > -128UL);
    CHECK ((signed char) -127 == -127UL);
    CHECK ((signed char) -127 < -126UL);

    /* Casts and U suffixes must both preserve the unsigned int value
    ** when the common type is signed long.
    */
    CHECK ((unsigned) 32785 >= -669778560L);
    CHECK (!((unsigned) 32768 < -65536L));
    CHECK (32785U >= -669778560L);
    CHECK (!(32768U < -65536L));
    CHECK (65535U > -1L);

    /* Wrap at the common unsigned width, but keep signed pairs signed. */
    CHECK (!(-32769L >= 4294967295UL));
    CHECK (-1L == 4294967295UL);
    CHECK (4294967295UL > -2L);
    CHECK (-1 > 0U);
    CHECK (0U < -30000);
    CHECK (-1 < 0);
    CHECK (-1L < 0);

    printf ("Failures: %u\n", Failures);
    return Failures ? EXIT_FAILURE : EXIT_SUCCESS;
}
