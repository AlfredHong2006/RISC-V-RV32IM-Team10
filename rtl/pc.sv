module pc #(
    parameter WIDTH = 32
)(
    input  logic             clk,
    input  logic             rst,
    input  logic             PCSrc,
    input  logic [WIDTH-1:0] ImmExt,
    output logic [WIDTH-1:0] PC
);

    logic [WIDTH-1:0] next_PC;
    logic [WIDTH-1:0] inc_PC;     // PC + 4
    logic [WIDTH-1:0] branch_PC;  // PC + ImmOp

    // 1: the two adders (combinational -> assign)

    assign inc_PC    = PC + 32'd4;
    assign branch_PC = PC + ImmExt;


    // 2: the mux choosing next_PC based on PCSrc

    assign next_PC  = PCSrc ? branch_PC: inc_PC;

    // the PC register: always_ff on posedge clk,
    // reset to 0, otherwise load next_PC

    always_ff @(posedge clk) begin

        if (rst) PC <= {WIDTH{1'b0}};
        else PC <= next_PC;
    end
endmodule
