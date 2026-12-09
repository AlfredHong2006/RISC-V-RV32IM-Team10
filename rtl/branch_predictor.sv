module branch_predictor #(
    parameter ENABLE     = 1,
    parameter RAS_EN     = 1,
    parameter IDX_BITS   = 4, // BTB has 2^IDX_BITS entries
    parameter DEPTH_BITS = 2  // RAS has 2^DEPTH_BITS entries
)(
    input  logic clk,
    input  logic rst,

    input  logic [31:0] PCF,
    input  logic [31:0] PCPlus4F,
    input  logic Stall,  // from hazard unit (load-use)
    input  logic Freeze, // from hazard unit (cache miss)

    output logic PredTakenF,               // predict taken?
    output logic [31:0] PredTargetF,       // where to go if taken
    output logic [DEPTH_BITS-1:0] RasSpF,  // stack pointer snapshot, travels down the pipe

    input  logic [31:0] PCE,
    input  logic [31:0] PCPlus4E,
    input  logic [31:0] PCTargetE,  // real target worked out in Execute
    input  logic PCSrcE,            // real outcome: 1 = taken
    input  logic BranchE,
    input  logic JumpE,
    input  logic JalrE,
    input  logic [4:0] RdE,
    input  logic [4:0] Rs1E,

    // what was predicted for this instruction back in Fetch (carried by pipe_fd / pipe_de)
    input  logic PredTakenE,
    input  logic [31:0] PredTargetE,
    input  logic [DEPTH_BITS-1:0] RasSpE,

    output logic MispredictE,       // goes to hazard unit (RedirectE) and fetch mux
    output logic [31:0] PCCorrectE  // where Fetch should really go after a mispredict
);

// BTB outputs (Fetch)
logic HitF;
logic [31:0] BtbTargetF;
logic [1:0] CtrF;
logic [1:0] TypeF;

// RAS outputs (Fetch)
logic [31:0] TopF;

// Fetch-side control for the stack
logic AdvanceF;  // Fetch really moves on this cycle
logic PushF;
logic PopF;

// Execute-side
logic IsCallE;
logic IsRetE;
logic [1:0] TypeE;
logic UpdEnE;

// raw prediction before the ENABLE switch
logic RawTakenF;
logic [31:0] RawTargetF;
logic RawPushF;
logic RawPopF;

endmodule
