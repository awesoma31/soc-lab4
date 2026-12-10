set lab4 [file normalize [file dirname [info script]]]
set sdk [file join $lab4 lab04 lab04.sdk]
open_project [file join $lab4 lab04 lab04.xpr]

set elf_hw [file join $sdk lab4 Debug lab4.elf]
set elf_sim [file join $sdk lab4_sim Debug lab4_sim.elf]
set elf_uart [file join $sdk lab4_uart Debug lab4_uart.elf]
if {[llength [get_files -quiet -of_objects [get_filesets sources_1] lab4.elf]] == 0} {
    add_files -fileset sources_1 -norecurse $elf_hw
}
if {[llength [get_files -quiet -of_objects [get_filesets sim_1] lab4_sim.elf]] == 0} {
    add_files -fileset sim_1 -norecurse $elf_sim
}
set f [get_files -of_objects [get_filesets sources_1] lab4.elf]
set_property SCOPED_TO_REF design_1 $f
set_property SCOPED_TO_CELLS microblaze_0 $f
set_property USED_IN_SIMULATION 0 $f
set f [get_files -of_objects [get_filesets sim_1] lab4_sim.elf]
set_property SCOPED_TO_REF design_1 $f
set_property SCOPED_TO_CELLS microblaze_0 $f
set_property USED_IN_IMPLEMENTATION 0 $f

if {[lindex $argv 0] eq "sim"} {
    launch_simulation -simset sim_1 -mode behavioral
    close_sim
} else {
    reset_run synth_1
    launch_runs impl_1 -to_step write_bitstream -jobs 4
    wait_on_run impl_1
    open_run impl_1
    report_timing_summary -file [file join $lab4 timing.rpt]
    report_utilization -file [file join $lab4 utilization.rpt]
    report_utilization -hierarchical -file [file join $lab4 utilization_hier.rpt]
    set bit [file join $lab4 lab04 lab04.runs impl_1 design_1_wrapper.bit]
    set mmi [file join $lab4 lab04 lab04.runs impl_1 design_1_wrapper.mmi]
    write_mem_info -force $mmi
    file copy -force $bit [file join $lab4 lab4_leds.bit]
    exec cmd /c [file nativename C:/Xilinx/Vivado/2019.1/bin/updatemem.bat] -force -meminfo $mmi -data $elf_uart \
        -proc design_1_i/microblaze_0 -bit $bit -out [file join $lab4 lab4_uart.bit]
}
close_project
