//memory stage module

//pipeEM -> (signal) -> Memory -> (signal) -> PipeMW

module memory #(
    parameter DATA_WIDTH = 32
)(
    input logic clk,
    input logic MemWriteM,
    input logic [DATA_WIDTH-1:0]ALUResultM,
    /*verilator lint_off UNUSED */
    input logic [DATA_WIDTH-1:0]WriteDataM,
    /*verilator lint_on UNUSED*/
    input logic rst,
    input logic [1:0] ResultSrcM, //for if the instruction a load

    output logic [DATA_WIDTH-1:0] ReadDataM
);

logic MemReqM; //if load or store, Req = 1
logic [31:0] Word;
logic [31:0] StoredWord; //holds 32 bit going into main memory if changed by sb (bottom 2)
/*verilator lint_off UNUSED */
logic Ready;
/*verilator lint_on UNUSED*/
logic L2MemReq;
logic L2MemWE;
logic L2MemReady;
logic [DATA_WIDTH-1:0] L2MemA;
logic [DATA_WIDTH-1:0] L2MemRD;
logic [DATA_WIDTH-1:0] L2MemWD;

assign MemReqM = MemWriteM | (ResultSrcM == 2'b01); //Load: 2'b01 or store

//store byte
always_comb begin

    case(ALUResultM[1:0])

    2'b00:  StoredWord = {Word[31:8], WriteDataM[7:0]};
    2'b01: StoredWord = {Word[31:16], WriteDataM[7:0], Word[7:0]};
    2'b10:StoredWord = {Word[31:24], WriteDataM[7:0], Word[15:0]};
    2'b11: StoredWord= {WriteDataM[7:0], Word[23:0]};
    endcase

end

//load byte unsinged

always_comb begin
    case(ALUResultM[1:0])
    2'b00:  ReadDataM = {24'b0, Word[7:0]};
    2'b01: ReadDataM = {24'b0, Word[15:8]};
    2'b10:ReadDataM = {24'b0, Word[23:16]};
    2'b11:ReadDataM = {24'b0, Word[31:24]};
    endcase
end


//Memory.sv-> L1 -> L2 -> Main
main_memory #(
    .N_DELAY(8'd0)
)
main_memory(

    .clk(clk),
    .rst(rst),
    .Req(L2MemReq),
    .WE(L2MemWE),
    .A(L2MemA),
    .WD(L2MemWD),
    .RD(L2MemRD),
    .Ready(L2MemReady)
);

L2_cache L2_cache(
    .clk(clk),
    .rst(rst),
    .Req(MemReqM),
    .WE(MemWriteM),
    .A(ALUResultM),
    .WD(StoredWord),
    .RD(Word),
    .Ready(Ready),

    .MemRD(L2MemRD),
    .MemReady(L2MemReady),
    .MemReq(L2MemReq),
    .MemWE(L2MemWE),
    .MemA(L2MemA),
    .MemWD(L2MemWD)
);

endmodule

