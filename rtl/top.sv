module top #(
    DATA_WIDTH = 32
) (
    input   logic clk,
    input   logic rst,
    output  logic [DATA_WIDTH-1:0] a0    
);
    logic [DATA_WIDTH-1:0] PC, instr, ImmOp, RD1, RD2, ALUop2, ALUout;
    logic [2:0] ALUCtrl;
    logic [1:0] ImmSrc;
    logic EQ, PCSrc, RegWrite, ALUSrc;

    pc #(.WIDTH(DATA_WIDTH)) pc_i (
        .clk(clk), .rst(rst), .PCsrc(PCSrc), .ImmOp(ImmOp), .PC(PC)
    );

    insmem #(.DATA_WIDTH(DATA_WIDTH)) imem_i (
        .addr(PC), .instr(instr)
    );

    control #(.DATA_WIDTH(DATA_WIDTH)) control_i (
        .instr(instr), .EQ(EQ), .RegWrite(RegWrite),
        .ALUCtrl(ALUCtrl), .ALUSrc(ALUSrc),
        .ImmSrc(ImmSrc), .PCSrc(PCSrc)
    );

    signext #(.DATA_WIDTH(DATA_WIDTH)) signext_i (
        .instr(instr), .ImmSrc(ImmSrc), .immnext(ImmOp)
    );

    regfile #(.DATA_WIDTH(DATA_WIDTH)) regfile_i (
        .clk(clk),
        .AD1(instr[19:15]), .AD2(instr[24:20]), .AD3(instr[11:7]),
        .WD3(ALUout), .WE3(RegWrite),
        .RD1(RD1), .RD2(RD2), .a0(a0)
    );

    mux #(.DATA_WIDTH(DATA_WIDTH)) alu_src_mux (
        .in0(RD2), .in1(ImmOp), .sel(ALUSrc), .out(ALUop2)
    );

    alu #(.DATA_WIDTH(DATA_WIDTH)) alu_i (
        .ALUop1(RD1), .ALUop2(ALUop2), .ALUctrl(ALUCtrl),
        .ALUout(ALUout), .EQ(EQ)
    );

endmodule
