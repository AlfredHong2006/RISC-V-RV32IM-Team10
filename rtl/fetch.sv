module fetch#(
    parameter DATA_WIDTH = 32
)(

    input logic clk,
    input logic rst,
    input logic Stall,
    input logic MispredictE,
    input logic [DATA_WIDTH-1:0] PCCorrectE,
    input logic PredTakenF,
    input logic [DATA_WIDTH-1:0] PredTargetF,
    input logic [DATA_WIDTH-1:0] PCTargetE,
    
    output logic [DATA_WIDTH-1:0]PCF,
    output logic [DATA_WIDTH-1:0]PCPlus4F,
    output logic [DATA_WIDTH-1:0]InstrF
);

logic [DATA_WIDTH-1:0] PCNextF;
assign PCPlus4F = PCF + 4; //Adder

// updated next pc for the branch predictor module
always_comb begin
    if(MispredictE) PCNextF = PCCorrectE;
    else if(PredTakenF) PCNextF = PredTargetF;
    else PCNextF = PCPlus4F;
end

pc pc(
    .clk(clk),
    .rst(rst),
    .en(!Stall), //update the PC
    .PCNext(PCNextF),
    .PC(PCF)
);

insmem insmem(
    .addr(PCF),
    .instr(InstrF)
);
endmodule
