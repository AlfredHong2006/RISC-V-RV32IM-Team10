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
    output logic [2:0]  ImmSrc,
    output logic  [1:0] PCSrc,
    output logic  [1:0]ResultSrc,
    output logic MemWrite
    
);

logic [6:0] op;
logic [2:0] funct3;

assign op = instr[6:0]; //Single-Cycle
assign funct3 = instr [14:12];

always_comb begin
    RegWrite = 1'b0;
    ALUControl  = 3'b000;
    ALUSrc   = 1'b0;
    ImmSrc   = 3'b000;
    PCSrc    = 2'b00;
    ResultSrc = 2'b00;
    MemWrite = 1'b0;

    case(op)
    7'b0010011: begin      //I-type
        if (funct3 == 3'b000) begin    //addi
        RegWrite = 1'b1;      
        ALUSrc   = 1'b1;    
        ImmSrc   = 3'b000;    
        ALUControl  = 3'b000;     
        end
    end
    7'b1100011: begin     
        if (funct3 == 3'b001) begin    
        ImmSrc   = 3'b010;           
        ALUControl = 3'b001;
        PCSrc = {1'b0,!Zero}; // Zero= 1 -> rs1==rs2. BNE only when Zero=0
        end
    end
    7'b1101111: begin //opcode for jal: save address in PC+4/jump to PC+offset
        ResultSrc = 2'b10;
        PCSrc = 2'b01;
        RegWrite = 1'b1;
        ImmSrc = 3'b011;

    end
    
    7'b1100111: begin //jalr: PC=rs1+imm, rd = PC+4
    ResultSrc = 2'b10;
    PCSrc = 2'b10;
    RegWrite = 1'b1;
    ALUSrc = 1'b1;
    ImmSrc = 3'b000;
    ALUControl = 3'b000; //add 
    end

    7'b0110011 :begin //add: rd = rs1+rs2
    if(funct3 == 3'b000 && instr[30] == 1'b0)begin
        RegWrite = 1;
    end
    end

    7'b0110111:begin //lui
    RegWrite = 1;
    ImmSrc = 3'b100;
    ResultSrc = 2'b11;
    end

    7'b0000011 :begin//lbu: rs1+imm -> rd
    if (funct3 == 3'b100)begin
        RegWrite = 1;
        ALUSrc=1;
        ResultSrc=2'b01;
        end
    end

    7'b0100011 :begin//sb: rs2 -> rs1+imm
    if (funct3 == 3'b000)begin
        ALUSrc=1;
        ImmSrc=3'b001;
        MemWrite=1;
    end
    end
        default:;

        endcase
    end
endmodule
