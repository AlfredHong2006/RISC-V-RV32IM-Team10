module pipe_mw #(
    parameter DATA_WIDTH = 32
)(
    input  logic                  clk,
    input  logic                  rst,
    input  logic                  en,

    input  logic [DATA_WIDTH-1:0] ALUResultM,
    input  logic [DATA_WIDTH-1:0] ReadDataM,
    input  logic [DATA_WIDTH-1:0] PCPlus4M,
    input  logic [4:0]            RdM,
    input  logic [1:0]            ResultSrcM,
    input  logic                  RegWriteM,

    output logic [DATA_WIDTH-1:0] ALUResultW,
    output logic [DATA_WIDTH-1:0] ReadDataW,
    output logic [DATA_WIDTH-1:0] PCPlus4W,
    output logic [4:0]            RdW,
    output logic [1:0]            ResultSrcW,
    output logic                  RegWriteW
);

    always_ff @(posedge clk) begin
        // synchronous reset
        if (rst) begin
            ALUResultW <= '0;
            ReadDataW  <= '0;
            PCPlus4W   <= '0;
            RdW        <= '0;
            ResultSrcW <= '0;
            RegWriteW  <= '0;
        end 
        // holds current state when en = 0 (frozen during cache stall)
        else if(en) begin
            ALUResultW <= ALUResultM;
            ReadDataW  <= ReadDataM;
            PCPlus4W   <= PCPlus4M;
            RdW        <= RdM;
            ResultSrcW <= ResultSrcM;
            RegWriteW  <= RegWriteM;
        end
    end

endmodule
