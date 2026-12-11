module alu #(
    parameter DATA_WIDTH = 32
)(
    input  logic [DATA_WIDTH-1:0]  SrcA,
    input  logic [DATA_WIDTH-1:0]  SrcB,
    input  logic [3:0]             ALUControl,
    input  logic [2:0]               Funct3,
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
        4'b0000: ALUResult = SrcA + SrcB;                              // add, addi
        4'b0001: ALUResult = SrcA - SrcB;                              //bne comparison
        4'b0010: ALUResult = SrcA & SrcB;                              // and, andi
        4'b0011: ALUResult = SrcA | SrcB;                              // or, ori
        4'b0100: ALUResult = SrcA ^ SrcB;                              // xor, xori
        4'b0101: ALUResult = {31'b0, $signed(SrcA) < $signed(SrcB)};   // slt, slti
        4'b0110: ALUResult = {31'b0, SrcA < SrcB};                     // sltu, sltiu
        4'b0111: ALUResult = SrcB;                                     //pass srcb
        4'b1000: ALUResult = SrcA << SrcB[4:0];                        // sll, slli
        4'b1001: ALUResult = SrcA >> SrcB[4:0];                        // srl, srli
        4'b1010: ALUResult = $signed(SrcA) >>> SrcB[4:0];              // sra, srai
        default: ;
    endcase
end

endmodule
