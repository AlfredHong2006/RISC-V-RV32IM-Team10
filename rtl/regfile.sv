module regfile #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 5
)(
    input  logic                  clk, 
    input  logic [4:0]            AD1,
    input  logic [4:0]            AD2,
    input  logic [4:0]            AD3,
    input  logic [DATA_WIDTH-1:0] WD3,
    input  logic                  WE3,
    output logic [DATA_WIDTH-1:0] RD1,
    output logic [DATA_WIDTH-1:0] RD2,
    output logic [DATA_WIDTH-1:0] a0
);

    logic [DATA_WIDTH-1:0] registers [2**ADDR_WIDTH-1:0];

    // read ports (combinational)
    assign RD1 = (AD1 == 0) ? '0 : registers[AD1];
    assign RD2 = (AD2 == 0) ? '0 : registers[AD2];
    assign a0 = registers[10]; // a0 is register x10

    // write port (sequential)
    always_ff @(posedge clk) begin
        if (WE3 && (AD3 != 0)) begin
            registers[AD3] <= WD3;
        end
    end
endmodule
