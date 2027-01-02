# quick mapped timing without observation outputs: dir, tag, params
D=$1; T=$2; P=$3; shift 3; mkdir -p /tmp/q/$T; cd /tmp/q/$T; yosys -q -p "read_verilog -sv $D/dir_l1.sv $D/dir_bank.sv $D/mesi_directory.sv; chparam -set PORTS $P -set AW 5 -set DW 8 -set SETS 4 -set LINE_WORDS 2 -set MEM_CYCLES 0 $* mesi_directory; hierarchy -top mesi_directory; rename -top mesi_directory; proc; flatten; delete -output o:ev_*; opt_clean -purge; synth -flatten -top mesi_directory -noabc; dfflibmap -liberty /opt/pdk/typ.lib; abc -D 1000 -liberty /opt/pdk/typ.lib; rename -top mesi_directory; opt_clean -purge; tee -o stat.txt stat -liberty /opt/pdk/typ.lib; write_verilog -noattr -noexpr -nohex -nodec net.v" > log 2>&1; cat > s.tcl <<EOT
read_lef /opt/pdk/NangateOpenCellLibrary.tech.lef
read_lef /opt/pdk/NangateOpenCellLibrary.macro.mod.lef
read_liberty /opt/pdk/typ.lib
read_verilog net.v
link_design mesi_directory
create_clock -name sys -period 1.2 [get_ports clk]
set_input_delay 0.24 -clock sys [all_inputs -no_clocks]
set_output_delay 0.24 -clock sys [all_outputs]
report_checks -path_delay max -digits 3 -format full
EOT
/opt/or/usr/bin/openroad -no_splash -exit s.tcl > sta.txt 2>&1 || true
echo "$T area $(grep 'Chip area' stat.txt | awk '{print $NF}' | tail -n 1) slack $(grep slack sta.txt | awk '{print $1}')"; tail -n 3 log | cut -c1-200
