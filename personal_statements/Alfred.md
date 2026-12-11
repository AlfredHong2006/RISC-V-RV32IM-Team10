# Alfred Hong: Individual Contributions and Reflection

## Table of Contents

## 1. Introduction

As team lead for Team10, my initial responsibilities included workload distribution, task allocation through GitHub Projects, setting deadlines, coordinating development and system integration.

Throughout the project, I took on additional implementation responsibilities to maintain progress and meet our deadlines, as outlined in the team contribution table.

Alongside my organisational responsibilities, my technical contributions included the processor architecture, single-cycle integration, substantial portions of the pipelined processor and cache hierarchy, and the development and integration of the RV32M extension. System-level debugging and verification were also a major part of my responsibilities throughout all phases.

The following sections detail my contributions and the design decisions taken throughout the project.

## 2. Phase 1: Lab 4 & Single-Cycle Processor

I established the repository and contributed to the initial Lab 4 processor before extending it into the single-cycle processor required by the coursework.

### 2.0 Summary of Contributions

| Contribution                                                              | Files                                   | Commits                                                                                                                                                                                                    |
|:--------------------------------------------------------------------------|:----------------------------------------|:-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Initial repository and Lab 4 structure                                    | Repository                              | [820c7f0](https://github.com/AlfredHong2006/Team10/commit/820c7f0)                                                                                                                                         |
| PC implementation and branch selection logic                              | `pc.sv`, `top.sv`                       | [8f3b967](https://github.com/AlfredHong2006/Team10/commit/8f3b967), [dbf880c](https://github.com/AlfredHong2006/Team10/commit/dbf880c), [a0dbd37](https://github.com/AlfredHong2006/Team10/commit/a0dbd37) |
| Initial control, sign extension and instruction memory                    | `control.sv`, `signext.sv`, `insmem.sv` | [730fa95](https://github.com/AlfredHong2006/Team10/commit/730fa95), [e11735b](https://github.com/AlfredHong2006/Team10/commit/e11735b)                                                                     |
| Implementation of `jal` and `jalr`                                        | `pc.sv`, `control.sv`, `top.sv`         | [5726c9b](https://github.com/AlfredHong2006/Team10/commit/5726c9b)                                                                                                                                         |
| Interface standardisation                                                 | `alu.sv`                                | [301e7a9](https://github.com/AlfredHong2006/Team10/commit/301e7a9)                                                                                                                                         |
| Initial single-cycle datapath integration                                 | `top.sv`                                | [693a2fb](https://github.com/AlfredHong2006/Team10/commit/693a2fb)                                                                                                                                         |
| Completion of instruction decoding, data memory and writeback integration | `control.sv`, `signext.sv`, `top.sv`    | [3d540dd](https://github.com/AlfredHong2006/Team10/commit/3d540dd)                                                                                                                                         |

### 2.0.1 Lab 4

I established the GitHub repository, directory structure, naming conventions and development workflow using GitHub Projects.

### 2.1 Control Unit

The control unit was extended to support eight instructions: `addi`, `add`, `bne`, `lui`, `lbu`, `sb`, `jal` and `jalr`.

Instructions are decoded using the 7-bit opcode, with additional checks on `funct3` and `instr[30]` to distinguish operations such as `add` from `sub`. All control signals are assigned default values to prevent latch inference.

| Control Signal | Modification | Reason                             |
|:---------------|:-------------|:-----------------------------------|
| `ImmSrc`       | 2 -> 3 bits  | Five immediate formats (I/S/B/J/U) |
| `PCSrc`        | 1 -> 2 bits  | Three next-PC sources              |
| `ResultSrc`    | 1 -> 2 bits  | Four writeback sources             |
| `MemWrite`     | Added        | Store instruction support          |

I realised that the control unit should determine operations rather than perform them. Namely, `jal` and `jalr` both select `PCPlus4` for writeback, but select `PC + ImmExt` and `rs1 + ImmExt` (with the LSB cleared) respectively for `PCNext`.

For `lui`, `ImmExt` was routed directly to the writeback MUX to reuse Pravallika's existing ALU without modification. This decision was later reconsidered during pipelining due to forwarding requirements.

### 2.2 Sign Extension

J-type and U-type immediate generation were added for `jal` and `lui` respectively.

| ImmSrc | Format | Instructions          |
|:------:|:------:|:----------------------|
| `000`  |   I    | `addi`, `lbu`, `jalr` |
| `001`  |   S    | `sb`                  |
| `010`  |   B    | `bne`                 |
| `011`  |   J    | `jal`                 |
| `100`  |   U    | `lui`                 |

```systemverilog
3'b011: ImmExt = {{12{instr[31]}}, {instr[19:12]}, {instr[20]},{instr[30:21]}, {1'b0}}; //J-type
3'b100: ImmExt = {{instr[31:12]}, 12'b0};//U-type lui
```

J-type reconstructs and sign-extends the jump offset, with the LSB set to zero for two-byte alignment. U-type takes the upper 20 instruction bits and pads the lower 12 bits with zeros.

**Debugging:** I initially omitted `instr[20]` for J-type, resulting in a 31-bit expression, and used incorrect instruction fields for U-type. I corrected both against the instruction encodings.

### 2.3 Program Counter and PCNext

Two approaches were considered:
1. PC register, address adders and selection logic within one module.
2. Standalone PC register with external address calculation and selection logic.

Option 2 was chosen to separate sequential and combinational datapath logic and simplify the transition to a pipelined architecture, where the PC register remains in Fetch whilst the branch target is calculated in Execute.

**`pc.sv`**
```systemverilog
always_ff @(posedge clk) begin
    if (rst) PC <= 32'hBFC00000;
    else PC <= PCNext;
end
```

The PC resets to `0xBFC00000` as specified in the coursework memory map.

**`top.sv`**
```systemverilog
assign PCPlus4 = PC + 32'd4;
assign PCTarget = PC + ImmExt;
assign PCNext = PCSrc[1] ? {ALUResult[31:1], 1'b0}: (PCSrc[0] ? PCTarget : PCPlus4);
//if bit1 = 1 -> jalr -> ALUResult w/ bit0 gone. Else bit0=1: PCTarget, otherwise PCPlus4.
```

| PCSrc | Next PC                                                    | Application              |
|:-----:|:-----------------------------------------------------------|:-------------------------|
| `00`  | `PCPlus4`                                                  | Sequential execution     |
| `01`  | `PCTarget`                                                 | Taken branches and `jal` |
| `10`  | `ALUResult` with LSB cleared (as per RISC-V specification) | `jalr`                   |


### 2.4 Instruction Memory

Instruction memory was reduced to 4 KiB as specified in the Project Brief.

```systemverilog
//bytewise-address
logic [7:0]rom [2**12-1:0]; //4KB ROM @ 0xBFC00000 -> 0xBFC00FFF per Spec

assign offset = addr - 32'hBFC00000;

always_comb begin
    //4 Bytes
    instr = {rom[offset[11:0] + 12'd3], rom[offset[11:0]+ 12'd2] , rom[offset[11:0] + 12'd1], rom[offset[11:0]]};
end
```

*Each 32-bit instruction is reconstructed from four consecutive bytes following little-endian ordering, where the least significant byte is stored at the lowest memory address.*

The file-loading path was later modified by Ojas for compatibility with the reference testbench.

### 2.5 Single-Cycle Datapath Integration

Integration was divided into two stages:
1. ALU and register file integration, followed by verification of arithmetic, branch and jump instructions.
2. Addition of remaining instruction decoding, data memory port connections, module interface standardisation (as per lecture notes) and writeback expansion.

```systemverilog
case (ResultSrc)
    2'b00: WriteData=ALUResult; //add/adi
    2'b01: WriteData = ReadData;//lbu
    2'b10:WriteData = PCPlus4;//jalr, jal
    2'b11:WriteData = ImmExt;//lui
endcase
```

*The writeback MUX selects between four sources to write back to the register file.*



### 2.6 Verification and Debugging

Following the first integration stage, tests 1 and 4 passed. After completing instruction decoding and data memory integration, all five reference tests passed.

| Test         | Expected `a0` | Result |
|:-------------|--------------:|:------:|
| `1_addi_bne` |           254 |  Pass  |
| `2_li_add`   |          1000 |  Pass  |
| `3_lbu_sb`   |           300 |  Pass  |
| `4_jal_ret`  |            53 |  Pass  |
| `5_pdf`      |         15363 |  Pass  |

*Reference tests supplied by the coursework and imported by Ojas.*

**Debugging:**
- **Implicit nets:** All tests initially returned `a0 = 0` due to undeclared signals connected to the register file and a missing `ALUResult` connection. This partly resulted from insufficient review of AI-drafted wiring.
- **Signal widths:** After extending `ResultSrc` to 2 bits, the original `jal`/`jalr` assignment of `1'b1` selected `ReadData` instead of `PCPlus4`. Corrected to `2'b10`.
- **Stale simulation:** Failed Verilator lint checks prevented regeneration of the simulation model, resulting in outdated test results.

These issues could have been avoided through stricter interface checks, reviewing all signal assignments after width changes and checking compilation before running tests.

### 2.7 Learning Points:

Processor correctness depends as much on module interfaces and control signals as on individual computational modules.

## 3. Pipelined Processor
### 3.1 Architecture and Interface Specification
### 3.2 Control Unit
### 3.3 Fetch Stage
### 3.4 Execute Stage
### 3.5 Memory and Writeback Stages
### 3.6 Top-Level Integration
### 3.7 Hazard Integration and Verification

## 4. Cache Hierarchy
### 4.1 Architectural Decisions and Trade-offs
### 4.2 L2 Cache
### 4.3 Main Memory and Latency Modelling
### 4.4 Word Writes and Byte Handling
### 4.5 Pipeline Freeze Mechanism
### 4.6 Cache Integration and Debugging
### 4.7 Verification

## 5. Extensions
### 5.1 RV32M Architectural Decisions
### 5.2 Multiplication
### 5.3 Division and Remainder
### 5.4 RV32M Pipeline Integration
### 5.5 RV32M Verification and Debugging
### 5.6 Performance Counter Verification
### 5.7 AMAT Experiment
## 6. Project Management and Technical Leadership
### 6.1 Repository Organisation
### 6.2 Task Allocation
### 6.3 Interface Specifications
### 6.4 Code Review and Integration

## 7. Mistakes and Lessons Learned

## 8. Personal Reflection


## 8. Personal Reflection

I had initially set our internal deadlines quite tight as I wanted to explore extensions such as FPGA implementation and out-of-order execution (OoO).

Although the workload was initially distributed relatively evenly, several tasks were not completed on schedule or required multiple iterations before integration. Throughout development up until the completion of the L2 cache, I frequently spent upwards of ten hours per day on development, integration and debugging.

Although absorbing additional responsibilities allowed us to maintain steady progress, the uneven workload distribution was, in retrospect, certainly not sustainable.

Whilst several extensions were developed, including RV32M, branch prediction, performance counters and additional RV32I instructions, it was personally quite disappointing that we did not have sufficient time to explore FPGA implementation and OoO. Much of the time initially allocated to these extensions was instead spent completing outstanding tasks and debugging the core processor.

In retrospect, I should have addressed the uneven workload distribution earlier rather than repeatedly taking on additional responsibilities.

Nevertheless, I am proud of what we developed and the technical understanding I gained throughout the project.

## 9. Future Improvements