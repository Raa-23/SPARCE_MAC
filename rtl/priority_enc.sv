// priority_enc.sv
// Finds position of lowest set bit in a 16-bit bitmap
// Pure combinational — no clock
// Uses isolate-lowest-bit trick: bitmap & (~bitmap + 1) = bitmap & (-bitmap)

module priority_enc (
    input  logic [15:0] bitmap_i,
    output logic [3:0]  pos_o,       // position of lowest set bit (0–15)
    output logic        valid_o      // 0 if bitmap_i is all zeros
);

    logic [15:0] isolated;           // only the lowest set bit remains

    always_comb begin
        isolated = bitmap_i & (~bitmap_i + 16'b1);   // isolate lowest set bit
        valid_o  = |bitmap_i;                         // any bit set?
        pos_o    = '0;

        // Encode isolated one-hot to binary position
        unique casez (isolated)
            16'b0000_0000_0000_0001: pos_o = 4'd0;
            16'b0000_0000_0000_0010: pos_o = 4'd1;
            16'b0000_0000_0000_0100: pos_o = 4'd2;
            16'b0000_0000_0000_1000: pos_o = 4'd3;
            16'b0000_0000_0001_0000: pos_o = 4'd4;
            16'b0000_0000_0010_0000: pos_o = 4'd5;
            16'b0000_0000_0100_0000: pos_o = 4'd6;
            16'b0000_0000_1000_0000: pos_o = 4'd7;
            16'b0000_0001_0000_0000: pos_o = 4'd8;
            16'b0000_0010_0000_0000: pos_o = 4'd9;
            16'b0000_0100_0000_0000: pos_o = 4'd10;
            16'b0000_1000_0000_0000: pos_o = 4'd11;
            16'b0001_0000_0000_0000: pos_o = 4'd12;
            16'b0010_0000_0000_0000: pos_o = 4'd13;
            16'b0100_0000_0000_0000: pos_o = 4'd14;
            16'b1000_0000_0000_0000: pos_o = 4'd15;
            default:                 pos_o = 4'd0;   // all-zero input
        endcase
    end

endmodule
