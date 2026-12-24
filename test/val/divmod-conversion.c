/* Convert constants to the common target type before division or modulo. */

#include <stdio.h>

static unsigned Failures;

static void Check (unsigned long Got, unsigned long Want,
                   const char* Expr, unsigned Line)
{
    if (Got != Want) {
        printf ("Line %u: %s: got %lu, expected %lu\n",
                Line, Expr, Got, Want);
        ++Failures;
    }
}

#define CHECK(Expr, Want) \
    Check ((unsigned long)(Expr), (unsigned long)(Want), #Expr, __LINE__)

/* Volatile operands also check the generated runtime operations. */
#define TEST(LType, LValue, RType, RValue, Quotient, Remainder) \
    { \
        volatile LType Left = (LType)(LValue); \
        volatile RType Right = (RType)(RValue); \
        CHECK ((LType)(LValue) / (RType)(RValue), Quotient); \
        CHECK (Left / (RType)(RValue), Quotient); \
        CHECK ((LType)(LValue) / Right, Quotient); \
        CHECK (Left / Right, Quotient); \
        CHECK ((LType)(LValue) % (RType)(RValue), Remainder); \
        CHECK (Left % (RType)(RValue), Remainder); \
        CHECK ((LType)(LValue) % Right, Remainder); \
        CHECK (Left % Right, Remainder); \
    }

int main (void)
{
    /* A negative int becomes unsigned at the target's 16-bit width. */
    TEST (int, -30000, unsigned, 256, 138U, 208U);
    TEST (int, -30000, unsigned, 100, 355U, 36U);
    TEST (int, -1, unsigned, 256, 255U, 255U);
    TEST (int, -32767 - 1, unsigned, 3, 10922U, 2U);
    TEST (unsigned, 65535U, int, -2, 1U, 1U);
    TEST (int, -30000, unsigned, -256, 0U, 35536U);
    TEST (signed char, -127, unsigned, 256, 255U, 129U);

    /* Widen before operating: signed long can represent unsigned int. */
    TEST (int, -30000, unsigned long, 256, 16777098UL, 208UL);
    TEST (long, -30000, unsigned, 255, -117L, -165L);
    TEST (unsigned, 65535U, long, -256, -255L, 255L);
    TEST (long, -30000, unsigned long, 256, 16777098UL, 208UL);
    TEST (unsigned long, 4294967295UL, int, -2, 1UL, 1UL);
    TEST (long, -2147483647L - 1L, unsigned long, 3,
          715827882UL, 2UL);

    /* Integer promotions and signed division keep their usual behavior. */
    TEST (signed char, -127, unsigned char, 5, -25, -2);
    TEST (unsigned char, 255, signed char, -2, -127, 1);
    TEST (int, -30000, int, 255, -117, -165);
    TEST (int, 30000, int, -255, -117, 165);
    TEST (int, -30000, int, -255, 117, -165);
    TEST (unsigned, 30000, unsigned, 256, 117U, 48U);

    /* Keep literal operand types and cast placement explicit.
    ** Casting the result cannot replace converting operands first.
    */
    CHECK (-30000 / 256U, 138U);
    CHECK ((unsigned) -30000 / 256U, 138U);
    CHECK ((unsigned) (-30000 / 256U), 138U);
    CHECK (35536U / 256U, 138U);
    CHECK (-30000 % 256U, 208U);

    /* A non-power-of-two divisor exposes incorrect remainders too. */
    CHECK (-30000 / 100U, 355U);
    CHECK (-30000 % 100U, 36U);
    CHECK ((unsigned) -30000 / 100U, 355U);
    CHECK ((unsigned) (-30000 / 100U), 355U);
    CHECK ((unsigned) -30000 % 100U, 36U);
    CHECK ((unsigned) (-30000 % 100U), 36U);

    /* Normalize the right operand as well as 32-bit target operands. */
    CHECK (65535U / -2, 1U);
    CHECK (65535U % -2, 1U);
    CHECK (-30000L / 256UL, 16777098UL);
    CHECK ((unsigned long) -30000L / 256UL, 16777098UL);
    CHECK ((unsigned long) (-30000L / 256UL), 16777098UL);
    CHECK (-30000L % 256UL, 208UL);

    return Failures != 0;
}
