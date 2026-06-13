# synth_all.tcl
# Synthesises popcount, decoder, and mac_pipe against SKY130A
# mac_pipe: sram_model is blackboxed (uses $readmemh, not synthesisable)
#
# Run from sparse_mac/ root:
#   yosys -c synth/synth_all.tcl 2>&1 | tee synth/synth_all.log
#
# Outputs written to synth/results/<module>/<period>/

set PDK_ROOT /home/rahulinux/pdks
set LIB $PDK_ROOT/share/pdk/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib

# ── helper ────────────────────────────────────────────────────────────────────
proc synth_module {top src_files lib outdir} {
    file mkdir $outdir
    yosys design -reset
    foreach f $src_files { yosys read_verilog -sv $f }
    yosys synth -top $top
    yosys dfflibmap -liberty $lib
    yosys abc -liberty $lib
    yosys clean
    yosys stat -liberty $lib
    yosys write_verilog  $outdir/${top}_netlist.v
    yosys write_json     $outdir/${top}_synth.json
    puts ">>> DONE: $top → $outdir"
}

# ── 1. popcount (combinational, no clock needed) ──────────────────────────────
#synth_module popcount \
    {rtl/popcount.sv} \
    $LIB \
    synth/results/popcount

# ── 2. decoder (instantiates popcount + priority_enc) ────────────────────────
#synth_module decoder \
    {rtl/popcount.sv rtl/priority_enc.sv rtl/decoder.sv} \
    $LIB \
    synth/results/decoder

# ── 3. mac_pipe at three clock periods (20 ns / 10 ns / 5 ns) ────────────────
# sram_model is blackboxed: Yosys sees only its port declarations
set SRAM_BB {
    (* blackbox *)
    module sram_model #(parameter DEPTH=1024, parameter WIDTH=16, parameter MEM_FILE="")
        (input clk, input read_en, input [9:0] addr, output reg [15:0] data_o);
    endmodule
}

foreach period {20 10 5} {
    set outdir synth/results/mac_pipe/clk${period}ns
    file mkdir $outdir

    yosys design -reset

    # Blackbox SRAM by injecting a stub before reading the real RTL
    set tmpbb /tmp/sram_bb_${period}.v
    set fh [open $tmpbb w]
    puts $fh $SRAM_BB
    close $fh

    yosys read_verilog $tmpbb
    yosys read_verilog -sv rtl/popcount.sv
    yosys read_verilog -sv rtl/priority_enc.sv
    yosys read_verilog -sv rtl/decoder.sv
    yosys read_verilog -sv rtl/mac_pipe.sv

    # Tell Yosys not to descend into sram_model
    yosys hierarchy -check -top mac_pipe

    # Synthesis with timing target hint via abc
    yosys synth -top mac_pipe
    yosys dfflibmap -liberty $LIB
    # Pass clock period (ps) to abc for delay-driven mapping
    set period_ps [expr {$period * 1000}]
    yosys abc -liberty $LIB -D $period_ps
    yosys clean
    yosys stat -liberty $LIB
    yosys write_verilog  $outdir/mac_pipe_netlist.v
    yosys write_json     $outdir/mac_pipe_synth.json
    puts ">>> DONE: mac_pipe @ ${period}ns → $outdir"
}

puts "\n=========================================="
puts " All synthesis runs complete."
puts " Logs in synth/synth_all.log"
puts " Netlists in synth/results/"
puts "=========================================="
