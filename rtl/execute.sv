//deals with Execute signals

//pipeDE -> (signal) -> Execute -> (signal) -> PipeEM

module execute #(
    parameter DATA_WIDTH = 32
)(



    input logic JumpE,
    input logic BranchE,
    input logic [3:0] ALUControlE,
    input logic ALUSrcE,
    input logic [DATA_WIDTH-1:0] RD1E, //SrcAE
    input logic [DATA_WIDTH-1:0]RD2E, //0 w/mux: SrcBE, RD2E (fowwarding..->) WriteDataE
    input logic[DATA_WIDTH-1:0] PCE,
    input logic [DATA_WIDTH-1:0]ImmExtE,
    input logic JalrE,
    input logic [2:0] Funct3E,
    input logic [1:0]ForwardAE,
    input logic [1:0] ForwardBE,
    input logic [DATA_WIDTH-1:0]ALUResultM,
    input logic [DATA_WIDTH-1:0]ResultW,
    input logic MulDivE,
    input logic ALUSrcPCE,

    output logic [DATA_WIDTH-1:0]ALUResultE,
    output logic [DATA_WIDTH-1:0]WriteDataE,
    output logic [DATA_WIDTH-1:0]PCTargetE,
    output logic PCSrcE
);

logic CondE;//same as ZeroE in the fowarding diagram, Zero:1 when Funct3E is True; 
logic [DATA_WIDTH-1:0]SrcAE;
logic [DATA_WIDTH-1:0] SrcBE ;
logic [DATA_WIDTH-1:0] ALUOutE;
logic [DATA_WIDTH-1:0] MulDivResultE;

assign PCSrcE = JumpE | (BranchE & CondE);

always_comb begin //Forward MuxA
    SrcAE =  0;

    if (ALUSrcPCE) begin
        SrcAE = PCE;
    end else begin
        case (ForwardAE)
        2'b00: SrcAE = RD1E;
        2'b01: SrcAE = ResultW;
        2'b10: SrcAE = ALUResultM; 
        default:;
        endcase
    end
end

always_comb begin //Forward MuxB
    WriteDataE =  0;

    case (ForwardBE)
    2'b00: WriteDataE = RD2E;
    2'b01: WriteDataE = ResultW;
    2'b10: WriteDataE = ALUResultM; 
    default:;
    endcase

end

assign SrcBE = ALUSrcE? ImmExtE: WriteDataE; //Mux after MuxB

alu alu( //port names from the new Spec
    .SrcA(SrcAE),
    .SrcB(SrcBE),
    .ALUControl(ALUControlE),
    .Funct3(Funct3E),
    .ALUResult(ALUOutE),
    .Cond(CondE) //replaces ZeroE
);

muldiv muldiv(
    .SrcA(SrcAE),
    .SrcB(SrcBE),
    .Funct3(Funct3E),
    .MulDivResult(MulDivResultE)
);

assign ALUResultE = MulDivE ? MulDivResultE : ALUOutE;
assign PCTargetE = JalrE? {ALUResultE[31:1], 1'b0}:  PCE + ImmExtE; //from the diagram

endmodule
