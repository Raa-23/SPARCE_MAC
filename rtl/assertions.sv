// rtl/assertions.sv - Clean & iverilog compatible
`timescale 1ns/1ps

module decoder_assertions (
    input logic clk, rst_n, load_i,
    input logic [3:0]  addr_o,
    input logic        valid_o, done_o
);

    always @(posedge clk) begin
        if (!rst_n) begin
            assert (addr_o == 0) else $error("Reset: addr_o not zero");
            assert (valid_o == 0) else $error("Reset: valid_o not zero");
            assert (done_o == 0) else $error("Reset: done_o not zero");
        end

        if (valid_o) begin
            assert (addr_o <= 15) else $error("Invalid address %0d", addr_o);
        end
    end

endmodule

// ----------------------------------------------------------------

module mac_pipe_assertions (
    input logic clk, rst_n, load_i,
    input logic [31:0] result_o,
    input logic done_o
);

    always @(posedge clk) begin
        if (!rst_n) begin
            assert (result_o == 0) else $error("Reset: result_o not cleared");
        end
    end

endmodule
