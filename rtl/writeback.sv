//writeback stage module

//pipeMW -> (signal) -> Writeback -> end; (the ResultW goes to  Decode/ Execute)

module writeback #(
    parameter DATA_WIDTH = 32
)(
    input logic [1:0] ResultSrcW,
    input logic [DATA_WIDTH-1:0]PCPlus4W,
    input logic [DATA_WIDTH-1:0] ReadDataW,
    input logic [DATA_WIDTH-1:0] ALUResultW,

    output logic [DATA_WIDTH -1:0]ResultW
);

always_comb begin
    ResultW = ALUResultW;

    case(ResultSrcW)
    2'b00: ResultW = ALUResultW;
    2'b01: ResultW = ReadDataW;
    2'b10: ResultW = PCPlus4W;
    default:;
    endcase
end

endmodule

