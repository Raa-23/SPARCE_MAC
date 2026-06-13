`timescale 1ns/1ps

module tb_mac_pipe_debug;

    logic        clk;
    logic        rst_n;
    logic        load_i;
    logic [15:0] bitmap_i;
    logic [31:0] result_o;
    logic        done_o;

    // Probe registered operands (aligned with s2_valid) not raw SRAM output
    wire         dec_valid  = dut.dec_valid;
    wire  [3:0]  dec_addr   = dut.dec_addr;
    wire         s1_valid   = dut.s1_valid;
    wire         s2_valid   = dut.s2_valid;
    wire  [15:0] s2_act     = dut.s2_act;
    wire  [15:0] s2_wgt     = dut.s2_wgt;
    wire  [31:0] s2_product = dut.s2_product;
    wire  [31:0] accum      = dut.accumulator;
    wire  [3:0]  fetch_cnt  = dut.fetch_cnt;

    mac_pipe #(.VECTOR_DEPTH(16)) dut (
        .clk      (clk),
        .rst_n    (rst_n),
        .load_i   (load_i),
        .bitmap_i (bitmap_i),
        .result_o (result_o),
        .done_o   (done_o)
    );


//    mac_pipe_assertions mac_pipe_chk (
//    .clk           (clk),
//    .rst_n         (rst_n),
//    .load_i        (load_i),                 // not driven in this tb
//    .result_o      (result_o),
//    .done_o        (done_o)
//);

    initial clk = 0;
    always #5 clk = ~clk;

    integer cycle;
    reg [15:0] bitmaps[0:0];

    initial begin
        $display("Cycle | dec_v | dec_addr | fetch | s1_v | s2_v | done | s2_act | s2_wgt | s2_product   | accumulator");
        $display("------|-------|----------|-------|------|------|------|--------|--------|--------------|------------");

        $readmemb("data/bitmap.mem", bitmaps);
        bitmap_i = bitmaps[0];

        rst_n  = 0;
        load_i = 0;
        @(posedge clk); #1;
        @(posedge clk); #1;
        rst_n  = 1;
        @(posedge clk); #1;

        load_i = 1;
        @(posedge clk);
        load_i = 0;
        #1;

        for (cycle = 0; cycle < 20; cycle = cycle + 1) begin
            @(posedge clk); #1;
            $display("%5d | %5b | %8d | %5d | %4b | %4b | %4b | %6h | %6h | %12d | %d",
                cycle, dec_valid, dec_addr, fetch_cnt,
                s1_valid, s2_valid, done_o,
                s2_act, s2_wgt,
                $signed(s2_product), $signed(accum));
        end

        $display("\nFinal result_o: %0d", $signed(result_o));
        $finish;
    end

endmodule
