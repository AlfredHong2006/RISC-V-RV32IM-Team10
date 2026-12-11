module ras #(
    parameter DEPTH_BITS = 2  
)(
    input  logic clk,
    input  logic rst,

    input  logic PushF, // a call is in fetch 
    input  logic PopF, // a return is in fetch 
    input  logic [31:0] PushAddrF, // PC + 4: the address to come back to (just after the call)

    // we keep these values in case of a mispredict, when we flush the next two instructions, we need the original stack pointer back
    input  logic RestoreE, // MispredictE
    input  logic [DEPTH_BITS-1:0] RestoreSpE, 
    input  logic RestorePushE, // the mispredicted instruction is a call
    input  logic RestorePopE, // the mispredicted instruction is a return
    input  logic [31:0] RestoreAddrE,

    output logic [31:0] TopF, // predicted return address
    output logic [DEPTH_BITS-1:0] SpF // snapshot of sp, travels down the pipeline
);

// storage
logic [31:0] stack [2**DEPTH_BITS-1:0]; // this stack depth only depends on how many nested calls there are, I have chosen 4 as the upper bound
logic [DEPTH_BITS-1:0] sp; // the stack pointer (points at the most recent entry)

// just helpers so I don't constantly have to write (Sp - 1) etc.
logic [DEPTH_BITS-1:0] SpPlus1;
logic [DEPTH_BITS-1:0] SpMinus1;
logic [DEPTH_BITS-1:0] RestSpPlus1;
logic [DEPTH_BITS-1:0] RestSpMinus1;

assign SpPlus1 = sp + 2'b01;
assign SpMinus1 = sp + 2'b11;

// these values are the same helpers for the restored Sp values
assign RestSpPlus1 = RestoreSpE + 2'b01;
assign RestSpMinus1 = RestoreSpE + 2'b11;

// outputs 
assign SpF = sp;
assign TopF = stack[sp];

// update on the clock edge
always_ff @(posedge clk) begin
    if (rst) begin
        sp <= 2'b00;
    end

    // repair section (for a mispredict)
    else if(RestoreE) begin
        if(RestorePushE) begin
            stack[RestSpPlus1] <= RestoreAddrE;
            sp <= RestSpPlus1;
        end

        // nothing written because pop only moves the counter
        else if(RestorePopE) begin
            sp <= RestSpMinus1;
        end

        else begin
            sp <= RestoreSpE; 
        end 
    end
    else begin
        if(PushF) begin
            stack[SpPlus1] <= PushAddrF;
            sp <= SpPlus1;
        end

        else if(PopF) begin
            sp <= SpMinus1;
        end
        // for overflow, sp is 2 bits, so 3 + 1 wraps to 0 and overwrites the oldest entry
    end
end

endmodule
