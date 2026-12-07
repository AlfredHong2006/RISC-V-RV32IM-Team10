module perf_counts (
    input logic clk,
    input logic rst,

    // from the exec stage
    input logic RegWriteE,
    input logic MemWriteE,
    input logic BranchE,
    input logic JumpE,
    input logic PCSrcE,

    // from the hazard unit
    input logic Flush,
    input logic Stall,
    input logic Freeze,

    // from the mem stage
    input logic MemWriteM,
    input logic [1:0] ResultSrCM,
    input logic MemStall,

    // counts
    output logic [31:0] cycles,
    output logic [31:0] instret,

    // qualitative information for analysis
    output logic [31:0] flushes,
    output logic [31:0] loaduse_stalls,
    output logic [31:0] freeze_cycles,
    output logic [31:0] branches,
    output logic [31:0] taken,
    output logic [31:0] mem_accesses,
    output logic [31:0] cache_misses
);

endmodule
