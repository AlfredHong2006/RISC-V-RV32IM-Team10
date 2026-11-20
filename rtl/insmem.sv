module insmem #(
    parameter DATA_WIDTH = 32
    
)(
    input logic [DATA_WIDTH-1:0] addr,

    output logic [DATA_WIDTH-1:0] instr

);
//bytewise-address
    logic [7:0]rom [2**12-1:0]; //4KB ROM @ 0xBFC00000 -> 0xBFC00FFF per Spec
    
    initial begin
        $display("Rom load");
        $readmemh("../rtl/program.hex", rom);
    end

    /* verilator lint_off UNUSED */
    logic [DATA_WIDTH-1:0] offset;
    /* verilator lint_on UNUSED */

    assign offset = addr - 32'hBFC00000;

    always_comb begin
        //4 Bytes
        instr = {rom[offset[11:0] + 12'd3], rom[offset[11:0]+ 12'd2] , rom[offset[11:0] + 12'd1], rom[offset[11:0]]};
    end
endmodule

