module cache_storage #(
    parameter SET_BITS = 9,
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 32
)(
    input logic clk,
    input logic rst,
    input logic [SET_BITS-1:0] Set,
    input logic [ADDR_WIDTH-SET_BITS-3:0] WTag,
    input logic [DATA_WIDTH-1:0] WData,
    input logic way,
    input logic WE,
    input logic UNext, UWE,

    output logic V0, V1,
    output logic [ADDR_WIDTH-SET_BITS-3:0] Tag0, Tag1,
    output logic [DATA_WIDTH-1:0] Data0, Data1,
    output logic U
);

localparam TAG_WIDTH = ADDR_WIDTH - SET_BITS -2;
localparam SET_WIDTH = 2*DATA_WIDTH + 2*TAG_WIDTH +3;

logic [SET_WIDTH-1:0] cache[0:2**SET_BITS-1];


//asynchronous read
always_comb begin
    V0 = cache[Set][SET_WIDTH-1];
    V1 = cache[Set][SET_WIDTH/2];
    Tag0 = cache[Set][SET_WIDTH-2:SET_WIDTH-2-TAG_WIDTH];
    Tag1 = cache[Set][SET_WIDTH/2-1:SET_WIDTH/2-1-TAG_WIDTH];
    Data0 = cache[Set][SET_WIDTH-2-TAG_WIDTH:SET_WIDTH/2-1];
    Data1 = cache[Set][SET_WIDTH/2-1-TAG_WIDTH:1];
    U = cache[Set][0];
end

//sychronous write
always_ff @(posedge clk) begin
    if (rst) begin
        for (int i = 0; i < 2**SET_BITS; i++) begin
            cache[i] = '0;
        end
    end

    else begin 
        if(WE) begin
            if (!way) begin
                cache[Set][SET_WIDTH-1] <= '1; //v0
                cache[Set][SET_WIDTH-2:SET_WIDTH-2-TAG_WIDTH] <= WTag;
             cache[Set][SET_WIDTH-2-TAG_WIDTH:SET_WIDTH/2-1] <= WData;
            end
            else begin
                cache[Set][SET_WIDTH/2] <= '1; //v1
                cache[Set][SET_WIDTH/2-1:SET_WIDTH/2-1-TAG_WIDTH] <= WTag;
                cache[Set][SET_WIDTH/2-1-TAG_WIDTH:1] <= WData;
            end
        end

        if (UWE) begin
            cache[Set][0] <= UNext;
        end
    end
end

endmodule






