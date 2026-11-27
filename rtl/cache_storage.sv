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
// localparam SET_WIDTH = 2*DATA_WIDTH + 2*TAG_WIDTH +3;

// logic [SET_WIDTH-1:0] cache[0:2**SET_BITS-1];

logic [0:0] cV0[0:2**SET_BITS-1];
logic [0:0] cV1[0:2**SET_BITS-1];
logic [TAG_WIDTH-1:0] cTag0[0:2**SET_BITS-1];
logic [TAG_WIDTH-1:0] cTag1[0:2**SET_BITS-1];
logic [DATA_WIDTH-1:0] cData0[0:2**SET_BITS-1];
logic [DATA_WIDTH-1:0] cData1[0:2**SET_BITS-1];
logic [0:0] cU[0:2**SET_BITS-1];    


//asynchronous read
always_comb begin
    V0 = cV0[Set];
    V1 = cV1[Set];
    U = cU[Set];
end

//sychronous write
always_ff @(posedge clk) begin
    if (rst) begin
        for (int i = 0; i < 2**SET_BITS; i++) begin
            cV0[i] = '0;
            cV1[i] = '0;
            cTag0[i] = '0;
            cTag1[i] = '0;
            cData0[i] = '0;
            cData1[i] = '0;
            cU[i] = '0;
        end
    end

    else begin 
        if(WE) begin
            if (!way) begin
                cV0[Set] <= '1;
                cTag0[Set] <= WTag;
                cData0[Set] <= WData;
            end
            else begin
                cV1[Set] <= '1; //v1
                cTag1[Set] <= WTag;
                cData1[Set] <= WData;
            end
        end

        if (UWE) begin
            cU[Set] <= UNext;
        end
    end
end

endmodule

