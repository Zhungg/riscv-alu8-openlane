current_design alu_8bit

create_clock -name clk -period 7.000 [get_ports clk]
set_clock_transition 0.150 [get_clocks clk]
set_clock_uncertainty 0.250 [get_clocks clk]
set_propagated_clock [get_clocks clk]

# Functional-mode assumptions:
# - scan_en is a test-enable override and is held low in functional mode.
# - rst_n deassertion is synchronized outside this block.
set_case_analysis 0 [get_ports scan_en]
set_false_path -from [get_ports rst_n]

set_input_delay 1.400 -clock [get_clocks clk] [get_ports {
    a[0] a[1] a[2] a[3] a[4] a[5] a[6] a[7]
    b[0] b[1] b[2] b[3] b[4] b[5] b[6] b[7]
    alucontrol[0] alucontrol[1] alucontrol[2] alucontrol[3]
    en
}]

set_output_delay 1.400 -clock [get_clocks clk] [get_ports {
    result[0] result[1] result[2] result[3]
    result[4] result[5] result[6] result[7]
}]

set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin Y [get_ports {
    a[0] a[1] a[2] a[3] a[4] a[5] a[6] a[7]
    b[0] b[1] b[2] b[3] b[4] b[5] b[6] b[7]
    alucontrol[0] alucontrol[1] alucontrol[2] alucontrol[3]
    en
}]

set_load -pin_load 0.0334 [get_ports {
    result[0] result[1] result[2] result[3]
    result[4] result[5] result[6] result[7]
}]

set_max_transition 0.750 [current_design]
set_max_capacitance 0.200 [current_design]
set_max_fanout 10 [current_design]
