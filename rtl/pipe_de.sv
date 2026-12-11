module pipe_de #(
    parameter DATA_WIDTH = 32
)(
    input logic clk,
    input logic rst,
    input logic clr,
    input logic en,

    // inputs from decode stage
    input logic [DATA_WIDTH-1:0] PCD,
    input logic [DATA_WIDTH-1:0] PCPlus4D,
    input logic [DATA_WIDTH-1:0] RD1D,
    input logic [DATA_WIDTH-1:0] RD2D,
    input logic [DATA_WIDTH-1:0] ImmExtD,
    input logic [4:0] Rs1D,
    input logic [4:0] Rs2D,
    input logic [4:0] RdD,
    input logic RegWriteD,
    input logic [1:0] ResultSrcD,
    input logic MemWriteD,
    input logic BranchD,
    input logic JumpD,
    input logic JalrD,
    input logic ALUSrcD,
    input logic [3:0] ALUControlD,
    input logic [2:0] Funct3D,
    input logic MulDivD,
    input logic ALUSrcPCD,
    input logic PredTakenD,
    input logic [DATA_WIDTH-1:0] PredTargetD,
    input logic [1:0] RasSpD,

    //outputs to execute stage
    output logic [DATA_WIDTH-1:0] PCE,
    output logic [DATA_WIDTH-1:0] PCPlus4E,
    output logic [DATA_WIDTH-1:0] RD1E,
    output logic [DATA_WIDTH-1:0] RD2E,
    output logic [DATA_WIDTH-1:0] ImmExtE,
    output logic [4:0] Rs1E,
    output logic [4:0] Rs2E,
    output logic [4:0] RdE,
    output logic RegWriteE,
    output logic [1:0] ResultSrcE,
    output logic MemWriteE,
    output logic BranchE,
    output logic JumpE,
    output logic JalrE,
    output logic ALUSrcE,
    output logic [3:0] ALUControlE,
    output logic [2:0] Funct3E,
    output logic MulDivE,
    output logic ALUSrcPCE,
    output logic PredTakenE,
    output logic [DATA_WIDTH-1:0] PredTargetE,
    output logic [1:0] RasSpE
);
always_ff @(posedge clk) begin
    // synchronous reset
    if (rst) begin
        PCE             <= '0;
        PCPlus4E        <= '0;
        RD1E            <= '0;
        RD2E            <= '0;
        ImmExtE         <= '0;
        Rs1E            <= '0;
        Rs2E            <= '0;
        RdE             <= '0;
        RegWriteE       <= 1'b0;
        ResultSrcE      <= '0;
        MemWriteE       <= 1'b0;
        BranchE         <= 1'b0;
        JumpE           <= 1'b0;
        JalrE           <= 1'b0;
        ALUSrcE         <= 1'b0;
        ALUControlE     <= '0;
        Funct3E         <= '0;
        MulDivE         <= 1'b0;

        ALUSrcPCE       <= 1'b0;

        // branch predictor wiring
        PredTakenE <= 1'b0;
        PredTargetE <= '0;
        RasSpE <= '0;

    // pipeline enable
    // when en = 0, the register blocks clr
    end else if (en)begin
        // pipeline clear
        if (clr) begin
            PCE             <= '0;
            PCPlus4E        <= '0;
            RD1E            <= '0;
            RD2E            <= '0;
            ImmExtE         <= '0;
            Rs1E            <= '0;
            Rs2E            <= '0;
            RdE             <= '0;
            RegWriteE       <= 1'b0;
            ResultSrcE      <= '0;
            MemWriteE       <= 1'b0;
            BranchE         <= 1'b0;
            JumpE           <= 1'b0;
            JalrE           <= 1'b0;
            ALUSrcE         <= 1'b0;
            ALUControlE     <= '0;
            Funct3E         <= '0;
            MulDivE         <= 1'b0;

            ALUSrcPCE       <= 1'b0;

            PredTakenE <= 1'b0;
            PredTargetE <= '0;
            RasSpE <= '0;

        end else begin
            PCE             <= PCD;
            PCPlus4E        <= PCPlus4D;
            RD1E            <= RD1D;
            RD2E            <= RD2D;
            ImmExtE         <= ImmExtD;
            Rs1E            <= Rs1D;
            Rs2E            <= Rs2D;
            RdE             <= RdD;
            RegWriteE       <= RegWriteD;
            ResultSrcE      <= ResultSrcD;
            MemWriteE       <= MemWriteD;
            BranchE         <= BranchD;
            JumpE           <= JumpD;
            JalrE           <= JalrD;
            ALUSrcE         <= ALUSrcD;
            ALUControlE     <= ALUControlD;
            Funct3E         <= Funct3D;
            MulDivE         <= MulDivD;
            ALUSrcPCE       <= ALUSrcPCD;

            // branch predictor wiring
            PredTakenE <= PredTakenD;
            PredTargetE <= PredTargetD;
            RasSpE <= RasSpD;
        end
    end
end

endmodule
