#include <stdio.h>
#include <stdlib.h>
#include "matmul.h"

#define TESTS 6

static const u8 A_LAB1[N][N] = {
    {1, 2, 3, 4, 5, 6, 7, 8, 9, 1},
    {3, 1, 4, 1, 5, 9, 2, 6, 5, 3},
    {2, 7, 1, 8, 2, 8, 1, 8, 2, 8},
    {1, 4, 1, 4, 2, 1, 3, 5, 6, 2},
    {5, 7, 7, 2, 1, 5, 6, 6, 4, 9},
    {9, 8, 7, 6, 5, 4, 3, 2, 1, 9},
    {1, 1, 2, 3, 5, 8, 1, 3, 2, 1},
    {6, 2, 8, 3, 1, 8, 5, 3, 7, 1},
    {4, 6, 6, 9, 2, 2, 9, 7, 1, 3},
    {8, 3, 5, 9, 7, 9, 3, 2, 3, 8}
};

static const u8 B_LAB1[N][N] = {
    {1, 2, 3, 4, 5, 6, 7, 8, 9, 10},
    {2, 3, 4, 5, 6, 7, 8, 9, 10, 1},
    {3, 4, 5, 6, 7, 8, 9, 10, 1, 2},
    {4, 5, 6, 7, 8, 9, 10, 1, 2, 3},
    {5, 6, 7, 8, 9, 10, 1, 2, 3, 4},
    {6, 7, 8, 9, 10, 1, 2, 3, 4, 5},
    {7, 8, 9, 10, 1, 2, 3, 4, 5, 6},
    {8, 9, 10, 1, 2, 3, 4, 5, 6, 7},
    {9, 10, 1, 2, 3, 4, 5, 6, 7, 8},
    {10, 1, 2, 3, 4, 5, 6, 7, 8, 9}
};

static void reference(const u8 A[N][N], const u8 B[N][N], u32 C[N][N])
{
    int i, j, k;
    for (i = 0; i < N; i++)
        for (j = 0; j < N; j++) {
            C[i][j] = B[i][j];
            for (k = 0; k < N; k++)
                C[i][j] += (u32)A[i][k] * (u32)A[k][j];
        }
}

static void fill(int test, u8 A[N][N], u8 B[N][N])
{
    int i, j;
    for (i = 0; i < N; i++)
        for (j = 0; j < N; j++) {
            switch (test) {
            case 0:  A[i][j] = A_LAB1[i][j]; B[i][j] = B_LAB1[i][j]; break;
            case 1:  A[i][j] = 0;            B[i][j] = 0;            break;
            case 2:  A[i][j] = 255;          B[i][j] = 255;          break;
            default: A[i][j] = rand() & 0xFF; B[i][j] = rand() & 0xFF; break;
            }
        }
}

static const char *name[TESTS] = {
    "lab 1 matrices", "all zeros", "all 255 (maximum)", "random 1", "random 2", "random 3"
};

int main(void)
{
    u8  A[N][N], B[N][N];
    u32 C[N][N], R[N][N];
    int test, i, j, errors, total = 0;

    srand(1);

    for (test = 0; test < TESTS; test++) {
        fill(test, A, B);
        matmul(A, B, C);
        reference(A, B, R);

        errors = 0;
        for (i = 0; i < N; i++)
            for (j = 0; j < N; j++)
                if (C[i][j] != R[i][j]) {
                    if (errors < 5)
                        printf("  MISMATCH C[%d][%d]: DUT = %u, expected = %u\n", i, j, C[i][j], R[i][j]);
                    errors++;
                }

        printf("TEST %d (%s): %s, C[0][0] = %u, C[9][9] = %u\n",
               test + 1, name[test], errors ? "FAIL" : "PASS", C[0][0], C[N - 1][N - 1]);
        total += errors;
    }

    printf("RESULT: %s (%d mismatches)\n", total ? "FAIL" : "PASS", total);
    return total;
}
