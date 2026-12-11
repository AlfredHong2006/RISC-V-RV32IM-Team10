module pipe_em #(
    parameter DATA_WIDTH = 32
)(
    input logic                  clk,
    input logic                  rst,
    input logic                  en,

    input logic [DATA_WIDTH-1:0] ALUResultE,
    input logic [DATA_WIDTH-1:0] WriteDataE,
    input logic [DATA_WIDTH-1:0] PCPlus4E,
    input logic [4:0]            RdE,
    input logic [1:0]            ResultSrcE,
    input logic                  MemWriteE,
    input logic                  RegWriteE,
    input logic [2:0]            Funct3E,

    output logic [DATA_WIDTH-1:0] ALUResultM,
    output logic [DATA_WIDTH-1:0] WriteDataM,
    output logic [DATA_WIDTH-1:0] PCPlus4M,
    output logic [4:0]            RdM,
    output logic [1:0]            ResultSrcM,
    output logic                  MemWriteM,
    output logic                  RegWriteM,
    output logic [2:0]            Funct3M
    
);

always_ff@(posedge clk) begin
    // synchronous reset 
    if (rst) begin
        ALUResultM <= '0;
        WriteDataM <= '0;
        PCPlus4M <= '0;
        RdM <= '0;
        ResultSrcM <= '0;
        MemWriteM <= '0;
        RegWriteM <= '0;
        Funct3M <= '0;
    // holds current state when en = 0 (frozen during cache stall)
    end else if (en) begin
        ALUResultM <= ALUResultE;
        WriteDataM <= WriteDataE;
        PCPlus4M <= PCPlus4E;
        RdM <= RdE;
        ResultSrcM <= ResultSrcE;
        MemWriteM <= MemWriteE;
        RegWriteM <= RegWriteE;
        Funct3M <= Funct3E;
    end
end
endmodule
