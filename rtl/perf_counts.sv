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
    input logic [1:0] ResultSrcM,
    input logic MemStall,
    input logic L2Miss,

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
    output logic [31:0] cache_misses,
    output logic [31:0] l2_misses
);

logic InstrE; // a real instruction is in exec
logic FlushEvt; 
logic BranchEvt;
logic StallEvt;
logic TakenEvt;
logic MemReqM;
logic AccessEvt;
logic MemStallPrev;
logic L1MissEvt;
logic L2MissEvt;

assign InstrE = (RegWriteE | MemWriteE | BranchE | JumpE) & !Freeze;

assign FlushEvt = Flush & !Freeze;
assign BranchEvt = (BranchE | JumpE) & !Freeze;
assign StallEvt = Stall & !Freeze;
assign TakenEvt = PCSrcE & !Freeze;

assign MemReqM = (MemWriteM | (ResultSrcM == 2'b01)); 
assign AccessEvt = MemReqM & !Freeze; 
assign L1MissEvt = MemStall & !MemStallPrev;
assign L2MissEvt = L2Miss;


always_ff @(posedge clk) begin
    if (rst) begin
        flushes <= 32'd0;
        loaduse_stalls <= 32'd0;
        freeze_cycles <= 32'd0;
        branches <= 32'd0;
        taken <= 32'd0;
        mem_accesses <= 32'd0;
        cache_misses <= 32'd0;
        l2_misses <= 32'd0;
        instret <= 32'd0;
        cycles <= 32'd0;
        MemStallPrev <= 1'b0;
    end

    else begin
        cycles <= cycles + 32'd1;

        if(InstrE) instret <= instret + 32'd1;
        if(FlushEvt) flushes <= flushes + 32'd1;
        if(StallEvt) loaduse_stalls <= loaduse_stalls + 32'd1;
        if(MemStall) freeze_cycles <= freeze_cycles + 32'd1;
        if(BranchEvt) branches <= branches + 32'd1;
        if(TakenEvt) taken <= taken + 32'd1;
        if(AccessEvt) mem_accesses <= mem_accesses + 32'd1;
        if(L1MissEvt) cache_misses <= cache_misses + 32'd1;
        if(L2MissEvt) l2_misses <= l2_misses + 32'd1;

        MemStallPrev <= MemStall;
    end
end

endmodule
