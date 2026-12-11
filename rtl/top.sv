module top #(
    DATA_WIDTH = 32
) (
    input   logic clk,
    input   logic rst,
/* verilator lint_off UNUSED */
    input logic trigger, //used by the testbench
/* verilator lint_on UNUSED */
    output  logic [DATA_WIDTH-1:0] a0,  

    // performance counters extension (read by testbnch)
    output logic [31:0] cycles,
    output logic [31:0] instret,
    output logic [31:0] flushes,
    output logic [31:0] loaduse_stalls,
    output logic [31:0] freeze_cycles,
    output logic [31:0] branches,
    output logic [31:0] taken,
    output logic [31:0] mem_accesses,
    output logic [31:0] cache_misses,
    output logic [31:0] l2_misses

);

    //F

    logic [DATA_WIDTH-1:0] PCF;
    logic [DATA_WIDTH-1:0] PCPlus4F;
    logic [DATA_WIDTH-1:0] InstrF;

    //D

    logic [DATA_WIDTH-1:0] RD1D;
    logic [DATA_WIDTH-1:0] RD2D;
    logic [DATA_WIDTH-1:0] PCD;
    logic [DATA_WIDTH-1:0] InstrD;
    logic [DATA_WIDTH-1:0]ImmExtD;
    logic [DATA_WIDTH-1:0] PCPlus4D;
    logic [DATA_WIDTH-1:0]PCDout; //For Decode_stage logic

    logic [4:0]RdD;
    logic [4:0]Rs1D;
    logic [4:0]Rs2D;

    logic [2:0] Funct3D;

    logic [3:0]ALUControlD;

    logic [1:0] ResultSrcD;

    logic RegWriteD;
    logic MemWriteD;
    logic JumpD;
    logic BranchD;
    logic JalrD;
    logic ALUSrcD;
    logic MulDivD;
    logic ALUSrcPCD;

    //E

    logic [DATA_WIDTH-1:0] RD1E;
    logic [DATA_WIDTH-1:0] RD2E;
    logic [DATA_WIDTH-1:0] PCE;
    logic [DATA_WIDTH-1:0]ImmExtE;
    logic [DATA_WIDTH-1:0] PCPlus4E;
    logic [DATA_WIDTH-1:0] PCTargetE;
    logic [DATA_WIDTH-1:0] ALUResultE;
    logic [DATA_WIDTH-1:0] WriteDataE;

    logic [4:0]RdE;
    logic [4:0]Rs1E;
    logic [4:0]Rs2E;

    logic [2:0] Funct3E;
    logic [3:0]ALUControlE;

    logic [1:0] ResultSrcE;

    logic RegWriteE;
    logic MemWriteE;
    logic JumpE;
    logic BranchE;
    logic JalrE;
    logic ALUSrcE;
    logic PCSrcE;
    logic MulDivE;
    logic ALUSrcPCE;

    //M

    logic [DATA_WIDTH-1:0] PCPlus4M;
    logic [DATA_WIDTH-1:0] ALUResultM;
    logic [DATA_WIDTH-1:0] WriteDataM;
    logic[DATA_WIDTH-1:0] ReadDataM;

    logic [4:0]RdM;
    logic [2:0] Funct3M;
    logic [1:0] ResultSrcM;

    logic RegWriteM;
    logic MemWriteM;
    logic MemStall;
    logic L2Miss;

    //W

    logic [DATA_WIDTH-1:0] PCPlus4W;
    logic [DATA_WIDTH-1:0] ALUResultW;
    logic[DATA_WIDTH-1:0] ReadDataW;
    logic[DATA_WIDTH-1:0] ResultW;

    logic [4:0]RdW;
    logic [1:0] ResultSrcW;

    logic RegWriteW;

    //hazard unit

    logic [1:0]ForwardAE;
    logic [1:0] ForwardBE;
    logic Stall;
    logic Flush;
    logic Freeze;

    // branch predictor unit
    logic PredTakenF;
    logic PredTakenD;
    logic PredTakenE;
    logic [DATA_WIDTH-1:0] PredTargetF;
    logic [DATA_WIDTH-1:0] PredTargetD;
    logic [DATA_WIDTH-1:0] PredTargetE;
    logic [1:0] RasSpF;
    logic [1:0] RasSpD;
    logic [1:0] RasSpE;
    logic MispredictE;
    logic [DATA_WIDTH-1:0] PCCorrectE;

fetch fetch(
    .clk(clk),
    .rst(rst),
    .Stall(Stall | Freeze),

    .MispredictE(MispredictE),
    .PCCorrectE(PCCorrectE),
    .PredTakenF(PredTakenF),
    .PredTargetF(PredTargetF),

    .PCF(PCF),
    .PCPlus4F(PCPlus4F),
    .InstrF(InstrF)
);

