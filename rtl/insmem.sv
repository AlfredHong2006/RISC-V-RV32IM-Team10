module insmem #(
    parameter DATA_WIDTH = 32
    
)(
    input logic [DATA_WIDTH-1:0] addr,

    output logic [DATA_WIDTH-1:0] instr

);
//bytewise-address
    logic [7:0]rom [2**17:0];
    
    initial begin
        $display("Rom load");
        $readmemh("../rtl/program.hex", rom);
    end;

    always_comb begin
        instr = {rom[addr+3], rom[addr + 2], rom[addr + 1], rom[addr]};
    end
endmodule

