# Pravallika – RISC-V Project Contribution Report

## Table of Contents
1. [Introduction](#1-introduction)
2. [Lab 4: ALU and Register File](#2-lab-4-alu-and-register-file)
3. [Data Memory](#3-data-memory)
4. [Vbuddy: PDF Plot and F1 Lights](#4-vbuddy-pdf-plot-and-f1-lights)
5. [Changes for the Pipeline](#5-changes-for-the-pipeline)
6. [Cache Storage](#6-cache-storage)
7. [Extension: Load and Store Instructions](#7-extension-load-and-store-instructions)
8. [Extension: Extra ALU Instructions](#8-extension-extra-alu-instructions)
9. [Final Integration and Documentation](#9-final-integration-and-documentation)
10. [Lessons Learned & Future Work](#10-lessons-learned--future-work)
11. [Reflection](#11-reflection)

---

## 1. Introduction

This document formalises the work that I carried out on the RISC-V core. Throughout, I show evidence via commit hashes so each claim can be checked with `git show`. My main areas of work were the datapath and memory side of the processor: the register file and ALU, the data memory, the EX/MEM and MEM/WB pipeline registers, the cache storage module, Vbuddy testing, and two extensions that implement the remaining RV32I load, store and ALU instructions.

**In summary, my contribution was that I:**

- **Wrote the register file and ALU** in Lab 4, and later changed both for the pipeline (falling-edge register writes, a pass-through ALU operation and a branch condition output);
- **Designed the data memory**, with byte and word access and a bounds check, and the **EX/MEM and MEM/WB pipeline registers**;
- **Wrote the cache storage module** that both the L1 and L2 caches are built from;
- **Ran the PDF and F1 programs on Vbuddy**, writing a Vbuddy testbench for each;
- **Designed two extensions end to end**: the missing loads and stores (`lb`, `lh`, `lw`, `lhu`, `sh`, `sw`) and the missing ALU instructions (`sub`, `and`, `or`, `xor`, `slt`, `sltu`, the shifts, their immediate forms and `auipc`), bringing the CPU to the full RV32I set together with Ojas's branch instructions;
- **Wrote most of the final documentation**, and made a minor contribution to the final integration. Both of my extensions are in the final design on `main`, where all 19 CPU tests pass.

In total I wrote 2 unit testbenches (9 tests) and 6 assembly test programs.

---

## 2. Lab 4: ALU and Register File
### 2.0 Commits
| Responsible for | Commits |
| :--- | :--- |
| ALU, register file, top-level update | [fe0b11f](https://github.com/AlfredHong2006/Team10/commit/fe0b11f) |

### 2.1 Role
In Lab 4, I took Role 2 and worked on the Register File, ALU and the related MUX. The ALU was first built with only what `addi` and `bne` needed.

### 2.2 Register File
The register file holds the 32 general-purpose registers. It has two read ports and one write port, because an R-type instruction reads two registers and writes one.

| Port | Width | Purpose |
| :--- | :---: | :--- |
| `AD1`, `AD2` | 5 | Addresses of the two source registers (`rs1`, `rs2`) |
| `RD1`, `RD2` | 32 | Values read from those registers |
| `AD3`, `WD3`, `WE3` | 5, 32, 1 | Destination register, value to write and write enable |
| `a0` | 32 | Register `x10`, brought out so the testbench and Vbuddy can read the result |

```systemverilog
// read ports (combinational)
assign RD1 = (AD1 == 0) ? '0 : registers[AD1];
assign RD2 = (AD2 == 0) ? '0 : registers[AD2];
assign a0  = registers[10]; // a0 is register x10

// write port (sequential)
always_ff @(posedge clk) begin
    if (WE3 && (AD3 != 0)) begin
        registers[AD3] <= WD3;
    end
end
```

**Key design points:**
- **Reads are combinational**, so a value is available in the same cycle the instruction is decoded.
- **`x0` is always zero.** Reads of register 0 return `'0`, and writes to it are ignored, so an instruction that "writes" `x0` (for example `nop`, which is `addi x0, x0, 0`) has no effect.

### 2.3 ALU
The first ALU supported only the two operations Lab 4 needed, with an `EQ` output that told the control unit whether `bne` should branch:

```systemverilog
EQ = (ALUop1 == ALUop2);

case (ALUctrl)
    3'b000: ALUout = ALUop1 + ALUop2; // addi
    3'b001: ALUout = ALUop1 - ALUop2; // bne comparison
    default: ;
endcase
```

The ALU sets `ALUout = '0` before the `case`, so every path assigns it and no latch is inferred. Alfred later renamed the ports to the team's naming convention (`SrcA`, `SrcB`, `ALUControl`, `ALUResult`) for the single-cycle CPU ([301e7a9](https://github.com/AlfredHong2006/Team10/commit/301e7a9)), and the same ALU was used there with `lui` routed around it.

---

## 3. Data Memory
### 3.0 Commits
| Responsible for | Commits |
| :--- | :--- |
| Async read (`lw`), clocked write (`sb`): created byte-addressable RAM | [07de29a](https://github.com/AlfredHong2006/Team10/commit/07de29a) |
| Added `lbu` (zero-extended byte read) | [5d60977](https://github.com/AlfredHong2006/Team10/commit/5d60977) |
| Bounds check: stores outside the range are ignored | [190e915](https://github.com/AlfredHong2006/Team10/commit/190e915) |
| Unit testbench (4 tests) | [9737070](https://github.com/AlfredHong2006/Team10/commit/9737070) |

### 3.1 Design
I designed the data memory (single cycle RAM) to store bytes in a 128 KiB array and to implement these instructions: sb (store byte), lbu (load byte unsigned), lw (load word). It uses asynchronous reads and synchronous writes, so a load reaches the register file in the same cycle, and a 1-bit `word` input to differentiate between a byte access and a word access. I also added a bounds check to ignore stores outside the address range, which prevents corruption of valid data.

| Property | Value | Reason |
| :--- | :--- | :--- |
| Array | `logic [7:0] mem[0:2**17-1]` | Byte-addressable, 2^17 bytes = 128 KiB, enough for the reference program's data |
| Data loaded at | `0x10000` (`$readmemh("data.hex", mem, 'h10000)`) | The memory map in the brief puts the data at `0x10000` |
| Read | Combinational | The load result reaches the register file in the same cycle |
| Write | Rising clock edge | Only one write per instruction, at the end of the cycle |
| Byte order | Little-endian | The lowest address holds the least significant byte, as in RISC-V |

```systemverilog
// asynchronous read - lbu and lw
always_comb begin
    case (word)
        1'b0: RD = {24'b0, mem[A[ADDR_WIDTH-1:0]]};                          // lbu
        1'b1: RD = {mem[A[ADDR_WIDTH-1:0] + 17'd3], mem[A[ADDR_WIDTH-1:0] + 17'd2],
                    mem[A[ADDR_WIDTH-1:0] + 17'd1], mem[A[ADDR_WIDTH-1:0]]}; // lw
        default: RD = 32'b0;
    endcase
end

// synchronous write, with bounds check
always_ff @(posedge clk) begin
    if (WE && A[31:17] == '0) begin // includes bounds check
        ...
```

**Bounds check:** the array is indexed with the bottom 17 bits of the address, so without a check a store to, for example, `0x20010` would wrap around and overwrite `0x00010`. The condition `A[31:17] == '0` only allows a write when every upper bit is zero, i.e. when the address really is inside the array.

Byte selection was moved into `memory.sv` in the cache stage, so the `word` input is not used (held at 1) in the final design.

### 3.2 Testing
`datamem_tb.cpp` sets the inputs while the clock is low and writes on the rising edge, then checks `RD`:

| Test | What it proves |
| :--- | :--- |
| `Sb_Lbu` | A byte written with `sb` is read back zero-extended by `lbu` |
| `Lw_LE` | Four bytes are read as a little-endian word (`0x44332211`) |
| `NoWrite` | Nothing is written when `WE` is low |
| `BoundsCheck` | A write outside the address range is rejected and does not overwrite valid data |

All 4 tests pass.

<!-- TODO: screenshot of the datamem_tb pass output -->

---

## 4. Vbuddy: PDF Plot and F1 Lights
### 4.0 Commits
| Responsible for | Commits |
| :--- | :--- |
| `pdf.s` plotted on Vbuddy (`tb/pdf_vbuddy.cpp`) | [6e463b8](https://github.com/AlfredHong2006/Team10/commit/6e463b8) |
| F1 lights on Vbuddy (`tb/f1_vbuddy.cpp`, branch `f1-vbuddy`) | [ad7d139](https://github.com/AlfredHong2006/Team10/commit/ad7d139), [9fab0a9](https://github.com/AlfredHong2006/Team10/commit/9fab0a9) |

### 4.1 PDF Plot
The reference program builds a probability distribution function from a data file, then outputs it one bin at a time through `a0`. My testbench runs the CPU and plots `a0` after the build phase, once per bin:

```cpp
constexpr std::uint64_t kWarmupCycles = 200000;
constexpr std::uint64_t kCyclesPerBin = 3;
...
if (cycle >= kWarmupCycles &&
    (cycle - kWarmupCycles) % kCyclesPerBin == 0) {
    vbdPlot(static_cast<int>(top.a0), 0, 255);
    vbdCycle(static_cast<int>(cycle));
}
```

- **Warm-up:** nothing is plotted until the build phase has finished, otherwise the plot would start with the counts while they are still being calculated.
- **Once per bin:** the display loop in `pdf.s` is 3 instructions long (`lbu`, `addi`, `bne`), so on the single-cycle CPU `a0` changes every 3 cycles, and plotting every 3rd cycle draws each bin once.
- Pressing `q` on Vbuddy stops the run.

While doing this I noticed the display loop in `pdf.s` stopped at index 255, so the last bin was never output. I changed the limit to 256 so that all 256 bins are plotted (in the same commit).

<!-- TODO: embed the PDF video or screenshot for gaussian / noisy / triangle -->

### 4.2 F1 Lights
The F1 testbench drives the Vbuddy LED bar from `a0`, using Ojas's F1 assembly. It only updates the bar when `a0` changes, and slows the clock with `usleep` so the light sequence is visible:

```cpp
const auto pattern = static_cast<std::uint32_t>(top.a0);
if (pattern != previous) {
    vbdBar(static_cast<int>(pattern & 0xFF));
    vbdCycle(static_cast<int>(cycle & 0x7FFFFFFF));
    previous = pattern;
}
```

The F1 video is on the `f1-vbuddy` branch at `tb/f1_video.mp4`.

---

## 5. Changes for the Pipeline
### 5.0 Commits
| Responsible for | Commits |
| :--- | :--- |
| ALU change: pass-through operation (`111`), `funct3` input, branch condition output, zero flag removed | [4f321fe](https://github.com/AlfredHong2006/Team10/commit/4f321fe) |
| Falling-edge write in the register file | [3435a30](https://github.com/AlfredHong2006/Team10/commit/3435a30) (cherry-picked onto `Pipeline` by Alfred as [ded51ec](https://github.com/AlfredHong2006/Team10/commit/ded51ec)) |
| EX/MEM and MEM/WB registers | [c7e6cac](https://github.com/AlfredHong2006/Team10/commit/c7e6cac) |

### 5.1 ALU Change
For the pipeline, branches are resolved in Execute, so the ALU had to tell Execute whether the branch condition holds, instead of giving a `Zero` flag for the control unit. `lui` also needed a way to pass the immediate straight through the ALU, so it can be forwarded like any other ALU result. I added:

- a **pass-through operation** (`111`: `ALUResult = SrcB`), used by `lui`;
- a **branch condition output** (`Cond`) in place of `Zero`;
- a **`funct3` input**, so the condition can depend on the branch type.

My first version replaced the `ALUControl` input with `funct3`, which mixed up two different jobs: choosing the operation and choosing the branch condition. Alfred corrected this in [6e78ace](https://github.com/AlfredHong2006/Team10/commit/6e78ace), keeping `ALUControl` for the operation and adding `Funct3` as a separate input that only chooses the branch condition:

```systemverilog
case (Funct3) // comparison for branch taken
    3'b000: Cond = (SrcA == SrcB);
    3'b001: Cond = (SrcA != SrcB);
    default: ;
endcase

case (ALUControl) // what to compute
    3'b000: ALUResult = SrcA + SrcB;
    3'b001: ALUResult = SrcA - SrcB;
    3'b111: ALUResult = SrcB;        // pass srcb (lui)
    default: ;
endcase
```

This split meant my later ALU extension and Ojas's branch instructions could be added without changing each other's code (see [section 8](#8-extension-extra-alu-instructions)).

### 5.2 Falling-Edge Register File
The register file writes on the falling edge so a value written in Writeback can be read in Decode in the same cycle.

```systemverilog
always_ff @(negedge clk) begin
    if (WE3 && (AD3 != 0)) begin
        registers[AD3] <= WD3;
    end
end
```

Without this, an instruction three places behind a write would read the old value, because Writeback writes at the end of the cycle while Decode reads during it. The forwarding unit only covers the Memory and Writeback stages into Execute, so this case would need a third forwarding path. Writing in the first half of the cycle and reading in the second half removes it.

I first committed this change on a branch that was merged into `main` instead of `Pipeline` ([3435a30](https://github.com/AlfredHong2006/Team10/commit/3435a30)), so the pipelined CPU still wrote on the rising edge until Alfred cherry-picked my commit across ([ded51ec](https://github.com/AlfredHong2006/Team10/commit/ded51ec)).

### 5.3 EX/MEM and MEM/WB Registers
These are registers that carry the control and data signals between stages, with a synchronous reset. Each one copies every signal the later stages need, so an instruction keeps its own values as it moves down the pipeline.

| Register | Data carried | Control carried |
| :--- | :--- | :--- |
| `pipe_em` (Execute → Memory) | `ALUResult`, `WriteData`, `PCPlus4`, `Rd` | `ResultSrc`, `MemWrite`, `RegWrite` (and later `Funct3`) |
| `pipe_mw` (Memory → Writeback) | `ALUResult`, `ReadData`, `PCPlus4`, `Rd` | `ResultSrc`, `RegWrite` |

`MemWrite` stops at Memory because no later stage needs it, and `ResultSrc` and `RegWrite` go all the way to Writeback, where the result is chosen and written. `Rd` and `RegWrite` are also what the hazard unit compares for forwarding.

In the cache stage, the pipeline registers gained an `en` input (added by Ridhima in [f0c2529](https://github.com/AlfredHong2006/Team10/commit/f0c2529)), so the whole pipeline can freeze on a cache miss. Reset has priority, and when `en` is low the register holds its value:

```systemverilog
always_ff @(posedge clk) begin
    if (rst) begin
        ALUResultM <= '0;
        ...
    // holds current state when en = 0 (frozen during cache stall)
    end else if (en) begin
        ALUResultM <= ALUResultE;
        ...
    end
end
```

---

## 6. Cache Storage
### 6.0 Commits
| Responsible for | Commits |
| :--- | :--- |
| First version: single-structure layout | [b62d01a](https://github.com/AlfredHong2006/Team10/commit/b62d01a) |
| Separate arrays per field | [e5a1345](https://github.com/AlfredHong2006/Team10/commit/e5a1345) |
| Port names matched to spec | [4fefa0d](https://github.com/AlfredHong2006/Team10/commit/4fefa0d) |
| Fixed errors in async read and reset | [73de639](https://github.com/AlfredHong2006/Team10/commit/73de639) |
| Unit testbench (5 tests) | [aa01317](https://github.com/AlfredHong2006/Team10/commit/aa01317) |

### 6.1 Specification
The cache follows Alfred's spec: 2-way set-associative, one 32-bit word per block, and one LRU bit per set. The storage module only holds the contents; Ojas's L1 controller and Alfred's L2 controller decide what to read and write.

| | L1 | L2 |
| :--- | :--- | :--- |
| Sets | 512 (`SET_BITS = 9`) | 2048 (`SET_BITS = 11`) |
| Tag | 21 bits (`[31:11]`) | 19 bits (`[31:13]`) |
| Per way | valid bit, tag, 32-bit data | valid bit, tag, 32-bit data |
| Per set | one LRU bit `U` | one LRU bit `U` |

The tag width is calculated from the parameters (`TAG_WIDTH = ADDR_WIDTH - SET_BITS - 2`), so the same module builds both caches. Alfred reused it for the 16 KB L2 cache by changing only `SET_BITS`.

| Port | Direction | Purpose |
| :--- | :---: | :--- |
| `Set` | in | Which set to read or write |
| `V0/V1`, `Tag0/Tag1`, `Data0/Data1`, `U` | out | Both ways of the selected set, read combinationally |
| `WE`, `Way`, `WTag`, `WData` | in | Write a tag and word into one way, and set its valid bit |
| `UWE`, `UNext` | in | Update the LRU bit of the selected set |

### 6.2 Design
I wrote the storage module for the 2-way set-associative cache.

- My first version used one packed entry per set, with the data, tag and valid bit in a single word. However, reading fields by bit range was confusing and led to lots of errors, so I replaced it with 7 separate arrays: valid, tag and data for each way, and one LRU bit per set. Each array is indexed by set, so `Tag0` is the same as `cTag0[Set]`. This made it easier to read and test.
- Reads are combinational and writes are clocked.
- Reset only clears the valid and LRU bits, because a line is never used unless its valid bit is set.

**Before** ([b62d01a](https://github.com/AlfredHong2006/Team10/commit/b62d01a)): one packed word per set, fields picked out by bit range.
```systemverilog
localparam SET_WIDTH = 2*DATA_WIDTH + 2*TAG_WIDTH + 3;
logic [SET_WIDTH-1:0] cache[0:2**SET_BITS-1];

V0    = cache[Set][SET_WIDTH-1];
Tag0  = cache[Set][SET_WIDTH-2:SET_WIDTH-2-TAG_WIDTH];
Data0 = cache[Set][SET_WIDTH-2-TAG_WIDTH:SET_WIDTH/2-1];
```

Here `SET_WIDTH-2:SET_WIDTH-2-TAG_WIDTH` is `TAG_WIDTH + 1` bits wide, one more than the tag, and the data range starts on the same bit the tag ends on. These off-by-one errors are easy to make and hard to see, which is why I changed the layout.

**After** ([e5a1345](https://github.com/AlfredHong2006/Team10/commit/e5a1345)): one array per field, indexed by set.
```systemverilog
logic [TAG_WIDTH-1:0]  cTag0[0:2**SET_BITS-1];
logic [TAG_WIDTH-1:0]  cTag1[0:2**SET_BITS-1];
logic [DATA_WIDTH-1:0] cData0[0:2**SET_BITS-1];
logic [DATA_WIDTH-1:0] cData1[0:2**SET_BITS-1];
...
always_comb begin
    V0 = cV0[Set];  Tag0 = cTag0[Set];  Data0 = cData0[Set];
    V1 = cV1[Set];  Tag1 = cTag1[Set];  Data1 = cData1[Set];
    U  = cU[Set];
end

always_ff @(posedge clk) begin
    ...
    if (WE) begin
        if (!Way) begin // writing to way 0
            cV0[Set]    <= '1;
            cTag0[Set]  <= WTag;
            cData0[Set] <= WData;
        end
        ...
    if (UWE) cU[Set] <= UNext;
```

### 6.3 Debugging
- **Missing outputs:** after splitting the arrays, my asynchronous read only assigned `V0`, `V1` and `U`, so the tags and data never reached the controller. I added the four missing assignments in [73de639](https://github.com/AlfredHong2006/Team10/commit/73de639).
- **Reset clearing too much:** my reset loop also cleared every tag and data word. This is unnecessary, since an entry with its valid bit at 0 is never used, so I removed it in the same commit.
- **Blocking assignments in reset:** my reset loop used `=` inside `always_ff`. Alfred changed it to `<=` ([3c956c9](https://github.com/AlfredHong2006/Team10/commit/3c956c9)), and then stored the valid and LRU bits as packed vectors so they can be cleared in one assignment without a loop ([9c202d5](https://github.com/AlfredHong2006/Team10/commit/9c202d5)).

### 6.4 Testing
`cache_storage_tb.cpp` drives the storage directly and checks its outputs, one scenario per test:

| Test | What it proves |
| :--- | :--- |
| `Way0` | A write to way 0 sets `V0` and stores the tag and data, without touching way 1 |
| `Way1` | The same for way 1 |
| `SetSelect` | Two sets keep separate contents |
| `UWE` | The LRU bit only changes when `UWE` is high |
| `Reset` | Reset clears the valid and LRU bits in every set |

All 5 tests pass.

<!-- TODO: screenshot of the cache_storage_tb pass output -->

---


## 7. Extension: Load and Store Instructions
### 7.0 Commits
Branch: `RV32I-Memory`

| Responsible for | Commits |
| :--- | :--- |
| Test programs for the new loads and stores, written before the implementation | [43798d8](https://github.com/AlfredHong2006/Team10/commit/43798d8) (branch `RV32I-Memory-Tests`, merged in [1a2f8f8](https://github.com/AlfredHong2006/Team10/commit/1a2f8f8)) |
| `Funct3` carried from Execute to Memory in `pipe_em` | [f9ed851](https://github.com/AlfredHong2006/Team10/commit/f9ed851) |
| Control unit accepts `lw` and `sw` | [4786789](https://github.com/AlfredHong2006/Team10/commit/4786789) |
| `lb`, `lw`, `lbu`, `sb`, `sw` in `memory.sv` | [6c5b126](https://github.com/AlfredHong2006/Team10/commit/6c5b126) |
| `lh`, `lhu`, `sh` in `memory.sv` | [d6ca3fd](https://github.com/AlfredHong2006/Team10/commit/d6ca3fd) |
| Control unit accepts every load and store, `Funct3M` wired in `top.sv` | [01fb18d](https://github.com/AlfredHong2006/Team10/commit/01fb18d) |

### 7.1 Overview
Our CPU could only load and store single bytes, with `lbu` and `sb`. I added the rest of the RV32I loads and stores:

| Instruction | funct3 | What it does |
| :--- | :---: | :--- |
| `lb` | `000` | Loads a byte and sign-extends it |
| `lh` | `001` | Loads a halfword (16 bits) and sign-extends it |
| `lw` | `010` | Loads a word (32 bits) |
| `lhu` | `101` | Loads a halfword and zero-extends it |
| `sh` | `001` | Stores the bottom 16 bits of `rs2` |
| `sw` | `010` | Stores all 32 bits of `rs2` |

All loads use opcode `0000011` and all stores use `0100011`, so the only thing that tells them apart is `funct3`.

### 7.2 Design
By this point the memory was behind the caches, and the caches only read and write whole 32-bit words. So I did the byte and halfword work in `memory.sv`, which gets the full word from the cache and also knows the address. This meant I didn't have to change the cache or `datamem` at all.

The Memory stage needs to know which load or store it is doing, but `funct3` was only available up to Execute. I added `Funct3` to `pipe_em` so it is carried into the Memory stage with the rest of the instruction.

**Loads.** The cache returns the whole word containing the address. The bottom two bits of the address say which part of the word to use:

| `ALUResultM[1:0]` | Byte | Halfword |
| :---: | :--- | :--- |
| `00` | `Word[7:0]` | `Word[15:0]` |
| `01` | `Word[15:8]` | not aligned |
| `10` | `Word[23:16]` | `Word[31:16]` |
| `11` | `Word[31:24]` | not aligned |

For `lb` and `lh`, I copy the top bit of the loaded value into all the upper bits, so a negative number stays negative. For `lbu` and `lhu`, the upper bits are filled with zeros.

```systemverilog
3'b001: //lh
    case (ALUResultM[1])
        1'b0: ReadDataM = {{16{Word[15]}}, Word[15:0]};
        1'b1: ReadDataM = {{16{Word[31]}}, Word[31:16]};
    endcase
3'b101: //lhu
    case (ALUResultM[1])
        1'b0: ReadDataM = {16'b0, Word[15:0]};
        1'b1: ReadDataM = {16'b0, Word[31:16]};
    endcase
```

**Stores.** Since the cache can only write a whole word, for `sb` and `sh` I take the old word, replace only the byte or halfword being stored, and write the whole word back. `sw` just writes `rs2`.

```systemverilog
2'b01: //sh
    case (ALUResultM[1])
        1'b0: StoredWord = {Word[31:16], WriteDataM[15:0]};
        1'b1: StoredWord = {WriteDataM[15:0], Word[15:0]};
    endcase
2'b10: //sw
    StoredWord = WriteDataM;
```

**Control unit.** I changed the load and store cases so they accept every `funct3` above. Every load still sets `ResultSrc = 01`, the same as `lbu`. The hazard unit uses `ResultSrc = 01` to spot a load and stall the next instruction if it needs the result, so keeping the same code meant the hazard unit didn't need any changes.

### 7.3 Design Decisions
- **Carrying `funct3` instead of adding new control signals.** I could have given each load its own `ResultSrc` code, but then the result mux and the hazard unit would both need changing. Carrying `funct3` only changed `pipe_em` and `memory.sv`.
- **Doing it in `memory.sv` instead of the cache.** The caches were written by other people and already tested, so I kept my changes outside them.
- **Aligned accesses only.** A halfword or word that is not aligned can be split across two words, which would need two cache accesses. The spec allows misaligned accesses to be unsupported, so I left them out.

### 7.4 Debugging
When I first added `sw` to the control unit, I wrote `funct3 == 100` instead of `funct3 == 3'b100`. Without the `3'b`, `100` is the decimal number one hundred, which a 3-bit `funct3` can never equal, and `sw` is actually `010` anyway. It compiled without any error, so stores just silently didn't work. I fixed it in [01fb18d](https://github.com/AlfredHong2006/Team10/commit/01fb18d) by listing every load and store `funct3` with `3'b` values.

### 7.5 Testing
I wrote the test programs first, on a separate branch (`RV32I-Memory-Tests`) made before I started the implementation. They failed on the old design, which showed they could catch a missing instruction. After I merged the branches they passed.

Each program sets `a0` to the check number before each check, so if a check fails the program stops with that number in `a0`. If everything passes, `a0` ends at 99.

| Program | What it checks |
| :--- | :--- |
| `11_load.s` | Stores known bytes with `sb`, then checks `lh` and `lb` on a negative value, `lhu`, `lw` (byte order), and `lh` and `lb` on a positive value |
| `12_sw_sh.s` | `sw` of a whole word, and `sh` to both halves of the next word, read back with `lw` |

All 14 CPU tests pass on `RV32I-Memory`, including PDF and F1, and both programs also pass on the final `main`.

<!-- TODO: screenshot of ./doit.sh -->

### 7.6 Limitations
Misaligned halfword and word accesses are not supported.

---

## 8. Extension: Extra ALU Instructions
### 8.0 Commits
Branch: `RV32I-ALU-Extension` (the logic and set-less-than work started on `RV32I-Shift-Extension`, and `auipc` on `RV32I-auipc-Extension`)

| Responsible for | Commits |
| :--- | :--- |
| `and`, `or`, `xor`, `slt`, `sltu` operations in the ALU | [7a64676](https://github.com/AlfredHong2006/Team10/commit/7a64676) |
| Control for `and`, `or`, `xor`, `slt`, `sltu` and their immediate forms | [dfa1ab2](https://github.com/AlfredHong2006/Team10/commit/dfa1ab2) |
| Control for `sub` | [d8795c5](https://github.com/AlfredHong2006/Team10/commit/d8795c5) |
| Fixed the duplicated I-type case in control | [716d906](https://github.com/AlfredHong2006/Team10/commit/716d906) |
| Shift operations in the ALU, control for the shifts | [4453e3b](https://github.com/AlfredHong2006/Team10/commit/4453e3b), [7f0b25f](https://github.com/AlfredHong2006/Team10/commit/7f0b25f) |
| `ALUControl` widened to 4 bits in the ALU, then in every module it passes through | [4453e3b](https://github.com/AlfredHong2006/Team10/commit/4453e3b), [6d861a4](https://github.com/AlfredHong2006/Team10/commit/6d861a4) |
| `auipc`: PC as the first ALU input, `ALUSrcPC` signal through the pipeline | [1acf23f](https://github.com/AlfredHong2006/Team10/commit/1acf23f), [f7fdbe9](https://github.com/AlfredHong2006/Team10/commit/f7fdbe9), [187bb08](https://github.com/AlfredHong2006/Team10/commit/187bb08), [a12dd9b](https://github.com/AlfredHong2006/Team10/commit/a12dd9b) |
| Test programs: set-less-than, logic and `sub`, shifts, `auipc` | [65b64fe](https://github.com/AlfredHong2006/Team10/commit/65b64fe), [d20b7a9](https://github.com/AlfredHong2006/Team10/commit/d20b7a9), [90b7f08](https://github.com/AlfredHong2006/Team10/commit/90b7f08), [7bc90ea](https://github.com/AlfredHong2006/Team10/commit/7bc90ea), [b9a465a](https://github.com/AlfredHong2006/Team10/commit/b9a465a) |

### 8.1 Overview
After the load and store extension, our CPU was still missing most of the RV32I arithmetic and logic instructions. Ojas was doing the branch instructions, so I did the rest:

| Instructions | What they do |
| :--- | :--- |
| `sub` | Subtract |
| `and`, `or`, `xor` (and `andi`, `ori`, `xori`) | Bitwise logic |
| `slt`, `sltu` (and `slti`, `sltiu`) | Set `rd` to 1 if `rs1` is less than the second value, otherwise 0 |
| `sll`, `srl`, `sra` (and `slli`, `srli`, `srai`) | Shift left, shift right, shift right keeping the sign |
| `auipc` | Add an upper immediate to the PC |

The opcodes and `funct3`/`funct7` values come from the RV32I table in the spec. The `ALUControl` codes are our own, so I picked codes that weren't already used:

| `ALUControl` | Operation | Instructions |
| :---: | :--- | :--- |
| `0000` | add | `add`, `addi`, `auipc` (already existed) |
| `0001` | subtract | `sub` (already existed for `bne`) |
| `0010` | and | `and`, `andi` |
| `0011` | or | `or`, `ori` |
| `0100` | xor | `xor`, `xori` |
| `0101` | set less than (signed) | `slt`, `slti` |
| `0110` | set less than (unsigned) | `sltu`, `sltiu` |
| `0111` | pass `SrcB` | `lui` (already existed) |
| `1000` | shift left | `sll`, `slli` |
| `1001` | shift right logical | `srl`, `srli` |
| `1010` | shift right arithmetic | `sra`, `srai` |

### 8.2 Logic and Set-Less-Than
I started with the instructions that only needed new ALU operations and new cases in the control unit, since they work just like `add` and `addi` everywhere else in the pipeline.

```systemverilog
4'b0010: ALUResult = SrcA & SrcB;                              // and, andi
4'b0011: ALUResult = SrcA | SrcB;                              // or, ori
4'b0100: ALUResult = SrcA ^ SrcB;                              // xor, xori
4'b0101: ALUResult = {31'b0, $signed(SrcA) < $signed(SrcB)};   // slt, slti
4'b0110: ALUResult = {31'b0, SrcA < SrcB};                     // sltu, sltiu
```

`slt` and `sltu` only differ in how they read the numbers. `0xFFFFFFFF` is -1 when read as signed, but the largest possible number when read as unsigned. So comparing it with 1 gives `slt` = 1 but `sltu` = 0. SystemVerilog compares as unsigned by default, so for `slt` I put `$signed` on both inputs. The result is a 1 or 0, so I pad it with 31 zeros to make it 32 bits.

For `sltiu`, the immediate is sign-extended first and then compared as unsigned. This means `sltiu rd, rs1, -1` compares with `0xFFFFFFFF`, and I tested this case.

### 8.3 Shifts
The 3-bit `ALUControl` was full after the logic and set-less-than operations, and the shifts needed three more. So I widened `ALUControl` to 4 bits, first in `alu.sv` ([4453e3b](https://github.com/AlfredHong2006/Team10/commit/4453e3b)) and then in every module it passes through: `control.sv`, `decode_stage.sv`, `pipe_de.sv`, `execute.sv` and `top.sv` ([6d861a4](https://github.com/AlfredHong2006/Team10/commit/6d861a4)). I kept every existing code the same (just with a 0 in front), so nothing that already used them had to change.

```systemverilog
4'b1000: ALUResult = SrcA << SrcB[4:0];                        // sll, slli
4'b1001: ALUResult = SrcA >> SrcB[4:0];                        // srl, srli
4'b1010: ALUResult = $signed(SrcA) >>> SrcB[4:0];              // sra, srai
```

- **Only the bottom 5 bits of the shift amount are used.** A register has 32 bits, so shifting by 0 to 31 is all that makes sense, and that fits in 5 bits. For the immediate forms this also matters because `srai` stores `0100000` in the top bits of the immediate, and that would otherwise become part of the shift amount.
- **`sra` keeps the sign.** `srl` fills the top with zeros, while `sra` fills it with copies of the sign bit, so a negative number stays negative. `>>>` only does this when its input is signed, so I used `$signed`.
- **The control unit uses `instr[30]`** to tell `srl` from `sra` (and `srli` from `srai`), since that is the bit of `funct7` that is different.

### 8.4 auipc
`auipc rd, imm` puts the PC of the `auipc` instruction plus the immediate shifted left by 12 into `rd`. It uses the same immediate as `lui`; the difference is that it adds the PC.

The ALU's first input normally comes from `rs1` (or a forwarded value), so I needed a way to put the PC there instead. I added a new control signal, `ALUSrcPC`, which is 1 only for `auipc`. It goes through `pipe_de` to Execute, where it chooses `PCE` as the first ALU input:

```systemverilog
// control.sv
7'b0010111: begin //U-type: auipc
    RegWrite = 1;
    ALUSrc = 1;
    ImmSrc = 4;     // U-type
    ALUControl = 0; // ADD operation
    ALUSrcPC = 1;   // Use PC as SrcA
end

// execute.sv
if (ALUSrcPCE) begin
    SrcAE = PCE;
end else begin
    case (ForwardAE)
    ...
```

`PCE` is the PC that came down the pipeline with the instruction, so the result uses the `auipc` instruction's own address and not whatever is being fetched at the time. I checked the PC before the forwarding, so a forwarded value can never replace the PC.

### 8.5 Design Decisions
- **Widening `ALUControl` instead of reusing codes.** Changing existing codes would have broken other people's work, so I made it wider and kept the old codes.
- **Not touching the branch logic.** The ALU's `Funct3` case that decides if a branch is taken was Ojas's area, so I only changed the `ALUControl` case. This meant our changes to the same file didn't clash.
- **Doing the simplest instructions first.** Logic and set-less-than needed no new hardware, so I finished and tested those before starting the shifts (which needed the wider `ALUControl`) and `auipc` (which needed a new signal through the pipeline).

### 8.6 Debugging
When I added the new I-type instructions, I wrote them in a new `7'b0010011` block in `control.sv`, but the old `addi` block for the same opcode was still above it. In a `case`, only the first matching branch runs, so the old block was always chosen and `andi`, `ori` and the rest were never decoded. I moved `addi` into the new block and deleted the old one in [716d906](https://github.com/AlfredHong2006/Team10/commit/716d906).

### 8.7 Testing
I wrote a test program for each group of instructions. As with my other tests, `a0` holds the number of the check being run, so a failure stops with that number in `a0`.

| Program | What it checks | Pass value |
| :--- | :--- | :---: |
| `11_slt.s` | `slt` and `sltu` on -1 and 1 (where signed and unsigned give different answers), `slti`, and `sltiu` with a negative immediate | 3 |
| `12_extra_alu.s` | `sub`, and `and`, `or`, `xor` in both register and immediate forms | 8 |
| `13_shifts.s` | Left shift; `srli` and `srai` on `0x80000000` (zero fill against sign fill); shifting by 33, which should act like shifting by 1; shifting by 0 | 8 |
| `14_auipc.s` | `auipc` as the very first instruction, and again two instructions later, to check it uses its own PC | 8 |

I picked values where a wrong design would give a different answer, for example -1 against 1 for signed and unsigned, and `0x80000000` for the two right shifts.

All 16 CPU tests pass on `RV32I-ALU-Extension`, including PDF and F1, and all four programs also pass on the final `main`.

<!-- TODO: screenshot of ./doit.sh -->

---

## 9. Final Integration and Documentation
### 9.0 Commits
| Responsible for | Commits |
| :--- | :--- |
| My ALU, shift and `auipc` work combined on one branch before the final merge | `RV32I-ALU-Extension` (ends at [b9a465a](https://github.com/AlfredHong2006/Team10/commit/b9a465a)) |
| Pull requests I merged | [5e46251](https://github.com/AlfredHong2006/Team10/commit/5e46251) (#17, datamem), [26287b0](https://github.com/AlfredHong2006/Team10/commit/26287b0) (#50, EX/MEM and MEM/WB registers), [77b3a1f](https://github.com/AlfredHong2006/Team10/commit/77b3a1f) (#78, F1 on Vbuddy) |
| Project README and contribution tables | <!-- TODO: add once committed --> |

### 9.1 Integration
Ojas did the final integration. He merged the RV32I extensions and the AMAT experiment into an `RV32I` branch, fixed the `top.sv` port list, and merged it into `main`.

My part was smaller. I discussed and decided with the team which branches should be merged. Before the final merge, I merged my own ALU, shift and `auipc` branches together into `RV32I-ALU-Extension`, so Ojas only had one branch of mine for the ALU work instead of three.

All 19 CPU tests pass on the final `main`, including my six programs, so both of my extensions are part of the final design.

### 9.2 Documentation
I wrote most of the final documentation: the project README (what we built, where each branch is, how to run the tests) and the contribution tables. Everyone wrote their own personal statement.

---

## 10. Lessons Learned & Future Work

### What Went Wrong
- **Cache storage layout.** My first version packed everything into one structure and I lost time reading fields by bit range. Separate arrays made the module simpler to read and test.
- **Byte logic in the wrong place.** I built byte and word support into `datamem` before the cache design was settled. It ended up unused, and the real work happened one level up in `memory.sv`. Agreeing interfaces with the cache owners first would have saved time.
- **Committing to the wrong branch.** My falling-edge register file change went to `main` instead of `Pipeline`, so the pipelined CPU ran without it until Alfred cherry-picked it across.
- **A test that could hide a bug.** My set-less-than test adds the four results into one value, so if `slt` and `sltu` were swapped the total would still be the same. Checking each result on its own would catch this.

### What I Learnt
- **SystemVerilog**: I've become comfortable writing code in SystemVerilog and debugging designs.
- **GitHub**: I've learnt how to use GitHub to collaborate with others, for example, working on separate branches and merging into your local branch often helps prevent conflicts.
<!-- Ideas to choose from: keep only the ones that are true for you, in your own words -->
- **Writing tests first**: for the load and store extension, my tests failed before the implementation and passed after, which showed that they could actually catch a missing instruction.
- **Choosing test values**: a test is only useful if a wrong design would give a different answer, which is why I used -1 and 1, and `0x80000000`, in my tests.
- **Readable code is easier to get right**: rewriting the cache storage as separate arrays made it easier to read, and it also got rid of the bit-range mistakes.
- **Working on shared files**: `control.sv`, `alu.sv` and `top.sv` were edited by several people, so keeping existing codes and signals the same and only adding new ones made merging much easier.

### If I Had More Time
<!-- Ideas to choose from: pick two or three -->
- **Misaligned accesses:** raise an exception for a misaligned `lh` or `lw`, or split it into two cache accesses. I would start with the exception, since splitting needs the Memory stage to stall for a second access.
- **One place for byte handling:** remove the unused byte mode in `datamem`, so `memory.sv` is the only module that deals with access sizes.
- **A simpler store merge:** my store logic has a separate case for every size and position. One shifted mask could do the same job in one line.
- **Stricter decoding:** the control unit only checks bit 30 to tell `add` from `sub` and `srl` from `sra`, so an invalid instruction can be decoded as a valid one. Checking the whole `funct7` field would stop this.
- **Plotting PDF automatically on Vbuddy:** my PDF testbench waits a fixed number of cycles before plotting. Detecting when the build phase ends, for example by watching `a0` change, would make it work for any data file.

---

## 11. Reflection
<!-- DRAFT: rewrite in your own words and keep only what is true for you -->

Before this project I had only written small modules on their own. Working on the memory side of the CPU showed me how much each part depends on the others: my data memory ended up inside a cache hierarchy, my ALU had to change for the pipeline, and my extensions had to fit around changes other people were making to the same files.

The extensions were the part I did most independently. I planned them, wrote the tests first and took them from the spec table to passing tests on the full CPU. Together with Ojas's branch instructions, they gave our processor the full RV32I instruction set.

Working in a team of four taught me as much as the hardware did. Agreeing on names and interfaces early, merging often and testing before pushing would all have saved time, both for me and for the people who had to fix my mistakes.
