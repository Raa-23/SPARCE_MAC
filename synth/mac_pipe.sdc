# mac_pipe.sdc
# Synthesis constraints for mac_pipe
# Used by abc inside Yosys and by OpenSTA if you run post-synthesis STA
#
# Edit CLK_PERIOD_NS to match the target you want to verify.
# For the three-run sweep this is handled by synth_all.tcl directly.
# Use this file for standalone OpenSTA runs.

set CLK_PERIOD_NS 10

# ── Clock ─────────────────────────────────────────────────────────────────────
create_clock -name clk -period $CLK_PERIOD_NS [get_ports clk]

# Modest uncertainty — no CTS at this stage
set_clock_uncertainty 0.2 [get_clocks clk]

# ── Input delays (assume inputs arrive 20% into cycle after launch FF) ────────
set_input_delay  [expr {$CLK_PERIOD_NS * 0.2}] -clock clk \
    [get_ports {bitmap_i act_offset_i load_i rst_n}]

# ── Output delays (outputs must be stable 20% before capture edge) ────────────
set_output_delay [expr {$CLK_PERIOD_NS * 0.2}] -clock clk \
    [get_ports {result_o done_o}]

# ── Drive / load assumptions ──────────────────────────────────────────────────
# Drive inputs with a standard x4 buffer (reasonable for inter-block signals)
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_4 \
    [get_ports {bitmap_i act_offset_i load_i}]

# Load outputs with a fanout-of-4 equivalent
set_load 0.05 [get_ports {result_o done_o}]
