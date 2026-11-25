module pc #(
    parameter WIDTH = 32
)(
    input  logic             clk,
    input  logic             rst,
    input  logic  [WIDTH-1:0]           PCNext,
    input logic en,
    output logic [WIDTH-1:0] PC
);

    always_ff @(posedge clk) begin

        if (rst) PC <= 32'hBFC00000;
        else if (en) PC <= PCNext;
    end
endmodule
