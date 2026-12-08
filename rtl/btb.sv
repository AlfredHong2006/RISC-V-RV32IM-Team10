module btb #(
    parameter IDX_BITS = 4  // 2^4 = 16 entries
)(
    input  logic clk,
    input  logic rst,

    // fetch lookup
    input  logic [31:0] PCF,
    input  logic [31:0] PCE,

    output logic HitF,
    output logic [31:0] TargetF,
    output logic [1:0] CtrF, // 2-bit counter, CtrF[1] = guess
    output logic [1:0] TypeF, // 00 branch, 01 jump, 10 call, 11 return

    // Execute: update
    input  logic UpdEnE,         
    input  logic TakenE,          
    input  logic [31:0] TargetE,       
    input  logic [1:0] TypeE
);

logic [2**IDX_BITS-1:0] valid;  
logic [31:IDX_BITS+2] tag_mem [2**IDX_BITS-1:0];
logic [31:0] target_mem [2**IDX_BITS-1:0];
logic [1:0] ctr_mem [2**IDX_BITS-1:0];
logic [1:0] type_mem [2**IDX_BITS-1:0];

logic [IDX_BITS-1:0] IdxF, IdxE;
logic UpdHitE;

assign tag_mem = PCF[31:21];

endmodule