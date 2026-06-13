// popcount.sv
// Counts number of set bits in a 16-bit input
// Pure combinational — no clock

module popcount (
    input  logic [15:0] bitmap_i,
    output logic [4:0]  count_o      // max value = 16, needs 5 bits
);

    always_comb begin
        count_o = '0;
        for (int i = 0; i < 16; i++) begin
            count_o = count_o + {4'b0, bitmap_i[i]};
        end
    end

endmodule
