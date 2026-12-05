module muldiv #(
    parameter DATA_WIDTH = 32
)(
    input logic [DATA_WIDTH-1:0] SrcA,
    input logic [DATA_WIDTH-1:0] SrcB,
    input logic [2:0] Funct3,
    output logic [DATA_WIDTH-1:0] MulDivResult
);

logic [DATA_WIDTH*2-1:0] Result_SS;
logic [DATA_WIDTH*2-1:0] Result_SU;
logic [DATA_WIDTH*2-1:0] Result_UU;

assign Result_SS = {{DATA_WIDTH{SrcA[DATA_WIDTH-1]}}, SrcA}*{{DATA_WIDTH{SrcB[DATA_WIDTH-1]}}, SrcB};
assign Result_SU = {{DATA_WIDTH{SrcA[DATA_WIDTH-1]}}, SrcA} * {{DATA_WIDTH{1'b0}},SrcB};
assign Result_UU = {{DATA_WIDTH{1'b0}},SrcA} * {{DATA_WIDTH{1'b0}},SrcB};

always_comb begin

    case (Funct3)
    3'b000: MulDivResult = Result_SS[DATA_WIDTH-1:0]; //MUL
    3'b001:MulDivResult = {Result_SS[DATA_WIDTH*2-1:DATA_WIDTH]}; //MULH
    3'b010:MulDivResult = {Result_SU[DATA_WIDTH*2-1:DATA_WIDTH]}; //MULHSU
    3'b011: MulDivResult = {Result_UU[DATA_WIDTH*2-1:DATA_WIDTH]}; //MULHU

    default: MulDivResult = '0; // Default: prevents latches
    endcase
end
endmodule
