// tb_mac_pipe_multi.sv
// Multi-bitmap testbench with act_offset per word

`timescale 1ns/1ps

module tb_mac_pipe_multi;

    localparam N        = 8;
    localparam DENSE_CY = 16;

    logic        clk;
    logic        rst_n;
    logic        load_i;
    logic [15:0] bitmap_i;
    logic [9:0]  act_offset;
    logic [31:0] result_o;
    logic        done_o;

    reg done_latch;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)      done_latch <= 1'b0;
        else if (load_i) done_latch <= 1'b0;
        else if (done_o) done_latch <= 1'b1;
    end

    mac_pipe #(.VECTOR_DEPTH(1024)) dut (
        .clk          (clk),
        .rst_n        (rst_n),
        .load_i       (load_i),
        .bitmap_i     (bitmap_i),
        .act_offset_i (act_offset),
        .result_o     (result_o),
        .done_o       (done_o)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    reg [15:0] bitmaps[0:N-1];
    integer    goldens[0:N-1];
    integer    offsets[0:N-1];
    integer    golden_file, offset_file;
    integer    w, drain, watchdog;
    integer    sparse_cycles, nonzero_count;
    integer    pass_count, fail_count;
    real       sparsity, speedup;

    task do_reset;
        begin
            rst_n  = 0;
            load_i = 0;
            @(posedge clk); #1;
            @(posedge clk); #1;
            rst_n = 1;
            @(posedge clk); #1;
        end
    endtask

    initial begin
        pass_count = 0;
        fail_count = 0;

        $readmemb("data/selected_bitmaps.mem", bitmaps);

        golden_file = $fopen("data/golden_multi.txt", "r");
        if (golden_file == 0) begin
            $display("ERROR: golden_multi.txt not found."); $finish;
        end
        for (w = 0; w < N; w = w + 1)
            void'($fscanf(golden_file, "%d", goldens[w]));
        $fclose(golden_file);

        offset_file = $fopen("data/offsets_multi.txt", "r");
        if (offset_file == 0) begin
            $display("ERROR: offsets_multi.txt not found. Run gen_golden_multi.py first."); $finish;
        end
        for (w = 0; w < N; w = w + 1)
            void'($fscanf(offset_file, "%d", offsets[w]));
        $fclose(offset_file);

        $display("\n=====================================================================");
        $display(" Sparse MAC Pipeline — Multi-Bitmap Results");
        $display("=====================================================================");
        $display("%4s | %16s | %8s | %5s | %6s | %7s | %s",
                  "Word","Bitmap","Sparsity","Dense","Sparse","Speedup","Pass/Fail");
        $display("---------------------------------------------------------------------");

        do_reset();

        for (w = 0; w < N; w = w + 1) begin
            bitmap_i  = bitmaps[w];
            act_offset = offsets[w];

            nonzero_count = 0;
            begin : cnt
                integer b;
                for (b = 0; b < 16; b = b + 1)
                    if (bitmaps[w][b]) nonzero_count = nonzero_count + 1;
            end
            sparsity = (16.0 - nonzero_count) / 16.0 * 100.0;

            // Reset accumulator and decoder between runs via load_i
            // Full rst_n only needed at start
            load_i = 1;
            @(posedge clk);
            load_i = 0;
            #1;

            sparse_cycles = 0;

            for (watchdog = 0; watchdog < 64 && !done_latch; watchdog = watchdog + 1) begin
                @(posedge clk); #1;
                sparse_cycles = sparse_cycles + 1;
            end

            if (!done_latch) begin
                $display("%4d | %16b | %7.1f%% | %5d | %6s | %6s | TIMEOUT",
                          w, bitmaps[w], sparsity, DENSE_CY, "--", "--");
                fail_count = fail_count + 1;
                do_reset();   // hard reset to recover
            end else begin
                for (drain = 0; drain < 5; drain = drain + 1) begin
                    @(posedge clk); #1;
                    sparse_cycles = sparse_cycles + 1;
                end

                speedup = DENSE_CY * 1.0 / sparse_cycles;

                if ($signed(result_o) === goldens[w]) begin
                    pass_count = pass_count + 1;
                    $display("%4d | %16b | %7.1f%% | %5d | %6d | %6.2fx | PASS",
                              w, bitmaps[w], sparsity, DENSE_CY, sparse_cycles, speedup);
                end else begin
                    fail_count = fail_count + 1;
                    $display("%4d | %16b | %7.1f%% | %5d | %6d | %6.2fx | FAIL got=%0d exp=%0d",
                              w, bitmaps[w], sparsity, DENSE_CY, sparse_cycles, speedup,
                              $signed(result_o), goldens[w]);
                end
            end
        end

        $display("=====================================================================");
        $display(" PASSED: %0d / %0d", pass_count, N);
        if (fail_count > 0)
            $display(" FAILED: %0d", fail_count);
        $display("=====================================================================\n");

        $finish;
    end

    initial begin
        $dumpfile("sim/tb_mac_pipe_multi.vcd");
        $dumpvars(0, tb_mac_pipe_multi);
    end

endmodule
