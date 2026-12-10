#include "matmul.h"
void matmul(const u8 A[N][N], const u8 B[N][N], u32 C[N][N])
{
    int i, j, k;
    u32 sum;

row:
    for (i = 0; i < N; i++) {
col:
        for (j = 0; j < N; j++) {
            sum = B[i][j];
prod:
            for (k = 0; k < N; k++)
                sum += A[i][k] * A[k][j];
            C[i][j] = sum;
        }
    }
}
