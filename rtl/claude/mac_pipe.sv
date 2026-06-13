// mac_pipe.sv
// 2-stage zero-skipping MAC pipeline
// Added: act_offset_i — starting index into values.mem for this bitmap word

module mac_pipe #(
    parameter VECTOR_DEPTH = 1024   // large enough for all non-zeros
)(
    input  logic        clk,
    input  logic        rst_n,
    input  logic        load_i,
    input  logic [15:0] bitmap_i,
    input  logic [9:0]  act_offset_i,  // offset into values.mem for this word
    output logic [31:0] result_o,
    output logic        done_o
);

    localparam ADDR_W = 10;

    logic [3:0]  dec_addr;
    logic        dec_valid;
    logic        dec_done;
    logic [4:0]  dec_count;

    logic [15:0] act_data;
    logic [15:0] wgt_data;

    logic        s1_valid;
    logic        s2_valid;
    logic [15:0] s2_act;
    logic [15:0] s2_wgt;
    logic [31:0] s2_product;
    logic [31:0] accumulator;

    logic [ADDR_W-1:0] fetch_cnt;   // absolute index into values.mem

    decoder u_decoder (
        .clk       (clk),
        .rst_n     (rst_n),
        .load_i    (load_i),
        .bitmap_i  (bitmap_i),
        .consume_i (dec_valid),
        .addr_o    (dec_addr),
        .valid_o   (dec_valid),
        .done_o    (dec_done),
        .count_o   (dec_count)
    );

    // Activation SRAM — full values.mem, indexed by fetch_cnt (absolute)
    sram_model #(.DEPTH(1024), .WIDTH(16), .MEM_FILE("data/values.mem"))
    u_act_sram (
        .clk     (clk),
        .read_en (dec_valid),
        .addr    (fetch_cnt),
        .data_o  (act_data)
    );

    // Weight SRAM — 16 weights, indexed by original position
    sram_model #(.DEPTH(16), .WIDTH(16), .MEM_FILE("data/weights.mem"))
    u_wgt_sram (
        .clk     (clk),
        .read_en (dec_valid),
        .addr    (dec_addr),
        .data_o  (wgt_data)
    );

    // fetch_cnt: starts at act_offset_i, increments per non-zero
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)          fetch_cnt <= '0;
        else if (load_i)     fetch_cnt <= {{(ADDR_W-10){1'b0}}, act_offset_i};
        else if (dec_valid)  fetch_cnt <= fetch_cnt + 1;
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s1_valid <= 1'b0;
            s2_valid <= 1'b0;
            s2_act   <= '0;
            s2_wgt   <= '0;
        end else begin
            s1_valid <= dec_valid;
            s2_valid <= s1_valid;
            s2_act   <= act_data;
            s2_wgt   <= wgt_data;
        end
    end

    assign s2_product = {{16{s2_act[15]}}, s2_act} *
                        {{16{s2_wgt[15]}}, s2_wgt};

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)        accumulator <= '0;
        else if (load_i)   accumulator <= '0;
        else if (s2_valid) accumulator <= accumulator + s2_product;
    end

    assign result_o = accumulator;
    assign done_o   = dec_done;

    // -------------------------------------------------------------------------
    // SVA Assertions
    // -------------------------------------------------------------------------

    // ASSERT 4: fetch_cnt must never exceed VECTOR_DEPTH-1 during a valid fetch.
    // Prevents silent out-of-bounds SRAM reads — the most common bug in the
    // multi-bitmap testbench (the original SRAM offset bug).
    property p_fetch_cnt_in_bounds;
        @(posedge clk) disable iff (!rst_n)
        dec_valid |-> (fetch_cnt < VECTOR_DEPTH);
    endproperty
    a_fetch_cnt_in_bounds: assert property (p_fetch_cnt_in_bounds)
        else $error("ASSERT FAIL a_fetch_cnt_in_bounds: fetch_cnt=%0d >= VECTOR_DEPTH=%0d",
                    fetch_cnt, VECTOR_DEPTH);

    // ASSERT 5: accumulator must not be written (s2_valid) while load_i is high.
    // load_i resets the accumulator, so a simultaneous s2_valid would create a
    // RAW hazard — result from the previous run corrupts the new one.
    property p_no_accum_write_on_load;
        @(posedge clk) disable iff (!rst_n)
        load_i |-> !s2_valid;
    endproperty
    a_no_accum_write_on_load: assert property (p_no_accum_write_on_load)
        else $error("ASSERT FAIL a_no_accum_write_on_load: s2_valid high on same cycle as load_i");

endmodule
