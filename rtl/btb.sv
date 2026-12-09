module btb #(
    parameter IDX_BITS = 4 // 2^4 = 16 entries
)(
    input  logic clk,
    input  logic rst,
/* verilator lint_off UNUSED */ // PC[1:0] is always 00
    input  logic [31:0] PCF, // PC being fetched
    input  logic [31:0] PCE, // PC of the branch in Execute
/* verilator lint_on UNUSED */
    output logic HitF,     
    output logic [31:0] TargetF,    
    output logic [1:0] CtrF, // 2-bit counter
    output logic [1:0] TypeF,

    // execute 
    input logic UpdEnE, // (BranchE | JumpE) & !Freeze
    input logic TakenE, // PCSrcE
    input logic [31:0] TargetE,
    input logic [1:0] TypeE // worked out in branch_predictor.sv
);

// storage 
logic [2**IDX_BITS-1:0] valid;
logic [31:IDX_BITS+2] tag_mem [2**IDX_BITS-1:0]; // same bits as the PC's tag
logic [31:0] target_mem [2**IDX_BITS-1:0];
logic [1:0] ctr_mem [2**IDX_BITS-1:0];
logic [1:0] type_mem [2**IDX_BITS-1:0];

logic [IDX_BITS-1:0] IdxF; // index of PCF
logic [IDX_BITS-1:0] IdxE; // index of PCE
logic UpdHitE; // branch in execute is already in the table

assign IdxF = PCF[IDX_BITS+1:2]; // index bits of the PC being fetched
assign IdxE = PCE[IDX_BITS+1:2]; // index bits of the branch in Execute

// lookup in Fetch 
assign HitF = valid[IdxF] && (tag_mem[IdxF] == PCF[31:IDX_BITS + 2]);
assign TargetF = target_mem[IdxF];
assign CtrF = ctr_mem[IdxF];
assign TypeF = type_mem[IdxF];

// is this branch already in the table? - check in Execute
assign UpdHitE = valid[IdxE] && (PCE[31:IDX_BITS + 2] == tag_mem[IdxE]);

// update on the clock edge 
always_ff @(posedge clk) begin
    if(rst) begin
        valid <= '0; // make every empty invalid so we don't have to manually go through and empty everythnig
    end

    else if(UpdEnE) begin
        if(UpdHitE) begin
            if(TakenE && (ctr_mem[IdxE] != 2'b11)) ctr_mem[IdxE] <= ctr_mem[index] + 2'b01;
            if(!TakenE && (ctr_mem[IdxE] != 2'b00)) ctr_mem[IdxE] <= ctr_mem[IdxE] + 2'b11;
            if(TakenE) begin
                target_mem[IdxE] <= TargetE;
                type_mem[IdxE] <= TypeE;
            end
        end
        else if(TakenE) begin
            valid[IdxE] <= 1'b1;
            tag_mem[IdxE] <= PCE[31:IDX_BITS+2];
            target_mem[IdxE] <= TargetE;
            ctr_mem[IdxE] <= 2'b10; // weakly taken, as just has been taken once
            type_mem[IdxE] <= TypeE;
        end
        // not in the table and not taken; do nothing (a miss already predicts not taken)
    end
end

endmodule
