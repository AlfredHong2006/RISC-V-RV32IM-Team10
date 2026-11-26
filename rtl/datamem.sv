module datamem #(
    parameter DATA_WIDTH = 32
)(
    input  logic                  clk,
    input  logic                  WE,   //write enable
    input  logic                  word, //word or byte - new port
    input  logic [DATA_WIDTH-1:0] A,    //alu result
    input  logic [DATA_WIDTH-1:0] WD,   //write data
    output logic [DATA_WIDTH-1:0] RD    //read data
);

//initial setup
    localparam ADDR_WIDTH = 17;
    logic [7:0] mem[0:2**ADDR_WIDTH-1];

//data loading
    initial begin
        $readmemh("data.hex", mem, 'h10000);
    end

//asynchronous read - lbu and lw
    always_comb begin
        case(word)
            1'b0: RD = {24'b0, mem[A[ADDR_WIDTH-1:0]]}; //lbu
            1'b1: RD = {mem[A[ADDR_WIDTH-1:0] + 17'd3], mem[A[ADDR_WIDTH-1:0] + 17'd2], 
                mem[A[ADDR_WIDTH-1:0] + 17'd1], mem[A[ADDR_WIDTH-1:0]]}; //lw
            default: RD = 32'b0;
        endcase
    end

//synchronous write - sb
    always_ff @(posedge clk) begin
        if (WE && A[31:17] == '0) begin //includes bounds check
            if (word)begin //word = 1 -> reads and writes 4 bytes, else: reads only 1 byte.
                mem[A[ADDR_WIDTH-1:0]] <= WD[7:0];
                mem[A[ADDR_WIDTH-1:0] + 17'd1] <= WD[15:8];
                mem[A[ADDR_WIDTH-1:0] + 17'd2] <= WD[23:16];
                mem[A[ADDR_WIDTH-1:0] + 17'd3] <= WD[31:24]; // write mem[A+1] to address A+1, mem[A+2] to address A+2... so on
            end
            else begin
                mem[A[ADDR_WIDTH-1:0]] <= WD[7:0];
            end
        end
        

    end

endmodule
