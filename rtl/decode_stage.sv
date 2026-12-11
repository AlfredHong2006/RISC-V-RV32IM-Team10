module decode_stage #(
    parameter DATA_WIDTH = 32
)(
    // clk
    input logic clk,

    // inputs from FD
    input logic[DATA_WIDTH-1:0] pc_in,
    input logic[DATA_WIDTH-1:0] instr_in,

    // inputs from writeback stage
    input logic reg_write_en_wb,
    input logic[4:0] rd_wb,
    input logic[DATA_WIDTH-1:0] wb_data,

    // outputs to DE
    output logic [DATA_WIDTH-1:0]  pc_out,
    output logic [DATA_WIDTH-1:0]  rd1_out,
    output logic [DATA_WIDTH-1:0]  rd2_out,
    output logic [DATA_WIDTH-1:0]  imm_out,
    output logic reg_write_out,
    output logic [3:0] alu_control_out,
    output logic alu_src_out,
    output logic [1:0] result_src_out,
    output logic mem_write_out,
    output logic branch_out,
    output logic jump_out,
    output logic jalr_out,
    output logic [4:0] rs1_out,
    output logic [4:0] rs2_out,
    output logic [4:0] rd_out,
    output logic [2:0] funct3_out,
    output logic [DATA_WIDTH-1:0] a0,
    output logic muldiv_out,
    output logic alu_src_pc_out
);

    logic [4:0] rs1;
    logic [4:0] rs2;
    logic [4:0] rd;
    logic [2:0] imm_src;

    // instruction bits
    assign rs1     = instr_in[19:15];
    assign rs2     = instr_in[24:20];
    assign rd      = instr_in[11:7];

    assign pc_out  = pc_in;
    assign rs1_out = rs1;
    assign rs2_out = rs2;
    assign rd_out  = rd;
    assign funct3_out = instr_in[14:12];

    // instantiating control unit
    control unit_control(
        .instr      (instr_in),
        .RegWrite   (reg_write_out),
        .ALUControl (alu_control_out),
        .ALUSrc     (alu_src_out),
        .ImmSrc     (imm_src),
        .ResultSrc  (result_src_out),
        .MemWrite   (mem_write_out),
        .Branch     (branch_out),
        .Jump       (jump_out),
        .Jalr       (jalr_out),
        .MulDiv     (muldiv_out),
        .ALUSrcPC   (alu_src_pc_out)
    );

    // instantiating register file
    regfile unit_regfile(
        .clk (clk),
        .WE3 (reg_write_en_wb),
        .AD1  (rs1),
        .AD2  (rs2),
        .AD3  (rd_wb),
        .WD3 (wb_data),
        .RD1 (rd1_out),
        .RD2(rd2_out),
        .a0(a0)
    );

    // instantiating sign extender
    signext #(
        .DATA_WIDTH(DATA_WIDTH)
    ) unit_signext(
        .instr (instr_in),
        .ImmSrc (imm_src),
        .ImmExt (imm_out)
    );

endmodule
