module alu #(
    parameter DATA_WIDTH = 32
)(
    input  logic [DATA_WIDTH-1:0]  SrcA,
    input  logic [DATA_WIDTH-1:0]  SrcB,
    input  logic [2:0]             ALUControl,
    input logic [2:0]               Funct3,
    output logic [DATA_WIDTH-1:0]  ALUResult,
    output logic                   Cond
);

always_comb begin
    //default prevents latches
    ALUResult = '0;
    Cond = 0;
    case (Funct3) //comparison for branch taken
        3'b000: Cond = (SrcA == SrcB);
        3'b001: Cond = (SrcA != SrcB);
        default :;
    endcase

    case (ALUControl) //what to compute
        3'b000: ALUResult = SrcA + SrcB;                              // add, addi
        3'b001: ALUResult = SrcA - SrcB;                              //bne comparison
        3'b010: ALUResult = SrcA & SrcB;                              // and, andi
        3'b011: ALUResult = SrcA | SrcB;                              // or, ori
        3'b100: ALUResult = SrcA ^ SrcB;                              // xor, xori
        3'b101: ALUResult = {31'b0, $signed(SrcA) < $signed(SrcB)};   // slt, slti
        3'b110: ALUResult = {31'b0, SrcA < SrcB};                     // sltu, sltiu
        3'b111: ALUResult = SrcB;                                     //pass srcb
        default: ;
    endcase
end

endmodule
