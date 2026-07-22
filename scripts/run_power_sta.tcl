if {![info exists ::env(RUN_DIR)]} {
    error "RUN_DIR is required, for example runs/RUN_2026-07-22_12-00-00"
}
if {![info exists ::env(PDK_ROOT)]} {
    error "PDK_ROOT is required"
}
if {![info exists ::env(VCD_FILE)]} {
    error "VCD_FILE is required"
}

set run_dir $::env(RUN_DIR)
set pdk_root $::env(PDK_ROOT)
set vcd_file $::env(VCD_FILE)
set corner_lib "$pdk_root/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"

read_db "$run_dir/final/odb/alu_8bit.odb"
read_liberty $corner_lib
read_sdc "$run_dir/final/sdc/alu_8bit.sdc"
read_spef "$run_dir/final/spef/nom/alu_8bit.nom.spef"

# The scope matches tb_alu_8bit_gl.sv. This produces regression-activity
# power, not a representative CPU workload estimate.
read_power_activities -scope tb_alu_8bit_gl/dut -vcd $vcd_file
report_power -digits 6
