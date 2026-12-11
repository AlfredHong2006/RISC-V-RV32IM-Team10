// hazard unit for the 5-stage pipeline


module hazard (
    input logic [4:0] Rs1D,                    // source 1 of the instr in Decode from FD reg: instr[19:15]
    input logic [4:0] Rs2D,                    // source 2 of the instr in Decode from FD reg: instr[24:20]
    input logic [4:0] Rs1E,                    // source 1 of the instr in Execute  (carried in DE reg)
    input logic [4:0] Rs2E,                    // source 2 of the instr in Execute  (carried in DE reg)
    input logic [4:0] RdE,                     // destination of the instr in Execute   (DE reg)
    input logic [4:0] RdM,                     // destination of the instr in Memory    (EM reg)
    input logic [4:0] RdW,                     // destination of the instr in Writeback (MW reg)
    input logic       RegWriteM, 
    input logic       RegWriteW,
    input logic [1:0] ResultSrcE,              // instruction in execute is a load?
    input logic       PCSrcE, // fed mispredictE from the branch predictor; flushes only when the guess was wrong
    input logic MemStall,

    output logic [1:0] ForwardAE,
    output logic [1:0] ForwardBE,
    output logic       Stall,
    output logic       Flush,
    output logic Freeze
);

logic LoadE;

assign Freeze = MemStall;

always_comb begin
    ForwardAE = 0;

    if ((Rs1E == RdM) && RegWriteM && (Rs1E != 0)) begin
        ForwardAE = 2'b10;
    end

    else if ((Rs1E == RdW) && RegWriteW && (Rs1E != 0)) begin
        ForwardAE = 2'b01;
    end
end

always_comb begin
    ForwardBE = 0;

    if ((Rs2E == RdM) && RegWriteM && (Rs2E != 0)) begin
        ForwardBE = 2'b10;
    end
    
    else if ((Rs2E == RdW) && RegWriteW && (Rs2E != 0)) begin
        ForwardBE = 2'b01;
    end
end

assign LoadE = (ResultSrcE == 2'b01);
assign Stall = LoadE && (RdE != 0) && ((Rs1D == RdE) || (Rs2D == RdE));
assign Flush = PCSrcE;

endmodule

