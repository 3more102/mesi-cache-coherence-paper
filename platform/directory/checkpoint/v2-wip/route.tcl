# Placement, clock tree, routing, extraction and post-route timing.
# Environment: PDK (platform files), NET, TOP, PERIOD (ns), UTIL (%), OUT.
proc env {n} { return $::env($n) }
set pdk [env PDK]
set ::env(TAP_CELL_NAME) TAPCELL_X1
read_lef $pdk/NangateOpenCellLibrary.tech.lef
read_lef $pdk/NangateOpenCellLibrary.macro.mod.lef
read_liberty $pdk/typ.lib
read_verilog [env NET]
link_design [env TOP]
create_clock -name sys -period [env PERIOD] [get_ports clk]
set budget [expr [env PERIOD] * 0.2]
set_input_delay $budget -clock sys [all_inputs -no_clocks]
set_output_delay $budget -clock sys [all_outputs]
set_load 3.898 [all_outputs]
set_driving_cell -lib_cell BUF_X4 [all_inputs]
set_dont_use {TAPCELL_X1 FILLCELL_X1 AOI211_X1 OAI211_X1}
initialize_floorplan -utilization [env UTIL] -aspect_ratio 1 -core_space 2 \
  -site FreePDK45_38x28_10R_NP_162NW_34O
source $pdk/make_tracks.tcl
source $pdk/tapcell.tcl
source $pdk/global_connect.tcl
source $pdk/grid_strategy-M1-M4-M7.tcl
pdngen
source $pdk/setRC.tcl
set_routing_layers -signal metal2-metal10 -clock metal4-metal10
set_global_routing_layer_adjustment metal2-metal3 0.5
set_global_routing_layer_adjustment metal4-metal10 0.25
place_pins -hor_layers metal5 -ver_layers metal6
global_placement -timing_driven -density [expr [env UTIL] / 100.0 + 0.10]
estimate_parasitics -placement
repair_design
repair_tie_fanout -separation 0 LOGIC0_X1/Z
repair_tie_fanout -separation 0 LOGIC1_X1/Z
detailed_placement
set_propagated_clock [all_clocks]
clock_tree_synthesis -root_buf BUF_X4 -buf_list BUF_X4 -sink_clustering_enable
estimate_parasitics -placement
repair_clock_nets
detailed_placement
estimate_parasitics -placement
repair_timing -setup -skip_last_gasp
repair_timing -hold
detailed_placement
check_placement
global_route -guide_file [env OUT]/route.guide -allow_congestion
detailed_route -output_drc [env OUT]/drc.rpt -droute_end_iter 40 -verbose 1
filler_placement {FILLCELL_X1 FILLCELL_X2 FILLCELL_X4 FILLCELL_X8 FILLCELL_X16 FILLCELL_X32}
global_connect
define_process_corner -ext_model_index 0 X
extract_parasitics -ext_model_file $pdk/rcx_patterns.rules
write_spef [env OUT]/final.spef
read_spef [env OUT]/final.spef
write_def [env OUT]/final.def
write_verilog [env OUT]/final.v
puts "RESULT setup_wns [sta::worst_slack_cmd max]"
puts "RESULT hold_wns [sta::worst_slack_cmd min]"
report_checks -path_delay max -digits 4
report_checks -path_delay min -digits 4
report_worst_slack -max -digits 4
report_worst_slack -min -digits 4
report_design_area
report_clock_skew
set_power_activity -global -activity 0.1 -duty 0.5
report_power -digits 6
puts "RESULT vias_wires done"
exit
