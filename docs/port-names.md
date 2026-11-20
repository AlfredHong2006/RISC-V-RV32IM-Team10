## control

| Port       | Dir | Width | Description                          |
|------------|-----|-------|--------------------------------------|
| instr      | in  | 32    | Full instruction word                |
| Zero       | in  | 1     | ALU result == 0                      |
| RegWrite   | out | 1     | Write enable for register file       |
| ALUSrc     | out | 1     | 1 = immediate, 0 = register          |
| ImmSrc     | out | 2     | 0 = I-type, 1 = B-type               |
| ALUControl | out | 3     | ALU operation select                 |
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
