set lab4 [file normalize [file dirname [info script]]]
set ip_repo [file join $lab4 hls matmul solution4_axi impl ip]

create_project lab04 [file join $lab4 lab04] -part xc7a100tcsg324-1 -force
set_property target_language Verilog [current_project]
set_property ip_repo_paths $ip_repo [current_project]
update_ip_catalog

create_bd_design design_1

create_bd_port -dir I -type clk clk_100MHz
set_property CONFIG.FREQ_HZ 100000000 [get_bd_ports clk_100MHz]
create_bd_port -dir I -type rst reset_rtl_0
set_property CONFIG.POLARITY ACTIVE_HIGH [get_bd_ports reset_rtl_0]

set clk [create_bd_cell -type ip -vlnv xilinx.com:ip:clk_wiz:6.0 clk_wiz_1]
set_property -dict [list CONFIG.PRIM_SOURCE {Single_ended_clock_capable_pin} CONFIG.CLKOUT1_REQUESTED_OUT_FREQ {100.000}] $clk
connect_bd_net [get_bd_ports clk_100MHz] [get_bd_pins clk_wiz_1/clk_in1]
connect_bd_net [get_bd_ports reset_rtl_0] [get_bd_pins clk_wiz_1/reset]

create_bd_cell -type ip -vlnv xilinx.com:ip:microblaze:11.0 microblaze_0
apply_bd_automation -rule xilinx.com:bd_rule:microblaze -config { axi_intc {0} axi_periph {Enabled} cache {None} clk {/clk_wiz_1/clk_out1 (100 MHz)} debug_module {None} ecc {None} local_mem {16KB} preset {None}} [get_bd_cells microblaze_0]

if {[llength [get_bd_nets -quiet -of_objects [get_bd_pins rst_clk_wiz_1_100M/ext_reset_in]]] == 0} {
    connect_bd_net [get_bd_ports reset_rtl_0] [get_bd_pins rst_clk_wiz_1_100M/ext_reset_in]
}
if {[llength [get_bd_nets -quiet -of_objects [get_bd_pins rst_clk_wiz_1_100M/dcm_locked]]] == 0} {
    connect_bd_net [get_bd_pins clk_wiz_1/locked] [get_bd_pins rst_clk_wiz_1_100M/dcm_locked]
}

set gpio [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio:2.0 axi_gpio_0]
set_property -dict [list CONFIG.C_GPIO_WIDTH {16} CONFIG.C_ALL_OUTPUTS {1} CONFIG.C_IS_DUAL {1} CONFIG.C_GPIO2_WIDTH {1} CONFIG.C_ALL_INPUTS_2 {1}] $gpio
create_bd_intf_port -mode Master -vlnv xilinx.com:interface:gpio_rtl:1.0 gpio_rtl_0
create_bd_intf_port -mode Master -vlnv xilinx.com:interface:gpio_rtl:1.0 gpio_rtl_1
connect_bd_intf_net [get_bd_intf_ports gpio_rtl_0] [get_bd_intf_pins axi_gpio_0/GPIO]
connect_bd_intf_net [get_bd_intf_ports gpio_rtl_1] [get_bd_intf_pins axi_gpio_0/GPIO2]

create_bd_cell -type ip -vlnv xilinx.com:hls:matmul:1.0 matmul_0

set uart [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_uartlite:2.0 axi_uartlite_0]
set_property -dict [list CONFIG.C_BAUDRATE {115200}] $uart
create_bd_intf_port -mode Master -vlnv xilinx.com:interface:uart_rtl:1.0 uart_rtl_0
connect_bd_intf_net [get_bd_intf_ports uart_rtl_0] [get_bd_intf_pins axi_uartlite_0/UART]

apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { Clk_master {/clk_wiz_1/clk_out1 (100 MHz)} Clk_slave {Auto} Clk_xbar {Auto} Master {/microblaze_0 (Periph)} Slave {/axi_gpio_0/S_AXI} intc_ip {Auto} master_apm {0}} [get_bd_intf_pins axi_gpio_0/S_AXI]
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { Clk_master {/clk_wiz_1/clk_out1 (100 MHz)} Clk_slave {Auto} Clk_xbar {Auto} Master {/microblaze_0 (Periph)} Slave {/matmul_0/s_axi_CTRL} intc_ip {Auto} master_apm {0}} [get_bd_intf_pins matmul_0/s_axi_CTRL]
apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { Clk_master {/clk_wiz_1/clk_out1 (100 MHz)} Clk_slave {Auto} Clk_xbar {Auto} Master {/microblaze_0 (Periph)} Slave {/axi_uartlite_0/S_AXI} intc_ip {Auto} master_apm {0}} [get_bd_intf_pins axi_uartlite_0/S_AXI]

assign_bd_address
regenerate_bd_layout
validate_bd_design
save_bd_design

set bd [get_files design_1.bd]
generate_target all $bd
make_wrapper -files $bd -top
add_files -norecurse [file join $lab4 lab04 lab04.srcs sources_1 bd design_1 hdl design_1_wrapper.v]
set_property top design_1_wrapper [current_fileset]

add_files -fileset constrs_1 -norecurse [file join $lab4 nexys_a7.xdc]
add_files -fileset sim_1 -norecurse [file join $lab4 sim lab4_tb.v]
set_property top lab4_tb [get_filesets sim_1]
set_property -name {xsim.simulate.runtime} -value {all} -objects [get_filesets sim_1]
set_property -name {xsim.simulate.log_all_signals} -value {true} -objects [get_filesets sim_1]

file mkdir [file join $lab4 lab04 lab04.sdk]
write_hwdef -force -file [file join $lab4 lab04 lab04.sdk design_1_wrapper.hdf]
foreach seg [get_bd_addr_segs -of_objects [get_bd_addr_spaces microblaze_0/Data]] {
    puts "ADDR [get_property NAME $seg] [get_property OFFSET $seg] [get_property RANGE $seg]"
}
close_project
