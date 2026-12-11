module muldiv #(
    parameter DATA_WIDTH = 32
)(
    input logic [DATA_WIDTH-1:0] SrcA,
    input logic [DATA_WIDTH-1:0] SrcB,
    input logic [2:0] Funct3,
    output logic [DATA_WIDTH-1:0] MulDivResult
);

logic [DATA_WIDTH*2-1:0] Result_SS;
/* verilator lint_off UNUSED */
logic [DATA_WIDTH*2-1:0] Result_SU;
logic [DATA_WIDTH*2-1:0] Result_UU;
/* verilator lint_on UNUSED */

assign Result_SS = {{DATA_WIDTH{SrcA[DATA_WIDTH-1]}}, SrcA}*{{DATA_WIDTH{SrcB[DATA_WIDTH-1]}}, SrcB};
assign Result_SU = {{DATA_WIDTH{SrcA[DATA_WIDTH-1]}}, SrcA} * {{DATA_WIDTH{1'b0}},SrcB};
assign Result_UU = {{DATA_WIDTH{1'b0}},SrcA} * {{DATA_WIDTH{1'b0}},SrcB};

logic DivByZero;
logic SignedOverflow;
logic [DATA_WIDTH-1:0] SafeSrcB;
logic [DATA_WIDTH-1:0] QuotientSigned;
logic [DATA_WIDTH-1:0] RemainderSigned;

assign DivByZero = (SrcB == '0) ? 1'b1 : 1'b0;
assign SignedOverflow = (SrcA == {1'b1, {(DATA_WIDTH-1){1'b0}}}) && (SrcB == {DATA_WIDTH{1'b1}}) ? 1'b1 : 1'b0;
//signedovf: if SrcA = Most Neg, SrcB = -1 (smallest neg) -> Result is just unsigned SrcA

//edge case checks
assign SafeSrcB = (DivByZero || SignedOverflow) ? {{(DATA_WIDTH-1){1'b0}}, 1'b1}: SrcB; //pass B if safe
assign QuotientSigned = $signed(SrcA) / $signed (SafeSrcB); //$signed casts as two's-compliment
assign RemainderSigned = $signed(SrcA) % $signed(SafeSrcB);

always_comb begin

    case (Funct3)
    3'b000: MulDivResult = Result_SS[DATA_WIDTH-1:0]; //MUL
    3'b001:MulDivResult = {Result_SS[DATA_WIDTH*2-1:DATA_WIDTH]}; //MULH
    3'b010:MulDivResult = {Result_SU[DATA_WIDTH*2-1:DATA_WIDTH]}; //MULHSU
    3'b011: MulDivResult = {Result_UU[DATA_WIDTH*2-1:DATA_WIDTH]}; //MULHU

    3'b100: begin //DIV
        if (DivByZero)
            MulDivResult = '1; //as per RISC-V
        else if (SignedOverflow)
            MulDivResult = SrcA;
        else
            MulDivResult = QuotientSigned;
    end
    3'b101: begin //DIVU
        if (DivByZero)
            MulDivResult = '1; //as per RISC-V
        else
            MulDivResult = SrcA/SrcB;
    end
    3'b110: begin //REMAINDER
        if (DivByZero)
            MulDivResult = SrcA; //as per RISC-V "Pass"
        else if (SignedOverflow)
            MulDivResult = '0;
        else
            MulDivResult = RemainderSigned;
    end
    3'b111:begin //REMU
        if (DivByZero)
            MulDivResult = SrcA;
        else
            MulDivResult = SrcA % SrcB;
    end
    default: MulDivResult = '0; // Default: prevents latches
    endcase
end
endmodule
