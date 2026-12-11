module branch_predictor #(
    parameter ENABLE = 1,
    parameter RAS_EN = 1,
    parameter DEPTH_BITS = 2  
)(
    input logic clk,
    input logic rst,

    // fetch
    input logic [31:0] PCF,
    input logic [31:0] PCPlus4F,
    input logic Stall,  
    input logic Freeze, 

    output logic PredTakenF, // predict taken?
    output logic [31:0] PredTargetF, // where to go if taken
    output logic [DEPTH_BITS-1:0] RasSpF, // stack pointer snapshot, travels down the pipe

    // execute 
    input logic [31:0] PCE,
    input logic [31:0] PCPlus4E,
    input logic [31:0] PCTargetE, 
    input logic PCSrcE, 
    input logic BranchE,
    input logic JumpE,
    input logic JalrE,
    input logic [4:0] RdE,
    input logic [4:0] Rs1E,

    // what was predicted for this instruction back in fetch 
    input logic PredTakenE,
    input logic [31:0] PredTargetE,
    input logic [DEPTH_BITS-1:0] RasSpE,

    output logic MispredictE, // goes to hazard unit and fetch mux
    output logic [31:0] PCCorrectE // where fetch should really go after a mispredict
);

// internal signals + instances
// BTB outputs 
logic HitF;
logic [31:0] BtbTargetF;
logic [1:0] CtrF;
logic [1:0] TypeF;

// RAS outputs 
logic [31:0] TopF;

// fetch control for the stack
logic AdvanceF; // fetch really moves on this cycle
logic PushF;
logic PopF;

// execute
logic IsCallE;
logic IsRetE;
logic [1:0] TypeE;
logic UpdEnE;

// raw prediction before the ENABLE switch
logic RawTakenF;
logic [31:0] RawTargetF;
logic RawPushF;
logic RawPopF;

btb btb(
    .clk(clk),
    .rst(rst),
    .PCF(PCF),
    .HitF(HitF),
    .TargetF(BtbTargetF),
    .CtrF(CtrF),
    .TypeF(TypeF),
    .PCE(PCE),
    .UpdEnE(UpdEnE),
    .TakenE(PCSrcE),
    .TargetE(PCTargetE),
    .TypeE(TypeE)
);

ras ras_u(
    .clk(clk),
    .rst(rst),
    .PushF(PushF),
    .PopF(PopF),
    .PushAddrF(PCPlus4F),
    .TopF(TopF),
    .SpF(RasSpF),
    .RestoreE(MispredictE & !Freeze),
    .RestoreSpE(RasSpE),
    .RestorePushE(IsCallE),
    .RestorePopE(IsRetE),
    .RestoreAddrE(PCPlus4E)
);

// prediction in fetch
// not stalled, not frozen, and not about to be flushed by a mispredict
assign AdvanceF = !(Stall | Freeze) & !MispredictE;

always_comb begin
    // defaults
    RawTakenF = 1'b0;
    RawTargetF = BtbTargetF;
    RawPushF = 1'b0;
    RawPopF = 1'b0;

    if(HitF) begin
        case(TypeF)
            2'b00: RawTakenF = CtrF[1];
            2'b01: RawTakenF = 1'b1;
            2'b10: begin
                RawTakenF = 1'b1;
                RawPushF = 1'b1;
            end 
            2'b11: begin
                RawTakenF = 1'b1;
                RawTargetF = RAS_EN ? TopF : BtbTargetF; // RAS_EN is for debugging and checking whether the code is faster with the return address stack
                RawPopF = 1'b1;
            end

            default:;
        endcase
    end
end

// work out the type in execute
// return is just a jump to a resistor value instruction, and the return address is always stored in ra
assign IsRetE = JalrE & (Rs1E == 5'd1) & (RdE == 5'd0);
assign IsCallE = JumpE & (RdE == 5'd1);

always_comb begin
    if(IsRetE) TypeE = 2'b11;
    else if(IsCallE) TypeE = 2'b10;
    else if(JumpE) TypeE = 2'b01; 
    else TypeE = 2'b00;
end

// mispredict check in execute
assign MispredictE = (PCSrcE != PredTakenE) | (PCSrcE & PredTakenE & (PCTargetE != PredTargetE));
assign PCCorrectE = PCSrcE ? PCTargetE : PCPlus4E;

// updating the btb for every branch/jump that is taken
assign UpdEnE = (BranchE | JumpE) & !Freeze;

assign PredTakenF = ENABLE ? RawTakenF : 1'b0;
assign PredTargetF = RawTargetF;

// only push/pop when fetch moves on and if the predictor and stack are on
assign PushF = (ENABLE && RAS_EN) ? (RawPushF & AdvanceF) : 1'b0;  
assign PopF = (ENABLE && RAS_EN) ? (RawPopF  & AdvanceF) : 1'b0; 
endmodule
