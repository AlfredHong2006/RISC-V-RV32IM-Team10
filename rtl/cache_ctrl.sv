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

endmodule

