// decoder.sv
// Sparse index decoder
// consume_i and valid_o are synchronous handshake:
//   - valid_o high: current addr_o is valid
//   - consume_i high on same cycle: decoder advances to next bit next cycle
// This allows mac_pipe to use dec_addr directly for weight SRAM

module decoder (
    input  logic        clk,
    input  logic        rst_n,
    input  logic        load_i,
    input  logic [15:0] bitmap_i,
    input  logic        consume_i,
    output logic [3:0]  addr_o,
    output logic        valid_o,
    output logic        done_o,
    output logic [4:0]  count_o
);

    logic [15:0] bitmap_reg;
    logic [4:0]  count_reg;
    logic        emitting;
    logic        done_reg;

    logic [3:0]  enc_pos;
    logic        enc_valid;
    logic [4:0]  pop_count;
    logic [15:0] next_bitmap;

    popcount u_popcount (
        .bitmap_i (bitmap_i),
        .count_o  (pop_count)
    );

    priority_enc u_priority_enc (
        .bitmap_i (bitmap_reg),
        .pos_o    (enc_pos),
        .valid_o  (enc_valid)
    );

    assign next_bitmap = bitmap_reg & (bitmap_reg - 16'b1);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            bitmap_reg <= '0;
            count_reg  <= '0;
            emitting   <= 1'b0;
            done_reg   <= 1'b0;
        end else if (load_i) begin
            bitmap_reg <= bitmap_i;
            count_reg  <= pop_count;
            emitting   <= 1'b1;
            done_reg   <= 1'b0;
        end else if (emitting && consume_i && enc_valid) begin
            // Advance: clear current lowest bit
            bitmap_reg <= next_bitmap;
            if (next_bitmap == 16'b0) begin
                emitting <= 1'b0;
                done_reg <= 1'b1;
            end
        end else if (done_reg) begin
            done_reg <= 1'b0;
        end
    end

    // valid_o and addr_o reflect current bitmap_reg state
    // They are stable until consume_i is asserted
    assign valid_o = emitting & enc_valid;
    assign addr_o  = enc_pos;
    assign done_o  = done_reg;
    assign count_o = count_reg;

    // -------------------------------------------------------------------------
    // SVA Assertions
    // -------------------------------------------------------------------------

    // ASSERT 1: done_o is a single-cycle pulse — it must deassert the cycle
    // after it fires. Catches any bug where done_o gets stuck high.
    property p_done_pulse;
        @(posedge clk) disable iff (!rst_n)
        done_o |=> !done_o;
    endproperty
    a_done_pulse: assert property (p_done_pulse)
        else $error("ASSERT FAIL a_done_pulse: done_o held high for >1 cycle");

    // ASSERT 2: valid_o must never be high when emitting is low.
    // Prevents the MAC from consuming stale addresses after a run completes.
    property p_valid_requires_emitting;
        @(posedge clk) disable iff (!rst_n)
        valid_o |-> emitting;
    endproperty
    a_valid_requires_emitting: assert property (p_valid_requires_emitting)
        else $error("ASSERT FAIL a_valid_requires_emitting: valid_o high but emitting=0");

    // ASSERT 3: addr_o must be within [0:15] whenever valid_o is high.
    // enc_pos is 4 bits so this is always structurally true, but the assertion
    // explicitly flags any X/Z propagation from priority_enc into addr_o.
    property p_addr_in_range;
        @(posedge clk) disable iff (!rst_n)
        valid_o |-> (addr_o <= 4'd15);
    endproperty
    a_addr_in_range: assert property (p_addr_in_range)
        else $error("ASSERT FAIL a_addr_in_range: addr_o out of range when valid_o=1");

endmodule
