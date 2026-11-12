module pc #(
    parameter WIDTH = 32
)(
    input  logic             clk,
    input  logic             rst,
    input  logic             PCsrc,
    input  logic [WIDTH-1:0] ImmOp,
    output logic [WIDTH-1:0] PC
);

    logic [WIDTH-1:0] next_PC;
    logic [WIDTH-1:0] inc_PC;     // PC + 4
    logic [WIDTH-1:0] branch_PC;  // PC + ImmOp

    // TODO 1: the two adders (combinational, use assign)

    assign inc_PC    = PC + 32'd4;
    assign branch_PC = PC + ImmOp;


    // TODO 2: the mux choosing next_PC based on PCsrc

    assign next_PC  = PCsrc ? branch_PC: inc_PC;

    // the PC register: always_ff on posedge clk,
    //         reset to 0, otherwise load next_PC

    always_ff @(posedge clk) begin

        if (rst) PC <= {WIDTH{1'b0}};
        else PC <= next_PC;
    end
endmodule