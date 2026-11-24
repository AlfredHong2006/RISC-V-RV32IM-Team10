# Pipeline interface doc (branch `Pipeline`) - design decisions by alfred, but drafted by ai.

## Conventions
- Stage suffixes: F, D, E, M, W (PCF, InstrD, RdE, ALUResultM, ResultW).
- Register file writes on the falling clock edge.
- Branches/jumps resolve in E. PCSrcE (1 bit): 0 = PC+4, 1 = PCTargetE.

## Encodings
- ResultSrc: 00 ALUResult, 01 ReadData, 10 PC+4.
- ALUControl: 000 add, 001 subtract, 111 pass SrcB (lui).
- ImmSrc: 000 I, 001 S, 010 B, 011 J, 100 U.

## control
In: instr. Out: RegWrite, ResultSrc[1:0], MemWrite, Branch, Jump, Jalr, ALUSrc, ImmSrc[2:0], ALUControl[2:0].
Unknown opcode → all outputs 0.

| Instr | RegWrite | ResultSrc | MemWrite | Branch | Jump | Jalr | ALUSrc | ImmSrc | ALUControl |
|---|---|---|---|---|---|---|---|---|---|
| addi | 1 | 00 | 0 | 0 | 0 | 0 | 1 | 000 | 000 |
| add  | 1 | 00 | 0 | 0 | 0 | 0 | 0 | –   | 000 |
| lui  | 1 | 00 | 0 | 0 | 0 | 0 | 1 | 100 | 111 |
| lbu  | 1 | 01 | 0 | 0 | 0 | 0 | 1 | 000 | 000 |
| sb   | 0 | –  | 1 | 0 | 0 | 0 | 1 | 001 | 000 |
| bne  | 0 | –  | 0 | 1 | 0 | 0 | 0 | 010 | 001 |
| jal  | 1 | 10 | 0 | 0 | 1 | 0 | – | 011 | –   |
| jalr | 1 | 10 | 0 | 0 | 0 | 1 | 1 | 000 | 000 |

## alu
In: SrcA, SrcB (32), ALUControl (3), Funct3 (3). Out: ALUResult (32), Cond (1).
Cond: Funct3 000 → SrcA == SrcB; 001 → SrcA != SrcB; else 0.

## pc
In: clk, rst (→ 0xBFC00000), en, PCNext. Out: PC. en = 0 holds PC.

## regfile
Ports unchanged. Write on falling edge.

## Pipeline registers
All have clk, rst. rst or clr sets every output to 0.

| Register | en/clr | Signals |
|---|---|---|
| pipe_FD | en, clr (clr beats en) | Instr, PC, PCPlus4 |
| pipe_DE | clr | RD1, RD2, PC, ImmExt, PCPlus4, Rs1, Rs2, Rd, RegWrite, ResultSrc, MemWrite, Branch, Jump, Jalr, ALUSrc, ALUControl, Funct3 |
| pipe_EM | – | ALUResult, WriteData, PCPlus4, Rd, RegWrite, ResultSrc, MemWrite |
| pipe_MW | – | ALUResult, ReadData, PCPlus4, Rd, RegWrite, ResultSrc |

## hazard
In: Rs1D, Rs2D, Rs1E, Rs2E, RdE, RdM, RdW, RegWriteM, RegWriteW, ResultSrcE, PCSrcE.
Out: ForwardAE, ForwardBE (2 bits), Stall, Flush.
- ForwardAE = 10 if Rs1E == RdM && RegWriteM && Rs1E != 0; else 01 if Rs1E == RdW && RegWriteW && Rs1E != 0; else 00. ForwardBE: same with Rs2E.
- Stall = ResultSrcE == 01 && RdE != 0 && (Rs1D == RdE || Rs2D == RdE)
- Flush = PCSrcE

## Connections in top
- pc.en = !Stall
- pipe_FD.en = !Stall, pipe_FD.clr = Flush
- pipe_DE.clr = Flush | Stall

## NOP tests
NOP = `addi x0, x0, 0`. 2 NOPs between an instruction and any use of its result; 2 after every branch/jump.