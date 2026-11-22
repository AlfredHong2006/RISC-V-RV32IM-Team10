module top #(
    DATA_WIDTH = 32
) (
    input   logic clk,
    input   logic rst,
    output  logic [DATA_WIDTH-1:0] a0    
);
/* verilator lint_on UNUSEDSIGNAL */
    logic [DATA_WIDTH-1:0] pc_current, pc_next, pc_plus4, pc_target;
    logic [DATA_WIDTH-1:0] instr;
    logic [DATA_WIDTH-1:0] imm_ext;
    logic [DATA_WIDTH-1:0] rd1, rd2, alu_op2, alu_out;
    logic [2:0] alu_control;
    logic reg_write, alu_src, pcsrc, zero;
    logic [1:0] imm_src;

    // 1. Program Counter
    pc pc_inst (
        .clk(clk),
        .rst(rst),
        .PCSrc(pcsrc),
        .ImmExt(imm_ext),
        .PC(pc_current)
    );

    // 2. Instruction Memory
    insmem insmem_inst (
        .addr(pc_current),
        .instr(instr)
    );

    // 3. Control Unit
    control control_inst (
        .instr(instr),
        .Zero(zero),
        .RegWrite(reg_write),
        .ALUControl(alu_control),
        .ALUSrc(alu_src),
        .ImmSrc(imm_src),
        .PCSrc(pcsrc)
    );

    // 4. Register File
    regfile regfile_inst (
        .clk(clk),
        .AD1(instr[19:15]),
        .AD2(instr[24:20]),
        .AD3(instr[11:7]),
        .WD3(alu_out),
        .WE3(reg_write),
        .RD1(rd1),
        .RD2(rd2),
        .a0(a0)
    );

    // 5. Sign Extension
    signext signext_inst (
        .instr(instr),
        .ImmSrc(imm_src),
        .ImmExt(imm_ext)
    );

    // 6. ALU Source Multiplexer
    mux alu_src_mux (
        .in0(rd2),
        .in1(imm_ext),
        .sel(alu_src),
        .out(alu_op2)
    );

    // 7. ALU
    alu alu_inst (
        .ALUop1(rd1),
        .ALUop2(alu_op2),
        .ALUctrl(alu_control),
        .ALUout(alu_out),
        .EQ(zero)
    );

endmodule
/* verilator lint_on UNUSEDSIGNAL */