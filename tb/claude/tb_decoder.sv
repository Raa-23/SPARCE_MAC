// tb_decoder.sv
// Sequential testbench for decoder
// Run with:
//   iverilog -g2012 -o sim/tb_decoder tb/tb_decoder.sv rtl/decoder.sv rtl/popcount.sv rtl/priority_enc.sv
//   vvp sim/tb_decoder

`timescale 1ns/1ps

module tb_decoder;

    // ── DUT signals ────────────────────────────────────────────────────────
    logic        clk;
    logic        rst_n;
    logic        load_i;
    logic [15:0] bitmap_i;
    logic        consume_i;
    logic [3:0]  addr_o;
    logic        valid_o;
    logic        done_o;
    logic [4:0]  count_o;

    // ── Instantiate DUT ────────────────────────────────────────────────────
    decoder dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .load_i    (load_i),
        .bitmap_i  (bitmap_i),
        .consume_i (consume_i),
        .addr_o    (addr_o),
        .valid_o   (valid_o),
        .done_o    (done_o),
        .count_o   (count_o)
    );

    
//decoder_assertions decoder_chk (
  //  .clk        (clk),
    //.rst_n      (rst_n),
//    .load_i     (load_i),
  //  .addr_o     (addr_o),
  //  .valid_o    (valid_o),
 //   .done_o     (done_o)
//); 


    // ── Clock ──────────────────────────────────────────────────────────────
    initial clk = 0;
    always #5 clk = ~clk;

    // ── Shared arrays at module level (iverilog limitation) ────────────────
    reg [3:0]  exp_seq[0:15];
    reg [3:0]  got_seq[0:15];
    integer    exp_len;
    integer    got_len;

    // ── Test counters ──────────────────────────────────────────────────────
    integer pass_count;
    integer fail_count;
    integer i, j;
    logic   ok;

    // ── Reference task: compute expected address sequence from bitmap ──────
    task ref_decode;
        input [15:0] bmap;
        integer k;
        begin
            exp_len = 0;
            for (k = 0; k < 16; k = k + 1) begin
                if (bmap[k]) begin
                    exp_seq[exp_len] = k[3:0];
                    exp_len = exp_len + 1;
                end
            end
        end
    endtask

    // ── Reset task ─────────────────────────────────────────────────────────
    task apply_reset;
        begin
            rst_n     = 0;
            load_i    = 0;
            consume_i = 0;
            bitmap_i  = 0;
            @(posedge clk); #1;
            @(posedge clk); #1;
            rst_n = 1;
            @(posedge clk); #1;
        end
    endtask

    // ── Run decode task: load bitmap, collect address sequence ─────────────
    task run_decode;
        input [15:0] bmap;
        integer k;
        begin
            got_len = 0;

            @(posedge clk); #1;
            load_i   = 1;
            bitmap_i = bmap;
            @(posedge clk); #1;
            load_i = 0;

            // Collect up to 18 cycles worth of addresses
            for (k = 0; k < 18; k = k + 1) begin
                @(posedge clk); #1;
                if (valid_o) begin
                    consume_i = 1;
                    got_seq[got_len] = addr_o;
                    got_len = got_len + 1;
                end else begin
                    consume_i = 0;
                end
                if (done_o) k = 18; // exit loop
            end
            consume_i = 0;
            @(posedge clk); #1;
        end
    endtask

    // ── Check task: compare sequences and report ───────────────────────────
    task check_sequence;
        input [15:0]  bmap;
        input [127:0] label;
        integer k;
        begin
            apply_reset();
            ref_decode(bmap);
            run_decode(bmap);

            ok = (got_len == exp_len);
            if (ok) begin
                for (k = 0; k < exp_len; k = k + 1) begin
                    if (got_seq[k] !== exp_seq[k]) ok = 0;
                end
            end

            if (ok) begin
                pass_count = pass_count + 1;
                $display("PASS: [%0s]  bitmap=%b  %0d addresses",
                          label, bmap, got_len);
            end else begin
                fail_count = fail_count + 1;
                $display("FAIL: [%0s]  bitmap=%b", label, bmap);
                $write("  expected (%0d): ", exp_len);
                for (k = 0; k < exp_len; k = k + 1) $write("%0d ", exp_seq[k]);
                $display("");
                $write("  got      (%0d): ", got_len);
                for (k = 0; k < got_len; k = k + 1) $write("%0d ", got_seq[k]);
                $display("");
            end
        end
    endtask

    // ── Real stimulus from bitmap.mem ──────────────────────────────────────
    reg [15:0] real_bitmaps[0:7];

    // ── Main test ──────────────────────────────────────────────────────────
    initial begin
        pass_count = 0;
        fail_count = 0;

        $display("========================================");
        $display(" Decoder Sequential Tests");
        $display("========================================\n");

        // Edge cases
        check_sequence(16'h0000, "All zeros");
        check_sequence(16'hFFFF, "All ones");
        check_sequence(16'h0001, "Bit 0 only");
        check_sequence(16'h8000, "Bit 15 only");
        check_sequence(16'h0003, "Bits 0 and 1");
        check_sequence(16'hC000, "Bits 14 and 15");
        check_sequence(16'b1010_0001_0011_0110, "Spec example pattern");
        check_sequence(16'hA5A5, "Alternating nibbles");
        check_sequence(16'h1248, "Sparse pattern");
        check_sequence(16'hFFFE, "All ones except bit 0");

        // count_o check
        $display("\n-- count_o verification --");
        apply_reset();
        @(posedge clk); #1;
        load_i   = 1;
        bitmap_i = 16'hA5A5;
        @(posedge clk); #1;
        load_i = 0;
        @(posedge clk); #1;
        if (count_o === $countones(16'hA5A5)) begin
            pass_count = pass_count + 1;
            $display("PASS: count_o = %0d matches expected", count_o);
        end else begin
            fail_count = fail_count + 1;
            $display("FAIL: count_o = %0d, expected %0d",
                      count_o, $countones(16'hA5A5));
        end

        // Real stimulus from Phase 1
        $display("\n-- Real stimulus from bitmap.mem (first 8 lines) --");
        $readmemb("data/bitmap.mem", real_bitmaps);
        for (i = 0; i < 8; i = i + 1) begin
            check_sequence(real_bitmaps[i], "bitmap.mem line");
        end

        // Summary
        $display("\n========================================");
        $display(" PASSED: %0d", pass_count);
        if (fail_count > 0)
            $display(" FAILED: %0d  <- DO NOT PROCEED", fail_count);
        else
            $display(" All tests passed. Decoder verified.");
        $display("========================================");

        $finish;
    end

    initial begin
        $dumpfile("sim/tb_decoder.vcd");
        $dumpvars(0, tb_decoder);
    end

endmodule
