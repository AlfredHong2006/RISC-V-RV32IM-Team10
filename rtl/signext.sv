module signext #(
    parameter DATA_WIDTH = 32,

)(

    /* verilator lint_off UNUSED */
input logic [DATA_WIDTH-1:0] instr,
/* verilator lint_on UNUSED */
    input logic [1:0] ImmSrc,
    output logic [DATA_WIDTH-1:0] immnext   
);

always_comb begin
    immext = 32'b0; //preventing latch

    case (ImmSrc)
    2'b00: immext = {{20{instr[31]}}, instr[31:20]}; //I-type
    2'b01: immext = {{20{instr[31]}}, instr[31:25], instr[11:7]}; //S-type
    2'b10: immnxt = {{20{instr[31]}}, instr[7], instr[30:25], instr[11:8], 1'b0}; //B-type
default : immext = 32'b0;
    endcase
end
endmodule
