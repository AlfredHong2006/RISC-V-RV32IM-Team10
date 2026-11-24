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

    logic [4:0]RdD;
    logic [4:0]Rs1D;
    logic [4:0]Rs2D;

    logic [2:0] Funct3D;

    logic [2:0]ALUControlD;

    logic [1:0] ResultSrcD;

    logic RegWriteD;
    logic MemWriteD;
    logic JumpD;
    logic BranchD;
    logic JalrD;
    logic ALUSrcD;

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
    logic [2:0]ALUControlE;

    logic [1:0] ResultSrcE;

    logic RegWriteE;
    logic MemWriteE;
    logic JumpE;
    logic BranchE;
    logic JalrE;
    logic ALUSrcE;
    logic PCSrcE;

    //M

    logic [DATA_WIDTH-1:0] PCPlus4M;
    logic [DATA_WIDTH-1:0] ALUResultM;
    logic [DATA_WIDTH-1:0] WriteDataM;
    logic[DATA_WIDTH-1:0] ReadDataM;

    logic [4:0]RdM;
    logic [1:0] ResultSrcM;

    logic RegWriteM;
    logic MemWriteM;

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


//Delete Later since there's no hazards
assign ForwardAE = 0;
assign ForwardBE = 0;
assign Stall = 0;
assign Flush = 0;

execute execute(
    .JumpE(JumpE)
);

endmodule

