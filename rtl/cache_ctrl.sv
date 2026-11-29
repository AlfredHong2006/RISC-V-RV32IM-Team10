// the decision logic of the L1 data cache

module cache_ctrl #(
    parameter SET_BITS = 9,
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 32,
    parameter TAG_BITS = DATA_WIDTH - SET_BITS - 2
)(
    input logic                  clk,
    input logic                  rst,

    // inputs from the memory stage
    input logic [ADDR_WIDTH-1:0] A,
    input logic                  Req,
    input logic                  WE,
    input logic [DATA_WIDTH-1:0] WD,

    // inputs from L2
    input logic [DATA_WIDTH-1:0] L2RD,
    input logic                  L2Ready,

    // outputs to the memory stage
    output logic [DATA_WIDTH-1:0] RD,
    output logic                  Ready,

    // outputs to L2
    output logic [ADDR_WIDTH-1:0] L2A,
    output logic                  L2Req,
    output logic                  L2WE,
    output logic [DATA_WIDTH-1:0] L2WD,

    // outputs to hazard unit
    output logic                  MemStall
);

// internal memory location logic
logic [SET_BITS-1:0]   Set;
logic [TAG_BITS-1:0]   Tag;

// storage read
logic                  V0, V1;
logic [TAG_BITS-1:0]   Tag0, Tag1;
logic [DATA_WIDTH-1:0] Data0, Data1;
logic U;

// storage write
logic [DATA_WIDTH-1:0] WData;
logic                  Way;
logic                  StorageWE;
logic                  UWE, UNext;

// logic
logic                  Hit0, Hit1, Hit;
logic [DATA_WIDTH-1:0] HitD;
logic                  ReplaceWay;
logic                  Done;

// instantiating the cache storage
cache_storage #(
    .SET_BITS(SET_BITS)
) cache_storage (
    .clk(clk),
    .rst(rst),
    .Set(Set),
    .WTag(Tag),
    .WData(WData),
    .Way(Way),
    .WE(StorageWE),
    .UWE(UWE),
    .UNext(UNext),
    .V0(V0),
    .V1(V1),
    .Tag0(Tag0),
    .Tag1(Tag1),
    .Data0(Data0),
    .Data1(Data1),
    .U(U)
);

assign Set = A[SET_BITS+1:2];
assign Tag = A[ADDR_WIDTH-1:SET_BITS+2];

// check which tag hits if any
assign Hit0 = V0 && (Tag0 == Tag);
assign Hit1 = V1 && (Tag1 == Tag);
assign HitD = Hit1 ? Data1 : Data0;
assign Hit = Hit0 || Hit1;

// check if empty and replace if empty first
always_comb begin
    if (!V0) begin
        ReplaceWay = 1'b0;  // way 0 empty
    end

    else if (!V1) begin 
        ReplaceWay = 1'b1;  // way 1 empty
    end
    
    else begin 
        ReplaceWay = U;  // both full; the LRU way
    end
end

// memory stage and L2
assign Ready = Hit || L2Ready;
assign RD = Hit ? HitD : L2RD;
assign MemStall = Req && !Ready;

assign L2Req = Req && !Hit;
assign L2A = A;
assign L2WD = WD;
assign L2WE = Req && WE && Ready;  // only once the merged word is correct

// writing into the storage
assign Done = Req && Ready;
assign Way = Hit ? Hit1 : ReplaceWay;

// store hit or fill on any miss
always_comb begin
    if (!Done) begin 
        StorageWE = 1'b0;   
    end

    else if (WE) begin
        StorageWE = 1'b1;   
    end

    else if (!Hit) begin 
         StorageWE = 1'b1;   
    end
    
    else begin 
        StorageWE = 1'b0;  
    end
end  

always_comb begin
    if (WE) begin 
        WData = WD;
    end

    else begin 
        WData = L2RD;
    end
end

assign UWE = Done;
assign UNext = !Way;   // the LRU is the way we did not just use

endmodule

