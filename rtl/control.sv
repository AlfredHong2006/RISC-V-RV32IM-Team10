module control #(
    parameter DATA_WIDTH = 32

)(
/* verilator lint_off UNUSED */ //means to treat the command as stop reporting UNUSED Warning
input logic [DATA_WIDTH-1:0] instr,
/* verilator lint_on UNUSED */


    output logic RegWrite,
    output logic [3:0]  ALUControl,
    output logic ALUSrc,
    output logic [2:0]  ImmSrc,     //type of instruction: 0,1,2,3,4 - I/S/B/J/U
    output logic  [1:0]ResultSrc,   //rd = ?: 00=ALUResult, 01: ReadData, 10: PC+4 
    output logic MemWrite,
    output logic Branch,            
    output logic Jump,              //jal & jalr
    output logic Jalr,               //1 = jalr: jump to RS1 + imm
    output logic MulDiv,
    output logic ALUSrcPC            // 1 = PC, 0 = RS1
);

logic [6:0] op;
logic [2:0] funct3;

assign op = instr[6:0]; //Single-Cycle
assign funct3 = instr [14:12]; //branch to differentiate between bne/beq

always_comb begin
    //Latch prevention
    RegWrite =      0;
    ALUControl  =   0;
    ALUSrc   =      0;
    ImmSrc   =      0;
    ResultSrc =     0;
    MemWrite =      0;
    Branch =        0;
    Jump =          0;
    Jalr =          0;
    MulDiv =        0;
    ALUSrcPC =      0;

    case(op)

    7'b1100011: begin                   //B-type
        if (funct3 != 3'b010 && funct3!= 3'b011) begin     // updated: now allows for all 6 branch instructions (only 010 and 011 are unused)
        ImmSrc   =      2;              //B
        ALUControl =    1;
        Branch =        1; 
        end
    end
    7'b1101111: begin                   //J-type: jal: rd = pc+4, Pc = pc + imm
        ResultSrc =     2;              //PC+4
        RegWrite =      1;
        ImmSrc =        3;              //J
        Jump =          1;

    end
    
    7'b1100111: begin                   //I-type: jalr: PC=rs1+imm, rd = PC+4
        ResultSrc =     2;              //PC+4
        RegWrite =      1;
        ALUSrc =        1;
        ImmSrc =        0;              //I
        ALUControl =    0;              //add: PC = rs1 + imm
        Jump =          1;
        Jalr =          1;
    end

    7'b0110111:begin                    //U - type: lui
    RegWrite =          1;
    ImmSrc =            4;
    ResultSrc =         0;
    ALUSrc =            1;
    ALUControl =        7;
    end

    7'b0000011 :begin                   //I-type
    if (funct3 == 3'b000 || funct3 == 3'b001 || funct3 == 3'b010 
        || funct3 == 3'b100 || funct3 == 3'b101)begin          //lbu: rd = mem(rs1+imm) or lw
        RegWrite =      1;
        ALUSrc=         1;
        ResultSrc=      1;
        end
    end

    7'b0100011 :begin                   //S-type
    if (funct3 == 3'b000 || funct3 == 3'b001 || funct3 == 3'b010)begin          //sb: rs2 -> rs1+imm or sw
        ALUSrc=         1;
        ImmSrc=         1;
        MemWrite=       1;
    end
    end
        default:;                       //otherwise, take default values

    7'b0010011: begin
        case (funct3)
            3'b000: begin     //addi: rd = RS1+Imm
                RegWrite =      1;      
                ALUSrc   =      1;    
                ImmSrc   =      0;              //I 
                ALUControl  =   0;     
            end
            3'b001: begin //slli
                RegWrite = 1;
                ALUSrc = 1;
                ImmSrc = 0; // I-type
                ALUControl = 8; // SLL operation
            end
            3'b101: begin //srli/srai
                RegWrite = 1;
                ALUSrc = 1;
                ImmSrc = 0; // I-type
                if (instr[30] == 1'b0) begin //srli
                    ALUControl = 9; // SRL operation
                end else begin //srai
                    ALUControl = 10; // SRA operation
                end
            end 
            3'b010: begin //slti
                RegWrite = 1;
                ALUSrc = 1;
                ImmSrc = 0; // I-type
                ALUControl = 5; // SLT operation
            end
            3'b011: begin //sltiu
                RegWrite = 1;
                ALUSrc = 1;
                ImmSrc = 0; // I-type
                ALUControl = 6; // SLTU operation
            end
            3'b100: begin //xori
                RegWrite = 1;
                ALUSrc = 1;
                ImmSrc = 0; // I-type
                ALUControl = 4; // XOR operation
            end
            3'b110: begin //ori
                RegWrite = 1;
                ALUSrc = 1;
                ImmSrc = 0; // I-type
                ALUControl = 3; // OR operation
            end
            3'b111: begin //andi
                RegWrite = 1;
                ALUSrc = 1;
                ImmSrc = 0; // I-type
                ALUControl = 2; // AND operation
            end
            default:; 
        endcase
    end

    7'b0110011: begin
        if (instr[31:25] == 7'b0000001) begin //funct7: Multiply,Divide,REM
        MulDiv =        1;
        RegWrite=       1;
        end

        case (funct3)
            3'b000: begin //add/sub
                RegWrite = 1;
                ALUSrc = 0;
                if (instr[30] == 1'b0) begin //add
                    ALUControl = 0; // ADD operation
                end else begin //sub
                    ALUControl = 1; // SUB operation
                end
            end
            3'b001: begin //sll
                RegWrite = 1;
                ALUSrc = 0;
                ALUControl = 8; // SLL operation
            end
            3'b101: begin //srl/sra
                RegWrite = 1;
                ALUSrc = 0;
                if (instr[30] == 1'b0) begin //srl
                    ALUControl = 9; // SRL operation
                end else begin //sra
                    ALUControl = 10; // SRA operation
                end
            end
            3'b010: begin //slt
                RegWrite = 1;
                ALUSrc = 0;
                ALUControl = 5; // SLT operation
            end
            3'b011: begin //sltu
                RegWrite = 1;
                ALUSrc = 0;
                ALUControl = 6; // SLTU operation
            end
            3'b100: begin //xor
                RegWrite = 1;
                ALUSrc = 0;
                ALUControl = 4; // XOR operation
            end
            3'b110: begin //or
                RegWrite = 1;
                ALUSrc = 0;
                ALUControl = 3; // OR operation
            end
            3'b111: begin //and
                RegWrite = 1;
                ALUSrc = 0;
                ALUControl = 2; // AND operation
            end
            default:; 
        endcase
    end

    7'b0010111: begin //U-type: auipc
        RegWrite = 1;
        ALUSrc = 1;
        ImmSrc = 4; // U-type
        ALUControl = 0; // ADD operation
        ALUSrcPC = 1; // Use PC as SrcA
    end
    endcase

end
endmodule