// pipe_fd and pipe_de - wait for ridhima

decode_stage decode_stage(

    .clk(clk),
    .pc_in(PCD),
    .instr_in(InstrD),
    .reg_write_en_wb(RegWriteW),
    .rd_wb(RdW),
    .wb_data(ResultW),
    .pc_out(PCDout),
    .rd1_out(RD1D),
    .rd2_out(RD2D),
    .imm_out(ImmExtD),
    .reg_write_out(RegWriteD),
    .alu_control_out(ALUControlD),
    .alu_src_out(ALUSrcD),

    .result_src_out(ResultSrcD),
    .mem_write_out(MemWriteD),
    .branch_out(BranchD),
    .jump_out(JumpD),
    .jalr_out(JalrD),
    .rs1_out(Rs1D),
    .rs2_out(Rs2D),
    .rd_out(RdD),
    .funct3_out(Funct3D),
    .a0(a0),
    .muldiv_out(MulDivD),
    .alu_src_pc_out(ALUSrcPCD)

);

execute execute(
    .JumpE(JumpE),
    .BranchE(BranchE),
    .ALUControlE(ALUControlE),
    .ALUSrcE(ALUSrcE),
    .RD1E(RD1E),
    .RD2E(RD2E),
    .PCE(PCE),
    .ImmExtE(ImmExtE),
    .JalrE(JalrE),
    .Funct3E(Funct3E),
    .ForwardAE(ForwardAE),
    .ForwardBE(ForwardBE),
    .ALUResultM(ALUResultM),
    .ResultW(ResultW),
    .ALUResultE(ALUResultE),
    .WriteDataE(WriteDataE),
    .PCTargetE(PCTargetE),
    .PCSrcE(PCSrcE),
    .MulDivE(MulDivE),
    .ALUSrcPCE(ALUSrcPCE)

);

memory memory(
    .clk(clk),
    .MemWriteM(MemWriteM),
    .ALUResultM(ALUResultM),
    .WriteDataM(WriteDataM),
    .ReadDataM(ReadDataM),
    .rst(rst),
    .ResultSrcM(ResultSrcM),
    .Funct3M(Funct3M),
    .MemStall(MemStall)
    .MemStall(MemStall),
    .L2Miss(L2Miss)
);

writeback writeback(
    .ResultSrcW(ResultSrcW),
    .PCPlus4W(PCPlus4W),
    .ReadDataW(ReadDataW),
    .ALUResultW(ALUResultW),
    .ResultW(ResultW)
);

pipe_em pipe_em(
    .clk(clk),
    .rst(rst),
    .ALUResultE((ALUResultE)),
    .WriteDataE((WriteDataE)),
    .PCPlus4E(PCPlus4E),
    .RdE(RdE),
    .ResultSrcE(ResultSrcE),
    .MemWriteE(MemWriteE),
    .RegWriteE(RegWriteE),
    .ALUResultM(ALUResultM),
    .Funct3E(Funct3E),
    .WriteDataM(WriteDataM),
    .PCPlus4M(PCPlus4M),
    .RdM(RdM),
    .ResultSrcM(ResultSrcM),
    .MemWriteM(MemWriteM),
    .RegWriteM(RegWriteM),
    .Funct3M(Funct3M),
    .en(!Freeze)
);

pipe_mw pipe_mw(
    .clk(clk),
    .rst(rst),
    .ALUResultM((ALUResultM)),
    .ReadDataM(ReadDataM),
    .PCPlus4M(PCPlus4M),
    .RdM(RdM),
    .ResultSrcM(ResultSrcM),
    .RegWriteM(RegWriteM),

    .ALUResultW(ALUResultW),
    .ReadDataW(ReadDataW),
    .PCPlus4W(PCPlus4W),
    .RdW(RdW),
    .ResultSrcW(ResultSrcW),
    .RegWriteW(RegWriteW),
    .en(!Freeze)
);

pipe_fd pipe_fd( //hold D on load-stall, clear instruction for branch/jump
    .clk(clk),
    .rst(rst),
    .en(!(Stall | Freeze)), //load use stall: stop
    .clr(Flush & !Freeze), //clear FD on branch flush but not if it's frozen

    .PCF(PCF),
    .PCPlus4F(PCPlus4F),
    .InstrF(InstrF),

    .PCD(PCD),
    .PCPlus4D(PCPlus4D),
    .InstrD(InstrD),

    .PredTakenF(PredTakenF),
    .PredTargetF(PredTargetF),
    .RasSpF(RasSpF),
    .PredTakenD(PredTakenD),
    .PredTargetD(PredTargetD),
    .RasSpD(RasSpD)
);

