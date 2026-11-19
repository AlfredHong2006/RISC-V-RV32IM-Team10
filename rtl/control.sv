module control #(
    parameter DATA_WIDTH = 32

)(
    /* verilator lint_off UNUSED */ //means to treat the command as stop reporting UNUSED Warning
input logic [DATA_WIDTH-1:0] instr,
/* verilator lint_on UNUSED */
    input logic EQ,
    output logic RegWrite,
    output logic [2:0]  ALUCtrl,
    output logic ALUSrc,
    output logic [1:0]  ImmSrc,
    output logic   PCSrc
    
);

logic [6:0] opcode;
assign opcode = instr[6:0];

always_comb begin
    RegWrite = 1'b0;
    ALUCtrl  = 3'b000;
    ALUSrc   = 1'b0;
    ImmSrc   = 2'b00;
    PCSrc    = 1'b0;

    case(opcode)
    7'b0010011: begin          
        RegWrite = 1'b1;      
        ALUSrc   = 1'b1;    
        ImmSrc   = 2'b00;    
        ALUCtrl  = 3'b000;     
        end
    7'b1100011: begin         
        ImmSrc   = 2'b10;      
        ALUSrc   = 1'b0;      
        ALUCtrl = 3'b001;
        if (EQ) begin
            PCSrc = 0;     
        end
        else begin
            PCSrc = 1;
        end
    end
        default:;

        endcase
    end
endmodule
