// sram_model.sv
// Synchronous single-port SRAM — iverilog compatible
// MEM_FILE passed as plain parameter (not string type)

module sram_model #(
    parameter        DEPTH    = 1024,
    parameter        WIDTH    = 16,
    parameter [255:0] MEM_FILE = ""
)(
    input  logic                       clk,
    input  logic                       read_en,
    input  logic [$clog2(DEPTH)-1:0]   addr,
    output logic [WIDTH-1:0]           data_o
);

    logic [WIDTH-1:0] mem [0:DEPTH-1];

    initial begin
	data_o = '0;                      //prevent x propagation
        if (MEM_FILE != "") begin
            $readmemh(MEM_FILE, mem);
        end
    end

    always_ff @(posedge clk) begin
        if (read_en)
            data_o <= mem[addr];
    	else 
		data_o <= '0;		//clear when not reading
    end

endmodule