pipe_de pipe_de(//E Entry Flush, and on stall: D is held not executed.
    .clk(clk),
    .rst(rst),
    .clr(Stall | Flush),
    .en(!Freeze),

    .PCD(PCDout),
    .PCPlus4D(PCPlus4D),
    .RD1D(RD1D),
    .RD2D((RD2D)),
    .ImmExtD(ImmExtD),
    .Rs1D(Rs1D),
    .Rs2D(Rs2D),
    .RdD(RdD),
    .RegWriteD(RegWriteD),
    .ResultSrcD(ResultSrcD),
    .MemWriteD(MemWriteD),
    .BranchD(BranchD),
    .JumpD(JumpD),
    .JalrD(JalrD),
    .ALUSrcD(ALUSrcD),
    .ALUControlD(ALUControlD),
    .Funct3D(Funct3D),
    .MulDivD(MulDivD),
    .ALUSrcPCD(ALUSrcPCD),

    .PCE(PCE),
    .PCPlus4E(PCPlus4E),
    .RD1E(RD1E),
    .RD2E(RD2E),
    .ImmExtE((ImmExtE)),
    .Rs1E(Rs1E),
    .Rs2E(Rs2E),
    .RdE((RdE)),
    .RegWriteE(RegWriteE),
    .ResultSrcE(ResultSrcE),
    .MemWriteE(MemWriteE),
    .BranchE(BranchE),
    .JumpE(JumpE),
    .JalrE(JalrE),
    .ALUSrcE(ALUSrcE),
    .ALUControlE(ALUControlE),
    .Funct3E(Funct3E),
    .MulDivE(MulDivE),
    .ALUSrcPCE(ALUSrcPCE)

    .PredTakenD(PredTakenD),
    .PredTargetD(PredTargetD),
    .RasSpD(RasSpD),
    .PredTakenE(PredTakenE),
    .PredTargetE(PredTargetE),
    .RasSpE(RasSpE)

);

// hazard unit wiring
hazard hazard(
    .Rs1D(Rs1D),
    .Rs2D(Rs2D),
    .Rs1E(Rs1E),
    .Rs2E(Rs2E),
    .RdE(RdE),
    .RdM(RdM),
    .RdW(RdW),
    .RegWriteM(RegWriteM),
    .RegWriteW(RegWriteW),
    .ResultSrcE(ResultSrcE),
    .PCSrcE(MispredictE),
    .ForwardAE(ForwardAE),
    .ForwardBE(ForwardBE),
    .Stall(Stall),
    .Flush(Flush),
    .MemStall(MemStall),
    .Freeze(Freeze)
);

// performance counters wiring
perf_counts perf_counts(
    .clk(clk),
    .rst(rst),

    .RegWriteE(RegWriteE),
    .MemWriteE(MemWriteE),
    .BranchE(BranchE),
    .JumpE(JumpE),
    .PCSrcE(PCSrcE),
    .Flush(Flush),
    .Stall(Stall),
    .Freeze(Freeze),

    .MemWriteM(MemWriteM),
    .ResultSrcM(ResultSrcM),
    .MemStall(MemStall),
    .L2Miss(L2Miss),

    .cycles(cycles),
    .instret(instret),
    .flushes(flushes),
    .loaduse_stalls(loaduse_stalls),
    .freeze_cycles(freeze_cycles),
    .branches(branches),
    .taken(taken),
    
    .mem_accesses(mem_accesses),
    .cache_misses(cache_misses),
    .l2_misses(l2_misses)
);

// branch predictor wiring
branch_predictor branch_predictor(
    .clk(clk),
    .rst(rst),

    // fetch
    .PCF(PCF),
    .PCPlus4F(PCPlus4F),
    .Stall(Stall),
    .Freeze(Freeze),
    .PredTakenF(PredTakenF),
    .PredTargetF(PredTargetF),
    .RasSpF(RasSpF),

    // execute
    .PCE(PCE),
    .PCPlus4E(PCPlus4E),
    .PCTargetE(PCTargetE),
    .PCSrcE(PCSrcE),
    .BranchE(BranchE),
    .JumpE(JumpE),
    .JalrE(JalrE),
    .RdE(RdE),
    .Rs1E(Rs1E),
    .PredTakenE(PredTakenE),
    .PredTargetE(PredTargetE),
    .RasSpE(RasSpE),
    .MispredictE(MispredictE),
    .PCCorrectE(PCCorrectE)
);

endmodule

