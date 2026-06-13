// tb_popcount.sv
// Exhaustive testbench — tests all 65536 possible 16-bit inputs
// Reference: $countones() built-in
// Run with:
//   iverilog -g2012 -o sim/tb_popcount tb/tb_popcount.sv rtl/popcount.sv
//   vvp sim/tb_popcount

`timescale 1ns/1ps

module tb_popcount;

    // ── DUT signals ────────────────────────────────────────────────────────
    logic [15:0] bitmap_i;
    logic [4:0]  count_o;

    // ── Instantiate DUT ────────────────────────────────────────────────────
    popcount dut (
        .bitmap_i (bitmap_i),
        .count_o  (count_o)
    );

    // ── Test variables ─────────────────────────────────────────────────────
    int unsigned pass_count = 0;
    int unsigned fail_count = 0;
    logic [4:0]  expected;

    // ── Test logic ─────────────────────────────────────────────────────────
    initial begin
        $display("========================================");
        $display(" Popcount Exhaustive Test");
        $display("========================================");

        // Test all 65536 possible inputs
        for (int i = 0; i < 65536; i++) begin
            bitmap_i = i[15:0];
            #10;                              // wait for combinational logic to settle

            expected = $countones(bitmap_i);  // built-in reference

            if (count_o === expected) begin
                pass_count++;
            end else begin
                fail_count++;
                $display("FAIL: bitmap=%b  expected=%0d  got=%0d",
                          bitmap_i, expected, count_o);
            end
        end

        // ── Edge case callouts (logged separately for clarity) ─────────────
        $display("\n-- Edge cases --");

        // All zeros
        bitmap_i = 16'h0000; #10;
        $display("All zeros  : count = %0d (expect 0) %s",
                  count_o, (count_o == 0) ? "PASS" : "FAIL");

        // All ones
        bitmap_i = 16'hFFFF; #10;
        $display("All ones   : count = %0d (expect 16) %s",
                  count_o, (count_o == 16) ? "PASS" : "FAIL");

        // Single bit at position 0
        bitmap_i = 16'h0001; #10;
        $display("Bit 0 only : count = %0d (expect 1)  %s",
                  count_o, (count_o == 1) ? "PASS" : "FAIL");

        // Single bit at position 15
        bitmap_i = 16'h8000; #10;
        $display("Bit 15 only: count = %0d (expect 1)  %s",
                  count_o, (count_o == 1) ? "PASS" : "FAIL");

        // ── Summary ────────────────────────────────────────────────────────
        $display("\n========================================");
        $display(" PASSED: %0d / 65536", pass_count);
        if (fail_count > 0)
            $display(" FAILED: %0d  ← DO NOT PROCEED", fail_count);
        else
            $display(" All tests passed. Popcount verified.");
        $display("========================================");

        $finish;
    end

    // ── Waveform dump (open in GTKWave if you need to debug a failure) ──────
    initial begin
        $dumpfile("sim/tb_popcount.vcd");
        $dumpvars(0, tb_popcount);
    end

endmodule
