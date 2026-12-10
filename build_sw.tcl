set lab4 [file normalize [file dirname [info script]]]
set ws [file join $lab4 lab04 lab04.sdk]

setws $ws
if {[catch {openhw [file join $ws hw0 system.hdf]}]} {
    createhw -name hw0 -hwspec [file join $ws design_1_wrapper.hdf]
} else {
    updatehw -hw hw0 -newhwspec [file join $ws design_1_wrapper.hdf]
}
if {![file exists [file join $ws bsp0]]} {
    createbsp -name bsp0 -hwproject hw0 -proc microblaze_0 -os standalone
}
configbsp -bsp bsp0 stdin axi_uartlite_0
configbsp -bsp bsp0 stdout axi_uartlite_0
regenbsp -bsp bsp0

foreach {app src} {lab4 src lab4_sim src lab4_uart src_uart} {
    if {![file exists [file join $ws $app]]} {
        createapp -name $app -hwproject hw0 -bsp bsp0 -proc microblaze_0 -os standalone -lang C -app {Empty Application}
    }
    file copy -force [file join $lab4 $src main.c] [file join $ws $app src main.c]
}
catch {configapp -app lab4_sim define-compiler-symbols SIMULATION}
projects -clean
projects -build
