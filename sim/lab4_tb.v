`timescale 1ns / 1ps

module lab4_tb();

    localparam CLK_PERIOD = 10;
    localparam N          = 10;

    reg         clk_100MHz  = 1'b0;
    reg         reset_rtl_0 = 1'b1;
    reg         sw0         = 1'b0;
    wire [15:0] gpio_rtl_0_tri_o;

    wire [14:0] value = gpio_rtl_0_tri_o[14:0];
    wire        mode  = gpio_rtl_0_tri_o[15];

    integer A [0:N*N-1];
    integer B [0:N*N-1];
    integer R [0:N*N-1];
    integer i, j, k, errors;
    realtime t_start, t_sw, t_hw;

    design_1_wrapper dev (
        .clk_100MHz      (clk_100MHz),
        .reset_rtl_0     (reset_rtl_0),
        .gpio_rtl_0_tri_o(gpio_rtl_0_tri_o),
        .gpio_rtl_1_tri_i(sw0),
        .uart_rtl_0_rxd  (1'b1),
        .uart_rtl_0_txd  ()
    );

    always #(CLK_PERIOD / 2) clk_100MHz = ~clk_100MHz;

    always @(gpio_rtl_0_tri_o)
        $display("[%0t ns] LED = %b", $time, gpio_rtl_0_tri_o);

    initial begin
        A[ 0]=1; A[ 1]=2; A[ 2]=3; A[ 3]=4; A[ 4]=5; A[ 5]=6; A[ 6]=7; A[ 7]=8; A[ 8]=9; A[ 9]=1;
        A[10]=3; A[11]=1; A[12]=4; A[13]=1; A[14]=5; A[15]=9; A[16]=2; A[17]=6; A[18]=5; A[19]=3;
        A[20]=2; A[21]=7; A[22]=1; A[23]=8; A[24]=2; A[25]=8; A[26]=1; A[27]=8; A[28]=2; A[29]=8;
        A[30]=1; A[31]=4; A[32]=1; A[33]=4; A[34]=2; A[35]=1; A[36]=3; A[37]=5; A[38]=6; A[39]=2;
        A[40]=5; A[41]=7; A[42]=7; A[43]=2; A[44]=1; A[45]=5; A[46]=6; A[47]=6; A[48]=4; A[49]=9;
        A[50]=9; A[51]=8; A[52]=7; A[53]=6; A[54]=5; A[55]=4; A[56]=3; A[57]=2; A[58]=1; A[59]=9;
        A[60]=1; A[61]=1; A[62]=2; A[63]=3; A[64]=5; A[65]=8; A[66]=1; A[67]=3; A[68]=2; A[69]=1;
        A[70]=6; A[71]=2; A[72]=8; A[73]=3; A[74]=1; A[75]=8; A[76]=5; A[77]=3; A[78]=7; A[79]=1;
        A[80]=4; A[81]=6; A[82]=6; A[83]=9; A[84]=2; A[85]=2; A[86]=9; A[87]=7; A[88]=1; A[89]=3;
        A[90]=8; A[91]=3; A[92]=5; A[93]=9; A[94]=7; A[95]=9; A[96]=3; A[97]=2; A[98]=3; A[99]=8;
        for (i = 0; i < N; i = i + 1)
            for (j = 0; j < N; j = j + 1)
                B[i * N + j] = (i + j) % N + 1;
        for (i = 0; i < N; i = i + 1)
            for (j = 0; j < N; j = j + 1) begin
                R[i * N + j] = B[i * N + j];
                for (k = 0; k < N; k = k + 1)
                    R[i * N + j] = R[i * N + j] + A[i * N + k] * A[k * N + j];
            end
    end

    task run_mode(input m, output realtime t);
        begin
            wait (value == 15'h0001 && mode == m);
            t_start = $realtime;
            $display("[%0t ns] START (%s)", $time, m ? "accelerator" : "software");
            wait (value == 15'h0002 && mode == m);
            t = $realtime - t_start;
            $display("[%0t ns] DONE  (%s): %0.0f ns = %0d clock cycles",
                     $time, m ? "accelerator" : "software", t, $rtoi(t / CLK_PERIOD));
            errors = 0;
            wait (value != 15'h0002);
            for (k = 0; k < N * N; k = k + 1) begin
                if (value != R[k]) begin
                    $display("  MISMATCH C[%0d][%0d] = %0d, expected %0d", k / N, k % N, value, R[k]);
                    errors = errors + 1;
                end
                wait (value == 0);
                if (k < N * N - 1)
                    wait (value != 0);
            end
            $display("[%0t ns] %s: %0d elements checked, %0d errors",
                     $time, m ? "accelerator" : "software", N * N, errors);
        end
    endtask

    initial begin
        $timeformat(-9, 0, "", 0);
        #(20 * CLK_PERIOD);
        reset_rtl_0 = 1'b0;

        sw0 = 1'b0;
        run_mode(1'b0, t_sw);

        sw0 = 1'b1;
        $display("[%0t ns] SW0 -> 1", $time);
        run_mode(1'b1, t_hw);

        $display("Software:    %0.0f ns (%0d cycles)", t_sw, $rtoi(t_sw / CLK_PERIOD));
        $display("Accelerator: %0.0f ns (%0d cycles)", t_hw, $rtoi(t_hw / CLK_PERIOD));
        $display("Speedup:     %0.2f", t_sw / t_hw);

        #(100 * CLK_PERIOD);
        $finish;
    end

endmodule
