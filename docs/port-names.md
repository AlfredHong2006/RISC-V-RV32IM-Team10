## control

| Port       | Dir | Width | Description                          |
|------------|-----|-------|--------------------------------------|
| instr      | in  | 32    | Full instruction word                |
| Zero       | in  | 1     | ALU result == 0                      |
| RegWrite   | out | 1     | Write enable for register file       |
| ALUSrc     | out | 1     | 1 = immediate, 0 = register          |
| ImmSrc     | out | 2     | 00 = I-type, 01 = B-type             |
| ALUControl | out | 3     | 000 = add, 001 = subtract            |
| PCSrc      | out | 1     | 1 = take branch                      |

## signext

| Port    | Dir | Width | Description                |
|---------|-----|-------|----------------------------|
| instr   | in  | 32    | Full instruction word      |
| ImmSrc  | in  | 2     | Selects I-type or B-type   |
| ImmExt  | out | 32    | Sign-extended immediate    |

## insmem

| Port  | Dir | Width | Description          |
|-------|-----|-------|----------------------|
| addr  | in  | 32    | Address of the instruction to fetch (the PC)  |
| instr | out | 32    | Instruction at addr                           |

## pc

## pc

| Port   | Dir | Width | Description                                      |
|--------|-----|-------|--------------------------------------------------|
| clk    | in  | 1     | Clock                                            |
| rst    | in  | 1     | Reset. PC returns to 0xBFC00000                  |
| PCNext | in  | 32    | Address to load into the PC on the next clock    |
| PC     | out | 32    | Current instruction adress                      |
