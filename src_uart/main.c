#include "xparameters.h"
#include "xil_io.h"
#include "xil_printf.h"
#include "sleep.h"
#include "xuartlite_l.h"

#define N              10

#define LED_ADDR       XPAR_AXI_GPIO_0_BASEADDR
#define SW_ADDR        (XPAR_AXI_GPIO_0_BASEADDR + 0x8)
#define UART_ADDR      XPAR_AXI_UARTLITE_0_BASEADDR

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
#define LED_VALUE      0x7FFF

#define LED_DELAY_US   1000000U
#define LED_GAP_US     250000U
#define POLL_US        500U

#define EV_NONE        0
#define EV_MODE        1
#define EV_DATA        2

int A[N][N];
int B[N][N];
int C[N][N];

static u32 read_mode(void)
{
    return Xil_In32(SW_ADDR) & 1;
}

static void show(u32 value, u32 mode)
{
    Xil_Out16(LED_ADDR, (u16)(value | (mode ? LED_MODE : 0)));
}

static int read_number(void)
{
    int value = 0;
    char ch;

    do {
        ch = XUartLite_RecvByte(UART_ADDR);
    } while (ch < '0' || ch > '9');

    while (ch >= '0' && ch <= '9') {
        value = value * 10 + (ch - '0');
        ch = XUartLite_RecvByte(UART_ADDR);
    }
    return value;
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

static int pause_us(u32 us, u32 mode)
{
    while (us > 0) {
        usleep(POLL_US);
        us = (us > POLL_US) ? us - POLL_US : 0;
        if (!XUartLite_IsReceiveEmpty(UART_ADDR))
            return EV_DATA;
        if (read_mode() != mode)
            return EV_MODE;
    }
    return EV_NONE;
}

static int show_result(u32 mode)
{
    int i, j, ev;

    for (i = 0; i < N; i++) {
        for (j = 0; j < N; j++) {
            show(C[i][j] & LED_VALUE, mode);
            if ((ev = pause_us(LED_DELAY_US, mode)) != EV_NONE)
                return ev;
            show(0, mode);
            if ((ev = pause_us(LED_GAP_US, mode)) != EV_NONE)
                return ev;
        }
    }
    return EV_NONE;
}

static void read_matrices(void)
{
    int i, j;

    for (i = 0; i < N; i++)
        for (j = 0; j < N; j++)
            A[i][j] = read_number();

    for (i = 0; i < N; i++)
        for (j = 0; j < N; j++)
            B[i][j] = read_number();

    usleep(POLL_US);
    while (!XUartLite_IsReceiveEmpty(UART_ADDR))
        XUartLite_RecvByte(UART_ADDR);
}

static void print_result(u32 mode)
{
    int i, j;

    xil_printf("MODE %s\r\n", mode ? "accelerator" : "software");
    for (i = 0; i < N; i++) {
        for (j = 0; j < N; j++)
            xil_printf("%d ", C[i][j]);
        xil_printf("\r\n");
    }
    xil_printf("END\r\n");
}

int main(void)
{
    u32 mode;
    int ev = EV_DATA;

    show(0, read_mode());
    xil_printf("READY\r\n");

    while (1) {
        if (ev == EV_DATA)
            read_matrices();

        mode = read_mode();
        show(0, mode);
        show(LED_LD0, mode);

        if (mode)
            hw_matmul();
        else
            sw_matmul();

        show(LED_LD1, mode);
        print_result(mode);

        ev = pause_us(LED_DELAY_US, mode);
        while (ev == EV_NONE)
            ev = show_result(mode);
    }

    return 0;
}
