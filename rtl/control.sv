module control #(
    parameter DATA_WIDTH = 32

)(
/* verilator lint_off UNUSED */ //means to treat the command as stop reporting UNUSED Warning
input logic [DATA_WIDTH-1:0] instr,
/* verilator lint_on UNUSED */

    input logic Zero,

    output logic RegWrite,
    output logic [2:0]  ALUControl,
    output logic ALUSrc,
    output logic [1:0]  ImmSrc,
    output logic  [1:0] PCSrc,
    output logic  ResultSrc
    
);

logic [6:0] op;
logic [2:0] funct3;

assign op = instr[6:0]; //Single-Cycle
assign funct3 = instr [14:12];

always_comb begin
    RegWrite = 1'b0;
    ALUControl  = 3'b000;
    ALUSrc   = 1'b0;
    ImmSrc   = 2'b00;
    PCSrc    = 2'b00;
    ResultSrc = 1'b0;

    case(op)
    7'b0010011: begin      //I-type
        if (funct3 == 3'b000) begin    //addi
        RegWrite = 1'b1;      
        ALUSrc   = 1'b1;    
        ImmSrc   = 2'b00;    
        ALUControl  = 3'b000;     
        end
    end
    7'b1100011: begin     
        if (funct3 == 3'b001) begin    
        ImmSrc   = 2'b10;           
        ALUControl = 3'b001;
        PCSrc = {1'b0,!Zero}; // Zero= 1 -> rs1==rs2. BNE only when Zero=0
        end
    end
    7'b1101111: begin //opcode for jal: save address in PC+4/jump to PC+offset
        ResultSrc = 1'b1;
        PCSrc = 2'b01;
        RegWrite = 1'b1;
        ImmSrc = 2'b11;

    end
    
    7'b1100111: begin //jalr: PC=rs1+imm, rd = PC+4
    ResultSrc = 1'b1;
    PCSrc = 2'b10;
    RegWrite = 1'b1;
    ALUSrc = 1'b1;
    ImmSrc = 2'b00;
    ALUControl = 3'b000; //add 
    end
        default:;

        endcase
    end
endmodule
