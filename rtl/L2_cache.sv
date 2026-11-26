module L2_cache #(
    parameter DATA_WIDTH = 32,
    parameter logic [7:0] N_L2_CYCLE = 8'd2,
    parameter SET_BITS = 11, //L2: 16kb so 163844 = 4096 blocks / 2 = 2048 sets
    parameter TAG_BITS = 30 - SET_BITS

)(

    //towards memory.sv
    input logic clk,
    input logic rst,
    input logic Req,
    input logic WE,
    /*verilator lint_off UNUSED*/
    input logic [DATA_WIDTH-1:0] A,
    /*verilator lint_on UNUSED*/
    input logic [DATA_WIDTH-1:0]WD,
    output logic [DATA_WIDTH-1:0]RD,
    output logic Ready,

    //towards main_memory.sv - Each connects to main_memory
    input logic [DATA_WIDTH-1:0] MemRD,
    input logic MemReady,
    output logic MemReq,
    output logic MemWE, 
    output logic [DATA_WIDTH-1:0] MemA,
    output logic [DATA_WIDTH-1:0] MemWD

);

logic [TAG_BITS-1:0] Tag;
logic [TAG_BITS-1:0] Tag0;
logic [TAG_BITS-1:0] Tag1;
logic [SET_BITS-1:0] Set;
logic V0;
logic V1;
logic U;
logic Way; //updates the line that hit
logic [DATA_WIDTH-1:0]Data0;
logic [DATA_WIDTH-1:0]Data1;
logic [DATA_WIDTH-1:0]WData;
logic UNext;
logic UWE;
logic Hit0;
logic Hit1;
logic Hit;
logic [DATA_WIDTH-1:0]HitD; //output for Mux for 2-way Cache. Inpput: Data0/1, select: Hit1
logic ReplaceWay; //on miss, empty is filled, else U
logic Alloc; //fill: miss arrives from main_memory
logic [7:0]N_L2_Counter;
logic HitReady; //L2 has the word, and the wait is over.
logic StorageWE; //1:Write or fill


//Tag (32-ByteOffset-Set)-> Set (11) -> Byte offset (2)
assign Tag = A[31:SET_BITS+2];
assign Set = A[SET_BITS+1:2];

cache_storage #(
    .SET_BITS(SET_BITS)
)
cache_storage(

    //input to storage
    .clk(clk),
    .rst(rst),
    .Set(Set),
    .WE(StorageWE),
    .Way(Way),
    .WTag(Tag),
    .WData(WData),
    .UWE(UWE),
    .UNext(UNext),

    //output from storage
    .V0(V0),
    .V1(V1),
    .Tag0(Tag0),
    .Tag1(Tag1),
    .Data0(Data0),
    .Data1(Data1),
    .U(U)
);
// Hit: Hit0, Hit1, Hit, HitD
// Victim: ReplaceWay
// Counter: HitReady + the always_ff (copy the shape from main_memory)
// Up: Ready, RD
// Down: MemReq, MemWE, MemA, MemWD
// Storage write: Alloc, StorageWE, Way, WData
// LRU: UWE, UNext

assign Hit0 = V0 && (Tag0 == Tag);
assign Hit1 = V1 && (Tag1 == Tag);
assign Hit = (Hit0 || Hit1);
assign HitD = Hit1 ? Data1: Data0; //mux

assign ReplaceWay = !V0 ? 1'b0: (!V1 ?1'b1: U); //Way0 empty -> 0, else Way1 empty -> 1, Else use U and kick LRU

assign HitReady = Req && Hit && (N_L2_Counter == N_L2_CYCLE);
always_ff @ (posedge clk) begin
    if (HitReady || !(Req && Hit) || rst) 
    N_L2_Counter <= 8'd0;
    else  N_L2_Counter <=  N_L2_Counter + 8'd1;
end

//L2 sends towards up: memory.sv
assign Ready = Hit? HitReady: MemReady ;//Ready if own wait is done otherwise main_memory.sv is done.
assign RD = Hit ? HitD : MemRD; //word: own data, else main_memory.sv data

assign MemReq = Req && !Hit; //L2 doesn't have word -> go to Main memory
assign MemWE = WE;
assign MemA = A;
assign MemWD = WD;


assign Alloc = Req&& !Hit && MemReady; //MM word arrived, and miss -> Allocate
assign StorageWE = WE || Alloc;
assign Way = Hit? Hit1: ReplaceWay; // hit updates the line & miss replaces.
assign WData = WE? WD: MemRD; // store writes own - fill writes Main Memory

assign UWE = (HitReady || Alloc || WE) ;//WE: Update
assign UNext = !Way; // current unused: LRU

endmodule
