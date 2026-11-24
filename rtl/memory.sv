//memory stage module

//pipeEM -> (signal) -> Memory -> (signal) -> PipeMW

module memory #(
    parameter DATA_WIDTH = 32
)(
    input logic clk,
    input logic MemWriteM,
    input logic [DATA_WIDTH-1:0]ALUResultM,
    input logic [DATA_WIDTH-1:0]WriteDataM,

    output logic [DATA_WIDTH-1:0] ReadDataM
);

datamem datamem (
    .clk (clk),
    .WE(MemWriteM),
    .word(1'b0),
    .A(ALUResultM),
    .WD(WriteDataM),
    .RD(ReadDataM)
);
endmodule

