// each way in L1 holds a block instead of a single word
// L2 still uses the original cache storage
module cache_line_storage #(
    parameter SET_BITS = 7,
    parameter WORD_BITS = 2,  // 2**2 = 4 words per block
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 32
)(
    input logic clk,
    input logic rst,
    input logic [SET_BITS-1:0] Set,                         // which set to read or write
    input logic [ADDR_WIDTH-SET_BITS-WORD_BITS-3:0] WTag,   // tag (upper address bits) to store on a write       
    input logic [DATA_WIDTH*(2**WORD_BITS)-1:0] WData,      // block to store on a write
    input logic Way,                                        // which way to write
    input logic WE,                                         // write the block when WE is 1
    input logic UNext, UWE,                                 // new LRU value and its WE

    output logic V0, V1,                                    // valid bits of way 0/1
    output logic [ADDR_WIDTH-SET_BITS-WORD_BITS-3:0] Tag0, Tag1, // tags of way 0/1
    output logic [DATA_WIDTH*(2**WORD_BITS)-1:0] Data0, Data1,  // blocks of way 0/1
    output logic U                                              // LRU bit
);
localparam TAG_WIDTH = ADDR_WIDTH - SET_BITS - WORD_BITS - 2;
// number of bits in one block
localparam BLOCK_WIDTH = DATA_WIDTH * (2**WORD_BITS);


// cache is defined as separate arrays where each array is a specifc field with index for a set in cache
logic [2**SET_BITS-1:0]cV0;
logic [2**SET_BITS-1:0]cV1;
logic [TAG_WIDTH-1:0] cTag0[0:2**SET_BITS-1];
logic [TAG_WIDTH-1:0] cTag1[0:2**SET_BITS-1];
logic [BLOCK_WIDTH-1:0] cData0[0:2**SET_BITS-1];
logic [BLOCK_WIDTH-1:0] cData1[0:2**SET_BITS-1];
logic  [2**SET_BITS-1:0]cU;

//asynchronous read
// set picks one entry out of each array
always_comb begin
    V0 = cV0[Set];
    V1 = cV1[Set];
    Tag0 = cTag0[Set];
    Tag1 = cTag1[Set];
    Data0 = cData0[Set];
    Data1 = cData1[Set];
    U = cU[Set];
end

//sychronous write
always_ff @(posedge clk) begin
    if (rst) begin
        // resets V and U bits to 0 for each set
        cV0 <= '0;
        cV1 <= '0;
        cU <= '0;
    end

    else begin
        if(WE) begin
            if (!Way) begin //writing to way 0
                cV0[Set] <= '1;
                cTag0[Set] <= WTag;
                cData0[Set] <= WData;
            end
            else begin //writing to way 1
                cV1[Set] <= '1; //v1
                cTag1[Set] <= WTag;
                cData1[Set] <= WData;
            end
        end

        // LRU bit is updated separately
        if (UWE) begin
            cU[Set] <= UNext;
        end
    end
end

endmodule