set acc /lab4_tb/dev/design_1_i/matmul_0/inst
add_wave_divider {board}
add_wave /lab4_tb/clk_100MHz /lab4_tb/reset_rtl_0 /lab4_tb/sw0
add_wave -radix hex /lab4_tb/gpio_rtl_0_tri_o
add_wave /lab4_tb/mode
add_wave -radix unsigned /lab4_tb/value
add_wave_divider {accelerator}
add_wave $acc/ap_start $acc/ap_done $acc/ap_idle
add_wave -radix hex $acc/s_axi_CTRL_AWADDR $acc/s_axi_CTRL_AWVALID $acc/s_axi_CTRL_WDATA $acc/s_axi_CTRL_WVALID
add_wave -radix hex $acc/s_axi_CTRL_ARADDR $acc/s_axi_CTRL_ARVALID $acc/s_axi_CTRL_RDATA $acc/s_axi_CTRL_RVALID
add_wave_divider {timing}
add_wave /lab4_tb/t_start /lab4_tb/t_sw /lab4_tb/t_hw
