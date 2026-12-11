# Alfred Hong: Individual Contributions and Reflection

## Table of Contents

- [1. Introduction](#1-introduction)
- [2. Phase 1: Lab 4 & Single-Cycle Processor](#2-phase-1-lab-4--single-cycle-processor)
  - [2.0 Summary of Contributions](#20-summary-of-contributions)
  - [2.0.1 Lab 4](#201-lab-4)
  - [2.1 Control Unit](#21-control-unit)
  - [2.2 Sign Extension](#22-sign-extension)
  - [2.3 Program Counter and PCNext](#23-program-counter-and-pcnext)
  - [2.4 Instruction Memory](#24-instruction-memory)
  - [2.5 Single-Cycle Datapath Integration](#25-single-cycle-datapath-integration)
  - [2.6 Verification and Debugging](#26-verification-and-debugging)
  - [2.7 Learning Points:](#27-learning-points)
- [3. Pipelined Processor](#3-pipelined-processor)
  - [3.0 Summary of Contributions](#30-summary-of-contributions)
  - [3.1 Architecture and Interface Specification](#31-architecture-and-interface-specification)
  - [3.2 Pipelined Control Unit](#32-pipelined-control-unit)
    - [LUI Redesign](#lui-redesign)
  - [3.3 Fetch Stage](#33-fetch-stage)
  - [3.4 Execute Stage](#34-execute-stage)
  - [3.5 Memory and Writeback Stages](#35-memory-and-writeback-stages)
  - [3.6 Top-Level Integration](#36-top-level-integration)
  - [3.7 Hazard Integration and Verification](#37-hazard-integration-and-verification)
    - [Execute Stage Unit Testing](#execute-stage-unit-testing)
    - [Hazard Unit Integration](#hazard-unit-integration)
    - [Register-File Timing and System Verification](#register-file-timing-and-system-verification)
- [4. Cache Hierarchy](#4-cache-hierarchy)
  - [4.0 Summary of Contributions](#40-summary-of-contributions)
  - [4.1 Architectural Decisions and Trade-offs](#41-architectural-decisions-and-trade-offs)
  - [4.2 L2 Cache](#42-l2-cache)
  - [4.3 Main Memory and Latency Modelling](#43-main-memory-and-latency-modelling)
  - [4.4 Memory Stage Redesign](#44-memory-stage-redesign)
  - [4.5 Pipeline Freeze and Integration](#45-pipeline-freeze-and-integration)
  - [4.6 Verification](#46-verification)
- [5. Extensions](#5-extensions)
  - [5.0 Summary of Contributions](#50-summary-of-contributions)
  - [5.1 RV32M Arithmetic Unit](#51-rv32m-arithmetic-unit)
  - [5.2 Pipeline Integration](#52-pipeline-integration)
  - [5.3 Debugging and Verification](#53-debugging-and-verification)
- [6. Extension 2: AMAT Experiment](#6-extension-2-amat-experiment)
  - [6.1 Motivation](#61-motivation)
  - [6.2 Implementation](#62-implementation)
  - [6.3 Theoretical Model](#63-theoretical-model)
  - [6.4 Experimental Design](#64-experimental-design)
    - [Workloads](#workloads)
    - [Expected Freeze Cycles](#expected-freeze-cycles)
  - [6.5 Experimental Results](#65-experimental-results)
  - [6.6 Evaluation](#66-evaluation)
  - [6.7 Relevant Files](#67-relevant-files)
- [7. Project Management and Technical Leadership](#7-project-management-and-technical-leadership)
  - [7.1 Project Organisation](#71-project-organisation)
  - [7.2 Technical Leadership](#72-technical-leadership)
  - [7.3 Workload Distribution](#73-workload-distribution)
- [8. Personal Reflection](#8-personal-reflection)
- [9. Future Improvements](#9-future-improvements)

## 1. Introduction

As Team10's team lead, I was responsible for project coordination, processor architecture and system integration. My technical contributions spanned all four development phases: the single-cycle processor, pipelined processor, cache hierarchy and RV32M extension.

Throughout the project, I took on additional implementation responsibilities to maintain progress and to meet our deadlines.

This report documents my individual contributions, architectural decisions, verification, debugging and reflections throughout the RISC-V CPU project.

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

In the future, I'd use `default_nettype none` to prevent the automatic creation of implicit nets, allowing undeclared signals to be identified during compilation rather than hiding as an error in plain sight.

## 3. Pipelined Processor

### 3.0 Summary of Contributions

| Contribution | Files | Commits |
|--------------|-------|---------|
| Pipeline architecture and interface specification | `docs/pipeline-inferface.md` | [`21cb8aa`](https://github.com/AlfredHong2006/Team10/commit/21cb8aa) |
| Pipelined Control Unit | `rtl/control.sv` | [`6b4b0ee`](https://github.com/AlfredHong2006/Team10/commit/6b4b0ee) |
| Fetch stage and PC stall enable | `rtl/fetch.sv`, `rtl/pc.sv` | [`8bb3a28`](https://github.com/AlfredHong2006/Team10/commit/8bb3a28) |
| Execute stage and forwarding multiplexers | `rtl/execute.sv` | [`5888beb`](https://github.com/AlfredHong2006/Team10/commit/5888beb), [`f0e03f4`](https://github.com/AlfredHong2006/Team10/commit/f0e03f4) |
| ALU modifications and LUI forwarding (collaborative) | `rtl/alu.sv`, `rtl/control.sv` | [`6e78ace`](https://github.com/AlfredHong2006/Team10/commit/6e78ace), [`6b4b0ee`](https://github.com/AlfredHong2006/Team10/commit/6b4b0ee) |
| Memory and Writeback stages | `rtl/memory.sv`, `rtl/writeback.sv`, `rtl/datamem.sv` | [`e01e917`](https://github.com/AlfredHong2006/Team10/commit/e01e917) |
| Decode stage interface corrections | `rtl/decode_stage.sv` | [`990c93a`](https://github.com/AlfredHong2006/Team10/commit/990c93a) |
| Top-level pipeline integration | `rtl/top.sv`, `rtl/pipe_*.sv` | [`e5eca33`](https://github.com/AlfredHong2006/Team10/commit/e5eca33), [`042c0fd`](https://github.com/AlfredHong2006/Team10/commit/042c0fd), [`f1c8f4c`](https://github.com/AlfredHong2006/Team10/commit/f1c8f4c), [`9d86e5c`](https://github.com/AlfredHong2006/Team10/commit/9d86e5c) |
| Execute stage unit testbench (15 tests) | `tb/tests/execute_tb.cpp` | [`f0e03f4`](https://github.com/AlfredHong2006/Team10/commit/f0e03f4) |
| Register-file timing debugging and integration | `rtl/regfile.sv` | [`ded51ec`](https://github.com/AlfredHong2006/Team10/commit/ded51ec) (Pravi's implementation: 3.7) |
| Hazard unit integration and system verification (5/5 pass) | `rtl/top.sv` | [`8c74c2a`](https://github.com/AlfredHong2006/Team10/commit/8c74c2a) |

### 3.1 Architecture and Interface Specification

During Phase 1, inconsistencies between module interfaces caused significant integration difficulties. Therefore, the architecture and interface specification were established before implementation.

The processor was separated into five stage modules, connected by four pipeline registers, with an independent Hazard Unit.

`Fetch -> FD -> Decode -> DE -> Execute -> EM -> Memory -> MW -> Writeback`

This enabled parallel development, clear module ownership, isolated unit testing and easier integration of subsequent extensions. `top.sv` was therefore primarily used to interconnect modules.

Port names, signal widths, control encodings and pipeline register contents were standardised, following H&H's stage suffix conventions (F/D/E/M/W).

The lecture architecture was adapted rather than directly reproduced:

| H&H Architecture | Proposed Architecture |
|------------------|-----------------------|
| `StallF`         | `Stall`               |
| `StallD`         | `Stall`               |
| `FlushD`         | `Flush`               |
| `FlushE`         | `Flush \| Stall`      |

The functionality of four conventional hazard signals was retained using two outputs, with the additional logic implemented in `top.sv`. The Decode-to-Execute register must be cleared during both a load-use stall and a control-flow flush.

Falling-edge register-file writes were specified to allow Decode to access values written back within the same clock cycle, before the next rising edge, resolving dependencies where the consumer is three instructions behind the producer.




### 3.2 Pipelined Control Unit

The single-cycle Control Unit was adapted for the separation of Decode and Execute. `Zero` and `PCSrc` were removed, as branch evaluation and PC redirection now occur in Execute.


Three control signals were introduced:

| Signal   | Function                             |
|----------|--------------------------------------|
| `Branch` | Indicates a conditional branch       |
| `Jump`   | Indicates an unconditional jump      |
| `Jalr`   | Selects a register-based jump target |

```systemverilog
    7'b1100111: begin                   //I-type: jalr: PC=rs1+imm, rd = PC+4
        ResultSrc =     2;              //PC+4
        RegWrite =      1;
        ALUSrc =        1;
        ImmSrc =        0;              //I
        ALUControl =    0;              //add: PC = rs1 + imm
        Jump =          1;
        Jalr =          1;
    end
```

*Separating `Jump` and `Jalr` distinguishes whether PC redirection occurs from how the target address is calculated. `ResultSrc = 2` ensures the return address (PC+4), rather than the jump target, is written to `rd`.*

#### LUI Redesign

In Phase 1, LUI routed `ImmExt` directly to the writeback multiplexer using `ResultSrc = 2'b11`, bypassing the ALU. However, if a dependent ADDI instruction is in Execute whilst LUI is in Memory, the existing forwarding path would provide `ALUResultM` rather than the immediate.

Two options were considered:

1. Introduce an additional forwarding multiplexer in Memory and propagate `ImmExt` through the subsequent pipeline registers.
2. Pass `ImmExt` through the ALU by introducing an additional ALU operation.

Option 2 was chosen, avoiding an additional multiplexer and the propagation of `ImmExt` through the E/M and M/W registers.

```systemverilog
    7'b0110111:begin                    //U - type: lui
    RegWrite =          1;
    ImmSrc =            4;
    ResultSrc =         0;
    ALUSrc =            1;
    ALUControl =        7;
    end
```
![Single-cycle LUI](images/Pipeline_SingleCycle.jpeg)
![Pipelined LUI](images/Pipeline_LUI.jpeg)

*LUI now produces its result through `ALUResultE`, allowing forwarding from Memory through the existing forwarding path.*

### 3.3 Fetch Stage

The key difference from the single-cycle implementation is that PC redirection now originates from the Execute stage.

```systemverilog
assign PCPlus4F = PCF + 4; //Adder
assign PCNextF = PCSrcE ? PCTargetE: PCPlus4F; //Mux before insmem
```

*`PCNextF` selects either the next sequential instruction address or the target address calculated in Execute.*

The Program Counter now contains an enable input, allowing it to retain its current value during a stall.

```systemverilog
always_ff @(posedge clk) begin

    if (rst) PC <= 32'hBFC00000;
    else if (en) PC <= PCNext;
end
```

```systemverilog
pc pc(
    .clk(clk),
    .rst(rst),
    .en(!Stall), //update the PC
    .PCNext(PCNextF),
    .PC(PCF)
);
```

*The enable input is connected to the inverse of `Stall`.*

During a load-use hazard, the PC and F/D register retain their current values whilst a bubble is inserted into Execute and the D/E register is cleared to prevent the dependent instruction from advancing prematurely. This allows the load instruction to advance through the pipeline before the dependent instruction proceeds.

Separating the PC register from its combinational next-address logic in Phase 1 meant that only a minor modification to `pc.sv` was required to accommodate stalling.


### 3.4 Execute Stage

The Execute stage contains two forwarding multiplexers, an ALU source multiplexer, the ALU, branch resolution logic and jump target selection.

Following the lecture architecture, two forwarding multiplexers were implemented using the following encodings:

| ForwardAE / ForwardBE | Source                                  |
|-----------------------|-----------------------------------------|
| `00`                  | Register-file operand (`RD1E` / `RD2E`) |
| `01`                  | Writeback (`ResultW`)                   |
| `10`                  | Memory (`ALUResultM`)                   |

**Forwarding MUX A**

```systemverilog
always_comb begin //Forward MuxA
    SrcAE =  0;

    case (ForwardAE)
    2'b00: SrcAE = RD1E;
    2'b01: SrcAE = ResultW;
    2'b10: SrcAE = ALUResultM; 
    default:;
    endcase
end
```

*Supplies the first ALU operand.*

**Forwarding MUX B**

```systemverilog
always_comb begin //Forward MuxB
    WriteDataE =  0;

    case (ForwardBE)
    2'b00: WriteDataE = RD2E;
    2'b01: WriteDataE = ResultW;
    2'b10: WriteDataE = ALUResultM; 
    default:;
    endcase

end

assign SrcBE = ALUSrcE? ImmExtE: WriteDataE; //Mux after MuxB
```

![Execute-stage datapath](images/Pipeline_Execute.jpeg)

*Execute-stage datapath adapted from the H&H lecture architecture. Red annotations highlight the additional JALR target selection and relevant datapath connections.*

Store instructions such as `sb` calculate the memory address using `rs1 + ImmExt`, whilst the value written to memory originates from `rs2`.

For example:

```assembly
addi x1, x0, 2
sb   x1, 0(x3)
```

*ADDI sets x1 to 2, and SB stores this value at the memory address held in x3. Without forwarding, SB reads the old value of x1 as ADDI has not yet reached Writeback.*

Placing the forwarding multiplexer before the `ALUSrcE` multiplexer means `WriteDataE` receives the forwarded value (2), whilst `SrcBE` selects the immediate (0) for address calculation. This accommodates forwarding for both arithmetic and store instructions.

**Branch Resolution and Jump Target Selection**

```systemverilog
assign PCSrcE = JumpE | (BranchE & CondE);

assign PCTargetE = JalrE? {ALUResultE[31:1], 1'b0}:  PCE + ImmExtE; //from the diagram
```

*Separating PC redirection from target selection allows conditional branches and unconditional jumps to share the same one-bit `PCSrcE` signal, whilst `JalrE` independently selects the target calculation.*

| Instruction | Redirect condition         | Target                          |
|-------------|----------------------------|---------------------------------|
| `bne`       | Branch condition satisfied | `PCE + ImmExtE`                 |
| `jal`       | Always                     | `PCE + ImmExtE`                 |
| `jalr`      | Always                     | `ALUResultE` with bit 0 cleared |

For JALR, the existing ALU is reused to calculate `rs1 + ImmExtE`, avoiding an additional adder. Bit 0 is cleared in accordance with the RISC-V specification.

**ALU Modifications**

The `Zero` output was replaced with `Cond`, indicating whether the branch condition is satisfied rather than whether the operands are equal.

Pravallika implemented the initial ALU modifications, which were subsequently corrected to separate branch-condition evaluation (`Funct3`) from arithmetic operations (`ALUControl`).

```systemverilog
    case (Funct3) //comparison for branch taken
        3'b000: Cond = (SrcA == SrcB);
        3'b001: Cond = (SrcA != SrcB);
        default :;
    endcase

    case (ALUControl) //what to compute
        3'b000: ALUResult = SrcA + SrcB; //addi
        3'b001: ALUResult = SrcA - SrcB; //bne comparison
        3'b111: ALUResult = SrcB; //pass srcb
        default: ;
    endcase
```

*This separates the arithmetic operation from the branch comparison, allowing additional branch conditions to be introduced without modifying the `PCSrcE` logic.*


### 3.5 Memory and Writeback Stages

**Memory Stage**

The Memory stage wraps Pravallika's `datamem` module. Although simple, maintaining a separate stage isolates memory implementation from the rest of the datapath, facilitating subsequent cache integration.

```systemverilog
datamem datamem (
    .clk (clk),
    .WE(MemWriteM),
    .word(1'b0),
    .A(ALUResultM),
    .WD(WriteDataM),
    .RD(ReadDataM)
);
```

*Memory addresses are calculated by the Execute-stage ALU, whilst `WriteDataM` carries the potentially forwarded store data. The `word` input is set to 0 as only byte-access instructions (`lbu` and `sb`) are required at this stage.*

**Writeback Stage**

```systemverilog
always_comb begin
    ResultW = ALUResultW;

    case(ResultSrcW)
    2'b00: ResultW = ALUResultW;
    2'b01: ResultW = ReadDataW;
    2'b10: ResultW = PCPlus4W;
    default:;
    endcase
end
```

*`ResultW` is supplied to both the register file in Decode and the forwarding multiplexers in Execute, allowing the final selected result to be forwarded regardless of its source.*






### 3.6 Top-Level Integration

All inter-stage signals were explicitly declared and grouped by stage before module instantiation, avoiding the implicit one-bit net issues encountered during Phase 1.

Signals not required by a stage, such as `PCPlus4E`, `RdE` and `RegWriteE`, were connected directly between pipeline registers rather than unnecessarily passing through the stage module.

I also corrected several interface inconsistencies during integration, including:
- Register-file port names and the missing `a0` output in Ridhima's Decode stage.
- Unused signal warnings in `datamem.sv`.
- Incorrect connections between `PCD` and `PCDout`.

The forwarding, stall and flush signals were initially tied to zero, allowing the datapath wiring to be completed before hazard integration.

### 3.7 Hazard Integration and Verification

#### Execute Stage Unit Testing

Before integration, I wrote 15 unit tests using GoogleTest to independently verify each component of the Execute stage.

Each input was initialised to zero before every test, with only the inputs relevant to the particular test being modified.

| Component tested                      | Number of tests |
|---------------------------------------|----------------:|
| Forwarding MUX A                      |               3 |
| Forwarding MUX B                      |               3 |
| Register/immediate selection          |               2 |
| PC-relative and JALR target selection |               2 |
| ALU subtraction                       |               1 |
| LUI pass-through                      |               1 |
| Unconditional jump                    |               1 |
| BNE (taken and not taken)             |               2 |
| **Total**                             |          **15** |

For the forwarding multiplexers, each of the three input selections was tested individually. `0x11111111` was used to detect potential signal-width truncation, following the implicit one-bit net issues encountered during Phase 1.

**JALR Target Selection**

```cpp
TEST_F(ExecuteTestbench, Target_Jalr) //JalrE = 1: PCTargetE = rs1 + imm, bit 0 is cleared
{
    top->JalrE = 1;
    top-> RD1E = 0x111; //RD1E -> SrcAE = 0x111
    top-> ALUSrcE = 1; //
    top-> ImmExtE = 0x110; //SrcBE (ALUSrcE = 1) -> SrcBE = 0x110

    top->eval();
    EXPECT_EQ(top-> PCTargetE,0x220);
}
```

*An odd sum (`0x221`) was deliberately chosen to verify both target selection and the clearing of bit 0. An even sum would not detect whether bit 0 is cleared.*

**LUI Pass-Through**

```cpp
TEST_F(ExecuteTestbench, Pass) //LUI pass -> nothing is done
{
    top->ALUControlE = 0b111; //Pass SrcBE operation
    top-> ALUSrcE = 1; //SrcBE = ImmExtE
    top-> ImmExtE = 0xFFFFF000; //bottom 12 bits of U-type is Zero
    top-> RD1E = 2; //would see 0xFFFFF002 if it was wrong

    top->eval();
    EXPECT_EQ(top->ALUResultE,0xFFFFF000);
}
```

*A non-zero first operand was used to distinguish the pass-through operation from addition, which would incorrectly produce `0xFFFFF002`.*

**All 15 Execute-stage unit tests passed.**

#### Hazard Unit Integration

Ojas implemented the Hazard Unit according to the interface specification, which I subsequently integrated into `top.sv`.

| Hazard            | PC       | F/D   | D/E   |
|-------------------|----------|-------|-------|
| Load-use          | Hold     | Hold  | Clear |
| Taken branch/jump | Redirect | Clear | Clear |

During a load-use hazard, clearing D/E inserts a bubble into Execute whilst allowing the load instruction to advance. For a taken branch or jump, both F/D and D/E are cleared to discard the two wrong-path instructions.

#### Register-File Timing and System Verification

Following hazard integration, only 2/5 reference programs passed.

| Instruction   | Cycle 1 | Cycle 2 | Cycle 3 | Cycle 4 | Cycle 5 | Cycle 6 |
|---------------|:-------:|:-------:|:-------:|:-------:|:-------:|:-------:|
| Producer      |    F    |    D    |    E    |    M    |  **W**  |         |
| Instruction 2 |         |    F    |    D    |    E    |    M    |    W    |
| Instruction 3 |         |         |    F    |    D    |    E    |    M    |
| Consumer      |         |         |         |    F    |  **D**  |    E    |

*With rising-edge writes, the consumer captures a stale register value. By the time it reaches Execute, the producer has left the pipeline, making forwarding ineffective.*

The register file still used `posedge` as Pravallika's falling-edge modification had been merged into `main` rather than `Pipeline`. Cherry-picking her commit ([`ded51ec`](https://github.com/AlfredHong2006/Team10/commit/ded51ec)) resolved this issue.

**All 5/5 reference programs passed without NOP insertion** ([`8c74c2a`](https://github.com/AlfredHong2006/Team10/commit/8c74c2a)).

## 4. Cache Hierarchy

### 4.0 Summary of Contributions

| Contribution                                                                 | Files                                                               | Commits                                                                                                                                                                                                    |
|------------------------------------------------------------------------------|---------------------------------------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Cache architecture, design specification and interface standardisation       | `docs/cache-spec.md`                                                | [ea25862](https://github.com/AlfredHong2006/Team10/commit/ea25862), [2183733](https://github.com/AlfredHong2006/Team10/commit/2183733)                                                                     |
| Extended data memory to support word writes                                  | `rtl/datamem.sv`                                                    | [3cdaf1a](https://github.com/AlfredHong2006/Team10/commit/3cdaf1a)                                                                                                                                         |
| Parameterised main memory latency and unit testing                           | `rtl/main_memory.sv`, `tb/tests/main_memory_tb.cpp`                 | [1dcb0ae](https://github.com/AlfredHong2006/Team10/commit/1dcb0ae)                                                                                                                                         |
| Memory stage redesign: byte selection, byte merging and memory request logic | `rtl/memory.sv`, `rtl/top.sv`                                       | [d895371](https://github.com/AlfredHong2006/Team10/commit/d895371)                                                                                                                                         |
| 16 KB two-way set-associative L2 cache                                       | `rtl/L2_cache.sv`                                                   | [7934f20](https://github.com/AlfredHong2006/Team10/commit/7934f20)                                                                                                                                         |
| Cache storage debugging and reset logic corrections                          | `rtl/cache_storage.sv`                                              | [3c956c9](https://github.com/AlfredHong2006/Team10/commit/3c956c9), [9c202d5](https://github.com/AlfredHong2006/Team10/commit/9c202d5)                                                                     |
| L2 cache unit testing                                                        | `tb/tests/L2_cache_tb.cpp`                                          | [338577d](https://github.com/AlfredHong2006/Team10/commit/338577d)                                                                                                                                         |
| Cache hierarchy integration, pipeline freeze and system verification         | `rtl/memory.sv`, `rtl/top.sv`, `rtl/hazard.sv`, `rtl/cache_ctrl.sv` | [65741d5](https://github.com/AlfredHong2006/Team10/commit/65741d5), [5251726](https://github.com/AlfredHong2006/Team10/commit/5251726), [d20f825](https://github.com/AlfredHong2006/Team10/commit/d20f825) |

### 4.1 Architectural Decisions and Trade-offs

The following architecture was decided upon:

| Design decision         | Choice                              | Justification                                                                                  |
|-------------------------|-------------------------------------|------------------------------------------------------------------------------------------------|
| Hierarchy               | L1 & L2                             | Allows blocks no longer present in L1 to remain accessible at a lower latency than main memory |
| Associativity           | Two-way                             | Reduces conflict misses without significant additional complexity                              |
| L1 capacity             | 4 KB                                | Meets the project requirements                                                                 |
| L2 capacity             | 16 KB                               | Provides greater storage capacity than L1                                                      |
| Block size              | One word                            | Simplifies allocation without requiring multiple word transfers                                |
| Replacement policy      | LRU                                 | Retains the most recently accessed blocks                                                      |
| Write policy            | Write-through                       | Avoids dirty bits and write-back logic upon eviction                                           |
| Allocation policy       | Write-allocate                      | Allows subsequent loads to benefit from previous stores                                        |
| Inclusion policy        | Non-inclusive                       | L2 evictions do not require invalidation of L1                                                 |
| Additional read latency | L1: 0, L2: 2, Main Memory: 4 cycles | Models the different access latencies within the hierarchy                                     |

Write-through was chosen over write-back to simplify the design, ensuring that main memory remains up to date without requiring dirty bits or additional eviction logic.

However, memory traffic is increased with write-through, as upon every store, main memory is updated.Moreover, using one-word blocks also limits the benefits of spatial locality. What would be better is to fetch neighbouring words together.

The interface (`Req`, `WE`, `A`, `WD`, `RD`, `Ready`) was also standardised across each level of the hierarchy, allowing incremental integration.

### 4.2 L2 Cache

I implemented a 16 KB L2 cache using Pravallika's parameterised `cache_storage.sv`, allowing the same storage module to be reused for both L1 and L2.

```systemverilog
assign ReplaceWay = !V0 ? 1'b0: (!V1 ?1'b1: U); //Way0 empty -> 0, else Way1 empty -> 1, Else use U and kick LRU

assign Alloc = Req&& !Hit && MemReady; //MM word arrived, and miss -> Allocate
assign StorageWE = WE || Alloc;
assign Way = Hit? Hit1: ReplaceWay; // hit updates the line & miss replaces.
assign WData = WE? WD: MemRD; // store writes own - fill writes Main Memory

assign UWE = (HitReady || Alloc || WE) ;//WE: Update
assign UNext = !Way; // Other way becomes LRU
```

- Invalid ways are prioritised before evicting the LRU block.
- `Way` selects the existing block on a hit, or the replacement block on a miss.
- Writes take priority over simultaneous fills to prevent stale data from being allocated.
- Initially, I misunderstood LRU as FIFO. Updating `U` on read hits, rather than only on allocation, ensures that replacement is based on access order rather than insertion order.

A Verilator limitation prevented non-blocking assignments to arrays within reset loops. Thus, I converted the valid and LRU bits into packed vectors, allowing them to be reset directly.

```systemverilog
cV0 <= '0;
cV1 <= '0;
cU <= '0;
```

### 4.3 Main Memory and Latency Modelling

As our existing data memory had asynchronous reads, I introduced a parameterised delay counter to model main memory latency and demonstrate the benefit of the cache hierarchy.

```systemverilog
logic [7:0] Counter;
assign Ready = Req && (Counter == N_DELAY); // ready = 1 if both true

always_ff @ (posedge clk)begin
    if (Ready || !Req || rst)
    Counter <=8'd0; //if rst: CPU reset, !Req: no read ask so nothing to count, Ready: Read has finished.
    else Counter <= Counter + 8'd1; //waiting -> Count
end
```

The counter resets on 3 conditions:
1. The CPU is reset.
2. The read has been completed.
3. There is no outstanding request.

L2 takes a similar approach: 2 additional cycles on an L2 hit and 4 additional cycles on main memory access (in the case of a miss in both L1 and L2).

### 4.4 Memory Stage Redesign

As both caches store whole words, byte handling was moved into `memory.sv`.

- `sb`: replaces the corresponding byte whilst retaining the other 3 bytes.

```systemverilog
2'b01: StoredWord = {Word[31:16], WriteDataM[7:0], Word[7:0]};
```

- `lbu`: selects and zero-extends the corresponding byte.

Thus, we extended `datamem.sv` to support 4-byte writes.

```systemverilog
assign MemReqM = MemWriteM | (ResultSrcM == 2'b01); //Load: 2'b01 or store
```

`MemReqM` ensures that only load and store instructions trigger memory requests.

### 4.5 Pipeline Freeze and Integration

`Freeze` was introduced via the Hazard Unit:

```systemverilog
assign Freeze = MemStall;
```

Unlike a load-use stall, a cache miss freezes the PC and all four pipeline registers.

```systemverilog
.clr(Flush & !Freeze), // prevents branch flushes from clearing FD whilst frozen
```

Integration with no additional latency resulted in 5/5 tests passing. However, the introduction of latency reduced this to 3/5.

Thus, enabling L2 and main memory delays separately helped isolate the problem and identify an error which would otherwise have been difficult to spot.

| L2 delay      | Main memory delay | PDF result |
|---------------|-------------------|------------|
| 0             | 0                 | 15363      |
| 2             | 0                 | 15350      |
| 0             | 4                 | 14770      |
| 2             | 4                 | 14760      |
| 2 (after fix) | 4 (after fix)     | 15363      |

```systemverilog
.en(!Stall | Freeze),   // incorrect
.en(!(Stall | Freeze)), // corrected
```

The incorrect expression inverted only `Stall`, rather than the entire expression. Thus, whenever `Freeze = 1`, the F/D register remained enabled whilst the PC was frozen, leading to an incorrect instruction propagation.

Following the correction, all 5 test cases passed.

### 4.6 Verification

| Testbench            | Tests                                          | Result |
|----------------------|------------------------------------------------|--------|
| `main_memory_tb.cpp` | Read latency, no request, reset during request | 3/3    |
| `L2_cache_tb.cpp`    | Miss followed by hit, write-through, LRU       | 3/3    |
| `verify.cpp`         | Reference programs with additional latency     | 5/5    |

To differentiate between LRU and FIFO, 3 addresses were used (`0x0000`, `0x2000`, `0x4000`) with the same set index but different tags.

By accessing `0x0000` again before allocating `0x4000`, `0x2000` should be evicted under LRU, whereas FIFO would evict `0x0000`.

## 5. Extensions

### 5.0 Summary of Contributions

| Contribution                                                                                | Files                                                                                     | Commits                                                                                                                                |
|---------------------------------------------------------------------------------------------|-------------------------------------------------------------------------------------------|----------------------------------------------------------------------------------------------------------------------------------------|
| Implementation of all eight RV32M instructions, including signedness and edge-case handling | `rtl/muldiv.sv`                                                                           | [feca881](https://github.com/AlfredHong2006/Team10/commit/feca881), [1f05e29](https://github.com/AlfredHong2006/Team10/commit/1f05e29) |
| RV32M control logic and pipeline integration                                                | `rtl/control.sv`, `rtl/decode_stage.sv`, `rtl/pipe_de.sv`, `rtl/execute.sv`, `rtl/top.sv` | [f788089](https://github.com/AlfredHong2006/Team10/commit/f788089)                                                                     |
| Standalone RV32M unit testing and debugging                                                 | `tb/tests/muldiv_tb.cpp`, `rtl/muldiv.sv`                                                 | [1f05e29](https://github.com/AlfredHong2006/Team10/commit/1f05e29)                                                                     |
| CPU-level RV32M integration testing                                                         | `tb/asm/6_muldiv.s`, `tb/tests/verify.cpp`                                                | [f788089](https://github.com/AlfredHong2006/Team10/commit/f788089)                                                                     |

### 5.1 RV32M Arithmetic Unit

All eight RV32M instructions share the same R-type opcode (`0110011`) and `funct7` (`0000001`). Thus, `Funct3` is used to distinguish between the eight operations.

| Instruction | `funct3` | `SrcA`   | `SrcB`   | Result           |
|-------------|----------|----------|----------|------------------|
| MUL         | `000`    | Any      | Any      | `Product[31:0]`  |
| MULH        | `001`    | Signed   | Signed   | `Product[63:32]` |
| MULHSU      | `010`    | Signed   | Unsigned | `Product[63:32]` |
| MULHU       | `011`    | Unsigned | Unsigned | `Product[63:32]` |
| DIV         | `100`    | Signed   | Signed   | `SrcA / SrcB`    |
| DIVU        | `101`    | Unsigned | Unsigned | `SrcA / SrcB`    |
| REM         | `110`    | Signed   | Signed   | `SrcA % SrcB`    |
| REMU        | `111`    | Unsigned | Unsigned | `SrcA % SrcB`    |

As multiplication of two 32-bit operands can produce a 64-bit result, I used sign extension and zero extension to obtain the three different products:

```systemverilog
assign Result_SS = {{DATA_WIDTH{SrcA[DATA_WIDTH-1]}}, SrcA}*{{DATA_WIDTH{SrcB[DATA_WIDTH-1]}}, SrcB};
assign Result_SU = {{DATA_WIDTH{SrcA[DATA_WIDTH-1]}}, SrcA} * {{DATA_WIDTH{1'b0}},SrcB};
assign Result_UU = {{DATA_WIDTH{1'b0}},SrcA} * {{DATA_WIDTH{1'b0}},SrcB};
```

The lower 32 bits are independent of operand signedness, so `MUL` can reuse `Result_SS`.

For division and remainder, I referred to the [official RISC-V M-extension specification](https://docs.riscv.org/reference/isa/v20260120/unpriv/m-st-ext.html):

> The quotient of division by zero has all bits set, and the remainder of division by zero equals the dividend. Signed division overflow occurs only when the most-negative integer is divided by −1. The quotient of a signed division with overflow is equal to the dividend, and the remainder is zero. Unsigned division overflow cannot occur.

```systemverilog
assign SafeSrcB = (DivByZero || SignedOverflow) ? {{(DATA_WIDTH-1){1'b0}}, 1'b1}: SrcB; //pass B if safe
assign QuotientSigned = $signed(SrcA) / $signed (SafeSrcB); //$signed casts as two's-compliment
assign RemainderSigned = $signed(SrcA) % $signed(SafeSrcB);
```

`SafeSrcB` substitutes the divisor with 1 for signed division and remainder in either exceptional case, whilst the output logic returns the result specified by RISC-V.

Whilst combinational multiplication and division had simplified the  pipeline integration, the divider could potentially lengthen the critical path through Execute, which would reduce the maximum clock frequency. Instead, an iterative divider could both reduce hardware resource usage and shorten this path, only at the cost of additional execution cycles and pipeline-control logic. These trade-offs were not evaluated through synthesis.

### 5.2 Pipeline Integration

A separate `MulDiv` control signal was implemented rather than expanding `ALUControl`.

Within the R-type opcode (`0110011`), RV32M instructions are identified by `funct7 = 7'b0000001`.

```systemverilog
if (instr[31:25] == 7'b0000001) begin //funct7: Multiply,Divide,REM
    MulDiv =        1;
    RegWrite=       1;
end
```

`MulDivD` is propagated through the D/E pipeline register to `MulDivE`, whilst accounting for reset, clear and freeze.

The forwarded operands are connected to `muldiv`, and a multiplexer was created to select between the ALU and RV32M results, allowing reuse of the existing forwarding and writeback paths without modifying the hazard unit.

```systemverilog
muldiv muldiv(
    .SrcA(SrcAE),
    .SrcB(SrcBE),
    .Funct3(Funct3E),
    .MulDivResult(MulDivResultE)
);

assign ALUResultE = MulDivE ? MulDivResultE : ALUOutE;
```


### 5.3 Debugging and Verification

Initially, signed division and remainder operations incorrectly returned 1 and 0 respectively. `SafeSrcB`, `QuotientSigned` and `RemainderSigned` were not explicitly declared, resulting in implicit one-bit nets rather than 32-bit signals. This was resolved by explicitly declaring their widths:


```systemverilog
logic [DATA_WIDTH-1:0] SafeSrcB;
logic [DATA_WIDTH-1:0] QuotientSigned;
logic [DATA_WIDTH-1:0] RemainderSigned;
```

This was a recurrence of the implicit-net issue I encountered during Phase 1, which could have been prevented through stricter compilation checks.

All 10 standalone tests passed, covering all eight instructions, signed division by zero and signed overflow.

`6_muldiv.s` was written to test pipeline integration and forwarding.

```assembly
li t1, 2                #put 2 in t1
li t2, 3                #put 3 in t2
mul t3, t1, t2          #multiply 3*2 = 6
add a0, t3, t3          #a0 = t3*2 = 12, to test forwarding
```

The immediate use of `t3` by ADD tests whether the multiplication result is correctly forwarded. The subsequent division and remainder operations give an expected final value of 16 in `a0`.

Following integration, all 12 CPU tests passed, including `TestMulDiv`, the five original reference programs and the additional verification programs.

```text
[==========] 12 tests from 1 test suite ran. (2228 ms total)
[  PASSED  ] 12 tests.
```






## 6. Extension 2: AMAT Experiment

### 6.1 Motivation

Previous tests established the functional correctness of the cache hierarchy, but did not directly quantify memory-access latency.

Using performance counters from Ojas, we implemented three workloads to investigate both conflict misses and temporal locality, and their effects on AMAT (Average Memory Access Time).

### 6.2 Implementation

Three assembly programs were created, each performing a series of nine `LBU` instructions, with memory addresses chosen to generate different cache behaviours whilst keeping the number of memory accesses constant.

After the ninth load, `a0` is set to 1 to indicate completion. The testbench runs each program and compares the measured counter values against the expected values.

| Counter | What it measures |
|---|---|
| `mem_accesses` | Completed memory accesses |
| `cache_misses` | L1 misses |
| `l2_misses` | Misses in both caches |
| `freeze_cycles` | Cycles spent waiting for memory |

AMAT is calculated using the following formula:

$$
AMAT = 1 + \frac{N_{freeze}}{N_{accesses}}
$$

```cpp
return 1.0 + static_cast<double>(top->freeze_cycles)
           / top->mem_accesses;
```

### 6.3 Theoretical Model

| Access outcome | Additional cycles | Total cycles |
|---|---:|---:|
| L1 hit | 0 | 1 |
| L1 miss, L2 hit | 2 | 3 |
| L1 and L2 miss | 4 | 5 |

*The latencies are non-cumulative, as an L2 miss does not incur the two-cycle delay associated with an L2 hit before accessing main memory. Instead, the request is forwarded to main memory, incurring a four-cycle delay.*

### 6.4 Experimental Design

| Property | L1 | L2 |
|---|---:|---:|
| Capacity | 4 KB | 16 KB |
| Associativity | 2-way | 2-way |
| Block size | 4 bytes | 4 bytes |
| Number of sets | 512 | 2048 |

$$
\text{Set Index} = \left\lfloor\frac{Address}{4}\right\rfloor \bmod N_{sets}
$$

Each block contains four bytes, thus the set mapping repeats every:

- L1: 512 × 4 = 2048 bytes (`0x800`)
- L2: 2048 × 4 = 8192 bytes (`0x2000`)

As `0x2000` is four times `0x800`, the L2 set index repeats every fourth increment of the L1 mapping interval.

| Address | L1 set | L2 set |
|---|---:|---:|
| `0x10000` | 0 | 0 |
| `0x10800` | 0 | 512 |
| `0x11000` | 0 | 1024 |
| `0x11800` | 0 | 1536 |
| `0x12000` | 0 | 0 |

Using this, we can deliberately generate conflict misses in either L1 or both caches by changing the memory addresses.

#### Workloads

| Workload | Addresses | Pattern |
|---|---|---|
| Temporal locality | `0x10000` | AAAAAAAAA |
| L1 conflict | `0x10000`, `0x10800`, `0x11000` | ABCABCABC |
| L1 and L2 conflict | `0x10000`, `0x12000`, `0x14000` | ABCABCABC |

*Temporal locality: One compulsory miss in both caches, followed by eight L1 hits.*

*L1 conflict: Three words compete for two ways in the same L1 set, causing continuous L1 misses. However, the addresses map to different L2 sets, allowing all three words to remain in L2.*

*L1 and L2 conflict: The addresses map to the same set in both caches. As there are only two ways in each set, neither cache can retain all three words, causing continuous misses.*

#### Expected Freeze Cycles

**Temporal locality:** One main-memory access and eight L1 hits.

1 × 4 = 4 freeze cycles.

**L1 conflict:** Three main-memory accesses and six L2 hits.

3 × 4 + 6 × 2 = 24 freeze cycles.

**L1 and L2 conflict:** All nine accesses miss both caches.

9 × 4 = 36 freeze cycles.

### 6.5 Experimental Results

| Measurement | Temporal locality | L1 conflict | L1 and L2 conflict |
|---|---:|---:|---:|
| Memory accesses | 9 | 9 | 9 |
| L1 hits | 8 | 0 | 0 |
| L1 misses | 1 | 9 | 9 |
| L2 hits | 0 | 6 | 0 |
| L2 misses | 1 | 3 | 9 |
| Freeze cycles | 4 | 24 | 36 |
| Predicted AMAT | 1.444 | 3.667 | 5.000 |
| Measured AMAT | 1.444 | 3.667 | 5.000 |
| Test result | PASS | PASS | PASS |

![Predicted vs Measured AMAT](images/AMAT_Results.png)

![Cache Access Distribution](images/AMAT_Cache_Distribution.png)

### 6.6 Evaluation

All three tests passed, with the AMAT/Performance counter values matching our predictions.

Temporal locality resulted in a 71.1% reduction in comparison with continuous misses in both caches.

Despite both conflict workloads having a 100% L1 miss rate, the six L2 hits reduced AMAT by 26.7%, which is demonstrative of the benefit of the L2 cache.

### 6.7 Relevant Files

- [Full AMAT Experiment](https://github.com/AlfredHong2006/Team10/blob/Extensions-AMAT-Experiment/AMAT_README.md)
- [Temporal locality](https://github.com/AlfredHong2006/Team10/blob/Extensions-AMAT-Experiment/tb/asm/amat_temporal.s)
- [L1 conflict](https://github.com/AlfredHong2006/Team10/blob/Extensions-AMAT-Experiment/tb/asm/amat_l1_conflict.s)
- [L1 and L2 conflict](https://github.com/AlfredHong2006/Team10/blob/Extensions-AMAT-Experiment/tb/asm/amat_l2_conflict.s)
- [AMAT Testbench](https://github.com/AlfredHong2006/Team10/blob/Extensions-AMAT-Experiment/tb/tests/top-amat_tb.cpp)
- [Simulation Results](https://github.com/AlfredHong2006/Team10/blob/Extensions-AMAT-Experiment/tb/amat_results.txt)


## 7. Project Management and Technical Leadership

### 7.1 Project Organisation

I established the GitHub repository, directory structure, coding conventions and development workflow.

GitHub Projects was used to allocate tasks based on priority level, track our progress and establish internal deadlines within the team.

Development was divided into four main phases: Single-cycle, Pipeline, Cache and Extensions, with separate development branches per GitHub issue.

| Responsibility         | Contribution                                                         |
|------------------------|----------------------------------------------------------------------|
| Project planning       | Milestones, deadlines and task allocation through GitHub Projects    |
| Repository management  | Branch structure, naming conventions and pull requests               |
| Technical coordination | Processor architecture and standardisation of module interfaces      |
| Code review            | Reviewing implementations before integration                         |
| System integration     | Integrating, debugging and verifying independently developed modules |
| Documentation          | Maintaining design specifications and contribution records           |


### 7.2 Technical Leadership

After the interface inconsistencies I encountered during Phase 1, I established more detailed specifications prior to implementation in the subsequent phases.

In Phase 2, I defined the pipeline stage interfaces, control encodings and pipeline register contents.

In Phase 3, I established the cache architecture, along with standardising the memory interfaces.

My changes were primarily aimed at allowing independently developed modules to be integrated with fewer architectural changes, whilst allowing each person to work on a separate issue.


### 7.3 Workload Distribution

Although tasks were initially distributed evenly, development dependencies and varying rates of progress within our team left some implementation work outstanding. In order to meet our deadlines, I took on additional responsibilities.

Whilst progress was maintained in this way, a substantial proportion of the implementation and integration work was concentrated around one person.

Looking back, I should have monitored dependencies and addressed workload imbalances earlier, rather than continuously absorbing additional responsibilities.


## 8. Personal Reflection

Initially, I approached modules individually, but developed a much stronger understanding of the processor as a complete system. Whilst undertaking the LUI redesign, I noticed how architectural decisions in an earlier phase could introduce complications down the line. Throughout this project, I developed a greater awareness of dependencies and interactions between modules.

Some recurring mistakes I made included implicit-net errors and incorrect Boolean expressions. I've recognised that identifying mistakes is sometimes not enough; preventative measures should be put in place to avoid repeating them.

I had initially set our internal deadlines quite tight as I wanted to explore extensions such as FPGA implementation and out-of-order execution, but I had underestimated how long integration would take and the challenges of working in a group. In future, I would delegate tasks more carefully, taking into account each team member's availability and willingness to take on additional responsibilities, rather than waiting until tasks fell behind schedule.

My approach to verification also improved during the course of the project. Instead of plainly checking outputs, I began to design tests to distinguish between correct and incorrect implementations. I also learnt the importance of isolating variables when debugging, especially during the cache integration.
## 9. Future Improvements

If we had more time, I would have liked to implement our processor on an FPGA and investigate its hardware resource usage and maximum clock frequency, as well as experiment with out-of-order execution, which is used in many modern CPUs.

Nonetheless, this was a very exciting project to undertake. Seeing what happens inside a basic CPU has definitely opened my eyes to the world of hardware design and SystemVerilog!
