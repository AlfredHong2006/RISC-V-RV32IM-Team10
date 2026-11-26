module main_memory #(
    parameter logic [7:0] N_DELAY = 8'd4,
    parameter DATA_WIDTH = 32
)
(
    input logic clk,
    input logic rst,
    input logic Req,//L2 Cache sets this to 1 for L2 miss, until the memory answers back with Ready
    input logic WE,

    /*verilator lint_off UNUSED */
    input logic [DATA_WIDTH-1:0] A, //the memory address, with bit0,1 being the byte offset
    /*verilator lint_on UNUSED*/

    input logic [DATA_WIDTH-1:0] WD,
    output logic [DATA_WIDTH-1:0] RD,
    output logic Ready
);

datamem datamem(
    .clk(clk),
    .WE(WE),
    .word(1'b1), //lw/,sw & Must be a whole word
    .A({A[31:2], 2'b00}),
    .WD(WD),
    .RD(RD)
);

//setup
logic [7:0] Counter;
assign Ready = Req && (Counter == N_DELAY); // ready = 1 if both true

always_ff @ (posedge clk)begin
    if (Ready || !Req || rst)
    Counter <=8'd0; //if rst: CPU reset, !Req: no read ask so nothing to count, Ready: Read has finished.
    else Counter <= Counter + 8'd1; //waiting -> Count
end
endmodule
