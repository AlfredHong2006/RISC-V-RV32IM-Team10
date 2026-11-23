module top #(
    DATA_WIDTH = 32
) (
    input   logic clk,
    input   logic rst,
/* verilator lint_off UNUSED */
    input logic trigger, //used by the testbench
/* verilator lint_on UNUSED */
    output  logic [DATA_WIDTH-1:0] a0    

    

);

    //data
    logic [DATA_WIDTH-1:0] instr;
    logic [DATA_WIDTH-1:0] ImmExt;
    logic [DATA_WIDTH-1:0] RD1;
    logic [DATA_WIDTH-1:0] RD2;
    logic [DATA_WIDTH-1:0] SrcB;
    logic [DATA_WIDTH-1:0] ALUResult;
    logic [DATA_WIDTH-1:0] WriteData;
    logic  MemWrite;
    logic [DATA_WIDTH-1:0] ReadData;

    //control
    logic [2:0] ImmSrc;
    logic [2:0] ALUControl;
    logic Zero; //flag
    logic RegWrite;
    logic ALUSrc;
    logic [1:0] PCSrc;
    logic [1:0]ResultSrc;

    //PC
    logic [DATA_WIDTH-1:0] PC;
    logic [DATA_WIDTH-1:0] PCPlus4;
    logic [DATA_WIDTH-1:0] PCTarget;
    logic [DATA_WIDTH-1:0] PCNext;

    assign PCPlus4 = PC + 32'd4;
    assign PCTarget = PC + ImmExt;
    assign PCNext = PCSrc[1] ? {ALUResult[31:1], 1'b0}: (PCSrc[0] ? PCTarget : PCPlus4);
    //if bit1 = 1 -> jalr -> ALUResult w/ bit0 gone. Else bit0=1: PCTarget, otherwise PCPlus4.

    always_comb begin
        case (ResultSrc)
            2'b00: WriteData=ALUResult; //add/adi
            2'b01: WriteData = ReadData;//lbu
            2'b10:WriteData = PCPlus4;//jalr, jal
            2'b11:WriteData = ImmExt;//lui
        endcase
    end

    //addi: rs1 + imm, jal/jalr: PC + 4


    control control (
        .instr(instr),
        .Zero(Zero),
        .RegWrite(RegWrite),
        .ALUSrc(ALUSrc),
        .ImmSrc(ImmSrc),
        .ALUControl(ALUControl),
        .PCSrc(PCSrc),
        .ResultSrc(ResultSrc),
        .MemWrite(MemWrite)
        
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

    alu alu (
        .SrcA(RD1),
        .SrcB(SrcB),
        .ALUControl(ALUControl),
        .ALUResult(ALUResult),
        .Zero(Zero)

    );

    regfile regfile(
        .clk(clk),
        .AD1(instr[19:15]), //rs1 per RISC-v
        .AD2(instr[24:20]),//rs2
        .AD3(instr[11:7]),//rd
        .WD3(WriteData),
        .WE3(RegWrite),
        .RD1(RD1),
        .RD2(RD2),
        .a0(a0)
    );

    datamem datamem(
        .clk(clk),
        .WE(MemWrite),
        .word(1'b0),
        .A(ALUResult),
        .WD(RD2),
        .RD(ReadData)
    );

endmodule

