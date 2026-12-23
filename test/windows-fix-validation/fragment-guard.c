/* Exercise production NewFragment without allocating multi-gigabyte blocks. */
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "fragment.h"
#include "segments.h"
#include "fragdefs.h"

const Collection EmptyCollection = STATIC_COLLECTION_INITIALIZER;
static int ExpectOverflow;

void Error (const char* Format, ...)
{
    if (ExpectOverflow &&
        strcmp (Format, "Fragment allocation size overflow") == 0) {
        puts ("Overflow rejected before allocation");
        exit (EXIT_SUCCESS);
    }
    fputs ("Unexpected fragment error\n", stderr);
    exit (EXIT_FAILURE);
}

void* xmalloc (size_t Size)
{
    void* P;
    if (ExpectOverflow || Size > 1024) {
        fputs ("Unexpected allocation\n", stderr);
        exit (EXIT_FAILURE);
    }
    P = malloc (Size);
    if (P == NULL) {
        exit (EXIT_FAILURE);
    }
    return P;
}

int main (int argc, char* argv[])
{
    Segment Seg;
    Section Sec;
    Fragment* F;
    unsigned I;

    memset (&Seg, 0, sizeof (Seg));
    memset (&Sec, 0, sizeof (Sec));
    Sec.Seg = &Seg;
    if (argc == 2 && strcmp (argv[1], "overflow") == 0) {
        if (sizeof (size_t) != 4 || sizeof (unsigned) != 4) {
            return EXIT_FAILURE;
        }
        ExpectOverflow = 1;
        NewFragment (FRAG_LITERAL, UINT_MAX, &Sec);
        fputs ("Missing allocation overflow rejection\n", stderr);
        return EXIT_FAILURE;
    }
    if (argc != 1) {
        return EXIT_FAILURE;
    }
    for (I = 0; I <= 16; ++I) {
        F = NewFragment (FRAG_LITERAL, I, &Sec);
        if (F->Size != I || F->Sec != &Sec || F->Type != FRAG_LITERAL) {
            return EXIT_FAILURE;
        }
        /* Verify that the complete structure is writable even at size zero. */
        memset (F, 0, sizeof (*F));
        free (F);
        Sec.FragRoot = Sec.FragLast = NULL;
    }
    puts ("Fragment allocation controls passed");
    return EXIT_SUCCESS;
}
