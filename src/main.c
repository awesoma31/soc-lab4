#include "xparameters.h"
#include "xil_io.h"
#include "sleep.h"

#define N              10

#define LED_ADDR       XPAR_AXI_GPIO_0_BASEADDR
#define SW_ADDR        (XPAR_AXI_GPIO_0_BASEADDR + 0x8)

#define ACC_ADDR       XPAR_MATMUL_0_S_AXI_CTRL_BASEADDR
#define ACC_CTRL       0x000
#define ACC_A          0x010
#define ACC_B          0x380
#define ACC_C          0x400
#define ACC_START      0x1
#define ACC_DONE       0x2

#define LED_LD0        0x0001
#define LED_LD1        0x0002
#define LED_MODE       0x8000

#ifdef SIMULATION
#define LED_DELAY_US   2U
#define LED_GAP_US     1U
#define POLL_US        1U
#else
#define LED_DELAY_US   1000000U
#define LED_GAP_US     250000U
#define POLL_US        10000U
#endif

int A[N][N] = {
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

int B[N][N] = {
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

int C[N][N];

static u32 read_mode(void)
{
    return Xil_In32(SW_ADDR) & 1;
}

static void show(u32 value, u32 mode)
{
    Xil_Out16(LED_ADDR, (u16)(value | (mode ? LED_MODE : 0)));
}

static int pause_us(u32 us, u32 mode)
{
    while (us > 0) {
        usleep(POLL_US);
        us = (us > POLL_US) ? us - POLL_US : 0;
        if (read_mode() != mode)
            return 1;
    }
    return 0;
}

static void sw_matmul(void)
{
    int i, j, k;

    for (i = 0; i < N; i++) {
        for (j = 0; j < N; j++) {
            C[i][j] = B[i][j];
            for (k = 0; k < N; k++) {
                C[i][j] += A[i][k] * A[k][j];
            }
        }
    }
}

static void hw_matmul(void)
{
    int *a = &A[0][0];
    int *b = &B[0][0];
    int *c = &C[0][0];
    int n;

    for (n = 0; n < N * N; n++)
        Xil_Out32(ACC_ADDR + ACC_A + 8 * n, a[n]);

    for (n = 0; n < N * N / 4; n++)
        Xil_Out32(ACC_ADDR + ACC_B + 4 * n,
                  b[4 * n] | (b[4 * n + 1] << 8) | (b[4 * n + 2] << 16) | (b[4 * n + 3] << 24));

    Xil_Out32(ACC_ADDR + ACC_CTRL, ACC_START);
    while ((Xil_In32(ACC_ADDR + ACC_CTRL) & ACC_DONE) == 0) {
    }

    for (n = 0; n < N * N; n++)
        c[n] = Xil_In32(ACC_ADDR + ACC_C + 4 * n);
}

static void show_result(u32 mode)
{
    int i, j;

    if (pause_us(LED_DELAY_US, mode))
        return;

    for (i = 0; i < N; i++) {
        for (j = 0; j < N; j++) {
            show((u16)C[i][j], mode);
            if (pause_us(LED_DELAY_US, mode))
                return;
            show(0, mode);
            if (pause_us(LED_GAP_US, mode))
                return;
        }
    }
}

int main(void)
{
    u32 mode;

    while (1) {
        mode = read_mode();

        show(0, mode);
        show(LED_LD0, mode);

        if (mode)
            hw_matmul();
        else
            sw_matmul();

        show(LED_LD1, mode);
        show_result(mode);
    }

    return 0;
}
