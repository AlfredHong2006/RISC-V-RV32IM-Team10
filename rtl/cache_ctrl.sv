// the decision logic of the L1 data cache
// extension implements 4 word blocks which are fetched on a miss and stored
 
module cache_ctrl #(
    parameter SET_BITS = 7,
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 32,
    parameter WORD_BITS = 2,
    parameter TAG_BITS = DATA_WIDTH - SET_BITS - WORD_BITS - 2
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
 
localparam WORDS_PER_BLOCK = 2**WORD_BITS;
localparam BLOCK_BITS = DATA_WIDTH * WORDS_PER_BLOCK;
 
// internal memory location logic
logic [SET_BITS-1:0]   Set;
logic [TAG_BITS-1:0]   Tag;
logic [WORD_BITS-1:0]  WordInBlock;
 
// storage read
logic                  V0, V1;
logic [TAG_BITS-1:0]   Tag0, Tag1;
logic [BLOCK_BITS-1:0]  Data0, Data1;
logic U;
 
// storage write
logic [BLOCK_BITS-1:0]  WData;
logic                  Way;
logic                  StorageWE;
logic                  UWE, UNext;
 
// logic
logic                  Hit0, Hit1, Hit;
logic [DATA_WIDTH-1:0] HitD;            // the word from the block that was asked for
logic [BLOCK_BITS-1:0]  HitBlockData;   // the whole block that hit
logic                  ReplaceWay;
logic                  Done;
 
 
// fetching an entire block from L2
logic [WORD_BITS-1:0]   WordNumber;      // which word of the block we are asking L2 for 
logic [DATA_WIDTH-1:0]  WordBuf [0:WORDS_PER_BLOCK-2];   // holds the words that already arrived
logic [BLOCK_BITS-1:0]  NewBlock;       // the full block built from the buffer and the last word
logic [BLOCK_BITS-1:0]  OldBlock;    // the old block with the word we are storing swapped in
logic                   OnLastWord;     // asking for the final word of the block
logic                   BlockDone;      // the final word has just arrived, block is complete
 
// instantiating the cache storage
cache_line_storage #(
    .SET_BITS(SET_BITS),
    .WORD_BITS(WORD_BITS)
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
 
assign WordInBlock = A[WORD_BITS+1:2];
assign Set = A[SET_BITS+WORD_BITS+1:WORD_BITS+2];
assign Tag = A[ADDR_WIDTH-1:SET_BITS+WORD_BITS+2];
 
// check which tag hits if any
assign Hit0 = V0 && (Tag0 == Tag);
assign Hit1 = V1 && (Tag1 == Tag);
assign HitBlockData = Hit1 ? Data1 : Data0;
assign Hit = Hit0 || Hit1;
 
// select the requested word from the block
assign HitD = HitBlockData[WordInBlock*DATA_WIDTH +: DATA_WIDTH];
 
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
 
// fetching the block
assign OnLastWord = &WordNumber;     // all ones = the last word (3 for 4 words)
assign BlockDone = Req && !Hit && L2Ready && OnLastWord;
 
always_ff @(posedge clk) begin
    if (rst || Hit || !Req) begin
        WordNumber <= '0;    //start from word 0 next time
    end
 
    else if (L2Ready) begin
        if (!OnLastWord) begin
            WordBuf[WordNumber] <= L2RD;   // keep the word that just arrived
        end
        WordNumber <= WordNumber + 1'b1;    // goes back to 0 after the last word
    end
end
 
// the new block including buffered words and the last word
always_comb begin
    NewBlock = '0;
    for (int i = 0; i < WORDS_PER_BLOCK-1; i++) begin
        NewBlock[i*DATA_WIDTH +: DATA_WIDTH] = WordBuf[i];
    end
    NewBlock[(WORDS_PER_BLOCK-1)*DATA_WIDTH +: DATA_WIDTH] = L2RD;
end
 
// after a store hit swap in only the stored word into the block in cache
always_comb begin
    OldBlock = HitBlockData;
    OldBlock[WordInBlock*DATA_WIDTH +: DATA_WIDTH] = WD;
end
 
// memory stage and L2
assign Ready = Hit;
assign RD = HitD;
assign MemStall = Req && !Ready;
 
assign L2Req = Req && !Hit;
assign L2A = Hit ? A : {A[ADDR_WIDTH-1:WORD_BITS+2], WordNumber, 2'b00};
assign L2WD = WD;
assign L2WE = Req && WE && Ready;  // only once the merged word is correct
 
// writing into the storage
assign Done = Req && Ready;
assign Way = Hit ? Hit1 : ReplaceWay;
 
// store hit or fill on any miss
always_comb begin
    if (BlockDone) begin
        StorageWE = 1'b1;
    end
    else if (Done && WE) begin
        StorageWE = 1'b1;
    end
    else begin 
        StorageWE = 1'b0;   
    end
end
 
always_comb begin
    if (Hit) begin
        WData = OldBlock;
    end
 
    else begin
        WData = NewBlock;
    end
end
   
assign UWE = Done;
assign UNext = !Way;   // the LRU is the way we did not just use
 
endmodule
