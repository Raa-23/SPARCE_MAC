# synth_popcount.tcl
# Synthesise popcount.sv using Yosys + SKY130A standard cells
# Run from sparse_mac/ with:
#   yosys -c synth/synth_popcount.tcl

set PDK_ROOT /home/rahulinux/pdks
set LIB_PATH $PDK_ROOT/share/pdk/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib

# Load RTL
yosys read_verilog -sv ../rtl/popcount.sv

# Synthesise
yosys synth -top popcount

# Map to SKY130A cells
yosys dfflibmap -liberty $LIB_PATH
yosys abc -liberty $LIB_PATH

# Clean up
yosys clean

# Reports
yosys stat -liberty $LIB_PATH

# Write outputs
yosys write_verilog ./popcount_netlist.v
yosys write_json    ./popcount_synth.json
