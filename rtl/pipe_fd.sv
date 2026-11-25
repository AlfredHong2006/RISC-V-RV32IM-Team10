module pipe_fd #(
    parameter DATA_WIDTH = 32
)(
    input logic clk,
    input logic rst,
    input logic en,
    input logic clr,

    // fetch stage inputs
    input logic [DATA_WIDTH-1:0] PCF,
    input logic [DATA_WIDTH-1:0] PCPlus4F,
    input logic [DATA_WIDTH-1:0] InstrF,

    // outputs to decode stage
    output logic [DATA_WIDTH-1:0]  PCD,
    output logic [DATA_WIDTH-1:0]  PCPlus4D,
    output logic [DATA_WIDTH-1:0]  InstrD
);

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        PCD      <= '0;
        PCPlus4D <= '0;
        InstrD   <= '0;
    end else if (clr) begin 
        PCD      <= '0;
        PCPlus4D <= '0;
        InstrD   <= '0;
    end else if (en) begin
        PCD      <= PCF;
        PCPlus4D <= PCPlus4F;
        InstrD   <= InstrF;
    end
end
endmodule