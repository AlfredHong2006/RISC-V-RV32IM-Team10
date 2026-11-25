module alu #(
    parameter DATA_WIDTH = 32
)(
    input  logic [DATA_WIDTH-1:0]  SrcA,
    input  logic [DATA_WIDTH-1:0]  SrcB,
    input  logic [2:0]             ALUControl,
    output logic [DATA_WIDTH-1:0]  ALUResult,
    output logic                   Zero
);

always_comb begin
    ALUResult = '0;
    Zero = (SrcA == SrcB);

    case (ALUControl)
        3'b000: ALUResult = SrcA + SrcB; //addi
        3'b001: ALUResult = SrcA - SrcB; //bne comparison
        default: ;
    endcase
end

endmodule
