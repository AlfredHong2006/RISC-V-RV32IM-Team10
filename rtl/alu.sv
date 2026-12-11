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

logic LessThanSigned;

// signed less than; if the signs differ, the negative one is smaller
// if the signs are the same, a normal unsigned compare gives the right answer
assign LessThanSigned = (SrcA[31] != SrcB[31]) ? SrcA[31] : (SrcA < SrcB);

always_comb begin
    //default prevents latches
    ALUResult = '0;
    Cond = 0;
    case (Funct3) //comparison for branch taken
        3'b000: Cond = (SrcA == SrcB);
        3'b001: Cond = (SrcA != SrcB);
        3'b100: Cond = LessThanSigned; // blt
        3'b101: Cond = !LessThanSigned; // bge 
        3'b110: Cond = (SrcA <  SrcB); // bltu
        3'b111: Cond = (SrcA >= SrcB); // bgeu
        default :;
    endcase

    case (ALUControl) //what to compute
        3'b000: ALUResult = SrcA + SrcB; //addi
        3'b001: ALUResult = SrcA - SrcB; //bne comparison
        3'b111: ALUResult = SrcB; //pass srcb
        default: ;
    endcase
end

endmodule
