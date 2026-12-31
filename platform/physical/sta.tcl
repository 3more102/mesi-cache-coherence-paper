read_liberty $::env(LIB)
read_verilog net.v
link_design $::env(TOP)
create_clock -name sys -period 10 [get_ports clk]
if {$::env(TOP) eq "sharing_monitor"} {set ins {rst valid line* word* writer* store ownership victims* waited* traffic*}} elseif {$::env(TOP) eq "adaptive_bridge"} {set ins {rst req_valid* req_addr* req_data* req_write*}} else {set ins {rst req_valid* req_addr* req_data* req_write* stall extra_delay*}}
set_input_delay 1 -clock sys [get_ports $ins]
set_output_delay 1 -clock sys [all_outputs]
set_load 0.01 [all_outputs]
report_checks -path_delay max -digits 4
report_checks -path_delay min -digits 4
set_power_activity -global -activity 0.1 -duty 0.5
report_power -digits 6
exit
