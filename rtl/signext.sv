module signext #(
    parameter DATA_WIDTH = 32

)(

    /* verilator lint_off UNUSED */
input logic [DATA_WIDTH-1:0] instr,
/* verilator lint_on UNUSED */
    input logic [1:0] ImmSrc, 
    output logic [DATA_WIDTH-1:0] ImmExt   
);

always_comb begin
    ImmExt = 32'b0; //preventing latch

    case (ImmSrc)
    2'b00: ImmExt = {{20{instr[31]}}, instr[31:20]}; //ImmSrc = 0: I-type
    2'b01: ImmExt = {{20{instr[31]}}, instr[31:25], instr[11:7]}; //ImmSrc = 1: S-type
    2'b10: ImmExt = {{20{instr[31]}}, instr[7], instr[30:25], instr[11:8], 1'b0}; //B-type
    2'b11: ImmExt = {{12{instr[31]}}, {instr[19:12]}, {instr[20]},{instr[30:21]}, {1'b0}}; //J-type
default : ImmExt = 32'b0;
    endcase
end
endmodule
