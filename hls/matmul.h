#ifndef MATMUL_H
#define MATMUL_H

#define N 10

typedef unsigned char u8;
typedef unsigned int  u32;

void matmul(const u8 A[N][N], const u8 B[N][N], u32 C[N][N]);

#endif
