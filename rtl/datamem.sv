module datamem #(
    parameter DATA_WIDTH = 32
)(
    input  logic                  clk,
    input  logic                  WE, //write enable
    input  logic [DATA_WIDTH-1:0] A,  //alu result
    input  logic [DATA_WIDTH-1:0] WD, //write data
    output logic [DATA_WIDTH-1:0] RD  //read data
)

//initial setup
    localparam ADDR_WIDTH = 17;
    logic [7:0]mem [2**ADDR_WIDTH-1:0];

//data loading
    initial begin
        $readmemh("data.hex", mem, 0x10000);
    end

//asynchronous read - lw
    always_comb begin
        RD = {mem[A[ADDR_WIDTH-1:0] + 17'd3], mem[A[ADDR_WIDTH-1:0] + 17'd2], 
            mem[A[ADDR_WIDTH-1:0] + 17'd1], mem[A[ADDR_WIDTH-1:0]]};
    end

//synchronous write - sb
    always_ff @posedge(clk) begin
        if (WE) begin
            mem[A[ADDR_WIDTH-1:0]]     <= WD[7:0];
        end
    end

endmodule