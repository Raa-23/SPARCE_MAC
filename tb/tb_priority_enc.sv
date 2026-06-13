// tb_priority_enc.sv
// Directed testbench — tests edge cases and known patterns
// Reference: a function inside the testbench that finds lowest set bit position
// Run with:
//   iverilog -g2012 -o sim/tb_priority_enc tb/tb_priority_enc.sv rtl/priority_enc.sv
//   vvp sim/tb_priority_enc

`timescale 1ns/1ps

module tb_priority_enc;

    // ── DUT signals ────────────────────────────────────────────────────────
    logic [15:0] bitmap_i;
    logic [3:0]  pos_o;
    logic        valid_o;

    // ── Instantiate DUT ────────────────────────────────────────────────────
    priority_enc dut (
        .bitmap_i (bitmap_i),
        .pos_o    (pos_o),
        .valid_o  (valid_o)
    );

    // ── Reference function ─────────────────────────────────────────────────
    function [3:0] ref_lowest_bit_pos;
        input [15:0] bmap;
        integer i;
        begin
            ref_lowest_bit_pos = 4'd0;
            for (i = 0; i < 16; i = i + 1) begin
                if (bmap[i]) begin
                    ref_lowest_bit_pos = i[3:0];
                    i = 16; // exit loop
                end
            end
        end
    endfunction

    // ── Test variables ─────────────────────────────────────────────────────
    integer      pass_count;
    integer      fail_count;
    integer      i;
    integer      sweep_pass;
    integer      sweep_fail;
    logic [15:0] single;

    // ── Task: apply one test and check ─────────────────────────────────────
    task check;
        input [15:0]  bmap;
        input [3:0]   e_pos;
        input         e_valid;
        input [127:0] label;
        begin
            bitmap_i = bmap;
            #10;
            if (pos_o === e_pos && valid_o === e_valid) begin
                pass_count = pass_count + 1;
                $display("PASS: bitmap=%b  pos=%0d  valid=%b  [%0s]",
                          bmap, pos_o, valid_o, label);
            end else begin
                fail_count = fail_count + 1;
                $display("FAIL: bitmap=%b  expected pos=%0d valid=%b  got pos=%0d valid=%b  [%0s]",
                          bmap, e_pos, e_valid, pos_o, valid_o, label);
            end
        end
    endtask

    // ── Main test sequence ─────────────────────────────────────────────────
    initial begin
        pass_count = 0;
        fail_count = 0;

        $display("========================================");
        $display(" Priority Encoder Directed Tests");
        $display("========================================\n");

        // -- Edge case: all zeros
        check(16'h0000, 4'd0, 1'b0, "All zeros");

        // -- Edge case: all ones
        check(16'hFFFF, 4'd0, 1'b1, "All ones");

        // -- Each single bit position
        for (i = 0; i < 16; i = i + 1) begin
            single = (16'b1 << i);
            check(single, i[3:0], 1'b1, "Single bit");
        end

        // -- Multi-bit patterns
        check(16'b0000_0000_0000_0110, 4'd1, 1'b1, "Bits 1,2 expect pos 1");
        check(16'b0000_0000_1000_0100, 4'd2, 1'b1, "Bits 2,7 expect pos 2");
        check(16'b1010_0000_0000_0000, 4'd13, 1'b1, "Bits 13,15 expect pos 13");
        check(16'b1111_0000_0000_0000, 4'd12, 1'b1, "Bits 12-15 expect pos 12");

        // -- Sweep: all non-zero inputs
        $display("\n-- Sweep test (all non-zero inputs) --");
        sweep_pass = 0;
        sweep_fail = 0;

        for (i = 1; i < 65536; i = i + 1) begin
            bitmap_i = i[15:0];
            #10;
            if (pos_o === ref_lowest_bit_pos(bitmap_i) && valid_o === 1'b1) begin
                sweep_pass = sweep_pass + 1;
            end else begin
                sweep_fail = sweep_fail + 1;
                $display("FAIL sweep: bitmap=%b  expected=%0d  got=%0d  valid=%b",
                          bitmap_i, ref_lowest_bit_pos(bitmap_i), pos_o, valid_o);
            end
        end
        $display("Sweep: %0d passed, %0d failed", sweep_pass, sweep_fail);
        pass_count = pass_count + sweep_pass;
        fail_count = fail_count + sweep_fail;

        // ── Summary ────────────────────────────────────────────────────────
        $display("\n========================================");
        $display(" PASSED: %0d", pass_count);
        if (fail_count > 0)
            $display(" FAILED: %0d  <- DO NOT PROCEED", fail_count);
        else
            $display(" All tests passed. Priority encoder verified.");
        $display("========================================");

        $finish;
    end

    initial begin
        $dumpfile("sim/tb_priority_enc.vcd");
        $dumpvars(0, tb_priority_enc);
    end

endmodule

