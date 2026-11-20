module top #(
    DATA_WIDTH = 32
) (
    input   logic clk,
    input   logic rst,

    output  logic [DATA_WIDTH-1:0] a0    

    

);

    //data
    logic [DATA_WIDTH-1:0] instr;
    logic [DATA_WIDTH-1:0] ImmExt;
    logic [DATA_WIDTH-1:0] RD1;
    logic [DATA_WIDTH-1:0] RD2;
    logic [DATA_WIDTH-1:0] SrcB;
    logic [DATA_WIDTH-1:0] ALUResult;

    //control
    logic [1:0] ImmSrc;
    logic [2:0] ALUControl;
    logic Zero; //flag
    logic RegWrite;
    logic ALUSrc;
    logic PCSrc;

    //PC
    logic [DATA_WIDTH-1:0] PC;
    logic [DATA_WIDTH-1:0] PCPlus4;
    logic [DATA_WIDTH-1:0] PCTarget;
    logic [DATA_WIDTH-1:0] PCNext;

    assign PCPlus4 = PC + 32'd4;
    assign PCTarget = PC + ImmExt;
    assign PCNext = PCSrc ? PCTarget: PCPlus4;


    control control (
        .instr(instr),
        .Zero(Zero),
        .RegWrite(RegWrite),
        .ALUSrc(ALUSrc),
        .ImmSrc(ImmSrc),
        .ALUControl(ALUControl),
        .PCSrc(PCSrc)
    );
    
    signext signext(
    .instr(instr),
    .ImmSrc(ImmSrc),
    .ImmExt(ImmExt)
    );

    insmem insmem (
        .addr(PC),
        .instr(instr)
    );


    pc pc(
        .clk(clk),
        .rst(rst),
        .PCNext(PCNext),
        .PC(PC)
    );

    mux alu_SrcB_mux(
        .in0(RD2),
        .in1(ImmExt),
        .sel(ALUSrc),
        .out(SrcB)
    );

assign RD1 = 32'b0;
assign RD2 = 32'b0;
assign ALUResult = 32'b0;
assign a0 = 32'b0;
assign Zero = 1'b1;

endmodule

