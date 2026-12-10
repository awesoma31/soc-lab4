cd [file dirname [file normalize [info script]]]
open_project -reset matmul
set_top matmul
add_files matmul.c
add_files -tb matmul_tb.c

open_solution -reset "solution4_axi"
set_part {xc7a100tcsg324-1} -tool vivado
create_clock -period 10 -name default
set_directive_pipeline "matmul/col"
set_directive_array_partition -type complete -dim 0 "matmul" A
set_directive_interface -mode s_axilite -bundle CTRL "matmul" A
set_directive_interface -mode s_axilite -bundle CTRL "matmul" B
set_directive_interface -mode s_axilite -bundle CTRL "matmul" C
set_directive_interface -mode s_axilite -bundle CTRL "matmul"
csim_design
csynth_design
cosim_design -rtl verilog -tool xsim
catch { export_design -format ip_catalog }

exit
