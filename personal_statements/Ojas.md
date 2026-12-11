# Ojas – RISC-V Project Contribution Report

## Table of Contents
1. [Introduction](#1-introduction)
2. [Project Setup and Single-Cycle Testing](#2-project-setup-and-single-cycle-testing)
3. [F1 Starting Lights Program](#3-f1-starting-lights-program)
4. [Hazard Unit](#4-hazard-unit)
5. [L1 Data Cache Controller](#5-l1-data-cache-controller)
6. [Extension Planning and Workflow](#6-extension-planning-and-workflow)
7. [Pipelined CPU Verification and Build Tooling](#7-pipelined-cpu-verification-and-build-tooling)
8. [Extension: Performance Counters](#8-extension-performance-counters)
9. [Extension: Branch Predictor](#9-extension-branch-predictor)
10. [Full RV32I: Branch Instructions](#10-full-rv32i-branch-instructions)
11. [Lessons Learned & Future Work](#11-lessons-learned--future-work)
12. [Reflection](#12-reflection)

---

## 1. Introduction

My work on Team10 combined verification and testing with applying my understanding of this module and delving deeper conceptually into the CPU to build bridging modules such as `hazard.sv` and the branch-predictor extension modules; this deeper understanding pushed me to be able to go beyond what we have learnt and build the return-address-stack module. 

**In summary, my contribution was that I:**

- **Set up testing for the whole project**, importing the reference testbench and bringing the single-cycle CPU to a state where all five reference programs passed;
- **Wrote the F1 starting lights program**, using a JAL subroutine and a software LFSR for the random delay;
- **Designed the hazard unit** (forwarding, load-use stalls, flushes) and the **L1 data cache controller** (2-way set-associative, write-through, LRU, `MemStall`), each with its own unit testbench;
- **Planned the extensions phase** and the branch workflow the team followed;
- **Designed two extensions end to end**: performance counters to measure where cycles are lost, and a **Branch predictor** (branch target buffer with 2-bit counters and a return address stack), which cut PDF from **203,160 to 171,430 cycles** and its flushes from **15,879 to 14**, a reduction of 99.9%!;
- **Added the remaining RV32I branch instructions** and built the **Makefile** that runs every test.

In total I wrote 5 unit testbenches (52 tests) and 7 assembly test programs.

---

## 2. Project Setup and Single-Cycle Testing
### 2.0 Outlining commits

| Responsible for | Commits |
| :--- | :--- |
| Division of work for Lab 4 | [eb51e54](https://github.com/AlfredHong2006/Team10/commit/eb51e54), [b3330cc](https://github.com/AlfredHong2006/Team10/commit/b3330cc), [842d0c9](https://github.com/AlfredHong2006/Team10/commit/842d0c9) |
| Shared port names for the control unit | [2f40aff](https://github.com/AlfredHong2006/Team10/commit/2f40aff), [a0286c6](https://github.com/AlfredHong2006/Team10/commit/a0286c6) |
| Import of the brief's testbench framework and test programs | [26cbeba](https://github.com/AlfredHong2006/Team10/commit/26cbeba) |
| Bringing the single-cycle CPU up on my test branch: ROM loading, top-level wiring, control decoding, 4-way result select | [24ed93f](https://github.com/AlfredHong2006/Team10/commit/24ed93f), [e4f2954](https://github.com/AlfredHong2006/Team10/commit/e4f2954), [135ff83](https://github.com/AlfredHong2006/Team10/commit/135ff83), [625d42e](https://github.com/AlfredHong2006/Team10/commit/625d42e) |
| Merging the team's single-cycle integration into my test branch | [f40374e](https://github.com/AlfredHong2006/Team10/commit/f40374e) |
| Making the merged CPU lint-clean under `-Wall` | [7224d44](https://github.com/AlfredHong2006/Team10/commit/7224d44) |
| All five reference programs passing, results saved as evidence | [b0d9911](https://github.com/AlfredHong2006/Team10/commit/b0d9911) |

### 2.1 Division of Work and Interfaces

**Splitting workload:**
I split Lab 4 into the four roles from the lab sheet:

| Role | Owner | Modules |
| :--- | :--- | :--- |
| Role 1 | Alfred | Program counter and adders |
| Role 2 | Pravallika | Register file, ALU and its multiplexer |
| Role 3 | Ojas | Control unit, sign extension and instruction memory |
| Role 4 | Riddhima | Testbench and verification with GTKWave and Vbuddy |

**Issues which lead to changes in roles:**
- I was unwell for the week in which this section went ahead, and my part was blocking the next stage, so Alfred finished it in my absence.
- Riddhima, due to issues with her Mac software, and I swapped parts for the next stage, so I took the role of testing the CPU on the reference programs, the F1 program and the PDF Vbuddy task.

**Port management:**
Before anyone wrote RTL, I listed the control unit's signal names and widths (`RegWrite`, `ALUControl[2:0]`, `ALUSrc`, `ImmSrc[1:0]`, `PCSrc`, `ResultSrc`, `MemWrite`) in `docs/port-names.md`, following the Harris & Harris single-cycle datapath, so modules written separately could be connected in `top.sv` without renaming.

This helped define the style across the rest of the module.

### 2.2 Reference Testbench

I brought in the brief's verification framework, which replaced the Lab 4 single-test `verify.cpp` with one `TEST_F` per program that checks `a0` after a fixed number of cycles.

| File | Purpose |
| :--- | :--- |
| `doit.sh` | Runs Verilator on `top.sv` with a chosen `*_tb.cpp`; `-Wall` means any warning stops the build |
| `assemble.sh` | Assembles a program with the RISC-V GNU toolchain into `program.hex` |
| `cpu_testbench.h` | GoogleTest fixture that resets the CPU, loads a program with `setupTest()` and clocks it with `runSimulation()` |
| `verify.cpp` | One test per program, each checking the final value of `a0` |
| `reference/` | PDF reference program and its data files (Gaussian etc) |

| Test program | Expected `a0` | What it checks |
| :--- | :---: | :--- |
| `1_addi_bne` | 254 | `addi` and a `bne` loop |
| `2_li_add` | 1000 | `li` (`lui` + `addi`) and `add` |
| `3_lbu_sb` | 300 | Byte store and load |
| `4_jal_ret` | 53 | Subroutine call and return (`jal` / `jalr`) |
| `5_pdf` | 15363 | Full PDF program on the Gaussian data |

### 2.3 Bringing up the Single-Cycle CPU

When I started testing, the CPU on our branch did not compile. I worked through it until the reference programs could run:

- **Control decoding:** Added `MemWrite` and decoder cases for the instructions the reference programs use but were missing: R-type `add`, `lui`, `lbu` and `sb`.
- **Four write-back sources:** `jal`/`jalr` write PC+4, loads write memory data and `lui` writes the immediate, on top of ALU results, so `ResultSrc` became 2 bits (00 ALU, 01 memory, 10 PC+4, 11 immediate) driving a 4-input multiplexer.
- **Top level:** Replaced placeholder `assign`s that tied `RD1`, `RD2`, `ALUResult` and `a0` to zero with real instances of the register file, ALU and data memory, and added the `trigger` input the testbench drives.

When Alfred's `Single-cycle` branch had the full datapath integration, I merged it into my test branch and resolved the conflicts in favour of his integrated RTL, so testing ran on the version the team would build on. This meant that my earlier RTL fixes were superseded by that version; their value was getting the tests running early and showing which parts were missing (however, this meant that my debugging and fixes were lost).

This had value to me though, because debugging gave me an end-to-end understanding of the base CPU.

### 2.4 Debugging

Fixed the ROM loading nothing ($readmemh path is relative to tb/, not rtl/) and the ALU's B input being wired to RD2 instead of SrcB, which broke every immediate instruction.

### 2.5 Results

All five reference programs passed on the single-cycle CPU, including PDF, with the output saved in `tb/test_results.txt`.

---

## 3. F1 Starting Lights Program
### 3.0 Commits
| Responsible for | Commits |
| :--- | :--- |
| First F1 program | [625d42e](https://github.com/AlfredHong2006/Team10/commit/625d42e) |
| F1 rebuilt to the specification: JAL subroutines, software LFSR random delay, visible hold time | [ceadc4a](https://github.com/AlfredHong2006/Team10/commit/ceadc4a), [731cfc4](https://github.com/AlfredHong2006/Team10/commit/731cfc4), [817d513](https://github.com/AlfredHong2006/Team10/commit/817d513) |
| F1 test on the single-cycle CPU | [fe8c82a](https://github.com/AlfredHong2006/Team10/commit/fe8c82a), [b0d9911](https://github.com/AlfredHong2006/Team10/commit/b0d9911) |
| F1 program and test on the pipelined CPU | [bc2eb53](https://github.com/AlfredHong2006/Team10/commit/bc2eb53) |

### 3.1 Program Structure
**Requirements:**
1. Implement the F1 starting light algorithm from Lab 3 in RV32I assembly.
2. Turn the lights on one at a time, then turn them all off together after a random delay.
3. Use at least one subroutine, so the program must include `JAL`.
4. Start the sequence with a trigger (how it is implemented is left to the team; automatic is allowed).
5. Follow the brief's memory map.
6. Every CPU variant must pass the team's F1 program.
7. Provide evidence of F1 running in `tb/` (for example a video).
8. Provide an option in the build script to run F1.

> **Diagram to add (program flowchart):** main flow down the middle, subroutines as separate boxes on the right joined by `jal` (call) and `jalr` (return) arrows.
>
> Main flow: "main: s1 = 1 (LFSR seed), t1 = 255" → "restart: a0 = 0 (all off)" → "lights: a2 = STEP_DELAY" → call **delay** → "a0 = 2·a0 + 1 (next light on)" → diamond "a0 = 255?" (no → back to "lights"; yes ↓) → call **random** → "a2 = 4·s1 + STEP_DELAY (random hold)" → call **delay** → "a0 = 0 (all lights out)" → "a2 = OFF_DELAY" → call **delay** → back to "restart".
>
> Subroutine boxes: **delay** = "a2 = a2 − 1" with a loop arrow "until a2 = 0", then return. **random** = the 6 LFSR steps from 3.4 (read Q7, read Q3, XOR, shift, truncate, feed back), then return.
>
> Label each block with the subsection that explains it (3.2 to 3.5).

### 3.2 Start and Trigger
*Requirements 4 & 5:*

`main` sets up two fixed registers; the LFSR seed `s1 = 1` (explained in the LFSR section) and `t1 = 255`, the pattern with all 8 lights on that we can check against. The `restart` subroutine sets a0 = 0, turning every light off.

- *Req 4:* There is no separate trigger input: the input starts as soon as the processor comes out of reset, which is considered an automatic trigger.
- *Req 5:* The code sits in instruction memory from 0xBFC00000, where the PC starts after reset (automatic trigger) and the only data memory it touches is one scratch byte at 0x0 inside the data region, far from the areas the PDF program uses.

### 3.3 Light Sequence
*Requirements 1, 2 & 3:*
```asm
lights:
    addi    a2, zero, STEP_DELAY    # wait between lights
    jal     ra, delay
    add     t2, a0, a0
    addi    a0, t2, 1               # next light on
    bne     a0, t1, lights          # until all 8 are on
```
- *Req 1 & 2:* The denary sequence for the next light to turn on each fixed interval is `a0` = `1, 3, 7, 15, 31, 63, 127, 255`; this is just 2(`a0`) + 1, done in the code above by adding `a0` to itself
- *Req 3:* I fulfilled this requirement by calling the delay subroutine every time the next light moved to turn on in the F1 sequence; this subroutine just subtracts 1 from `a2`, which holds the fixed counter duration STEP_DELAY, until `a2` reaches zero.

```asm
delay:
    addi    a2, a2, -1
    bne     a2, zero, delay
    jalr    zero, ra, 0
```
- Passing the length in `a2` means the same subroutine is reused for every wait in the program

### 3.4 Random Delay: the LFSR Subroutine
*Requirements 1, 2, 3 & 5:*
In Lab3, the random delay came from a hardware LFSR (Linear Feedback Shift Register); I wanted to see if I could implement this hardware LFSR in our CPU using the basic instruction set in the `random` subroutine. I use the same 7-bit LFSR (x^7 + x^3 + 1). It has been designed such that each call moves `s1` one step through the fixed sequence of 127 non-zero 7-bit values (because having a zero input makes a LFSR get stuck), so the delay changes every run without repeating until all 127 have been used. 

At this stage our CPU had no `xor` or shift instructions, only `add`, `addi`, `bne`, `jal`, `jalr`,`lui`, `lbu`, and `sb`. So I build each LFSR operation from those.

**Implementation in assembly:**
| Step | Hardware part (Lab 3) | What it does |
| :--- | :--- | :--- |
| 1. Read tap Q7 | Wire from the Q7 flip-flop | Gives the value of bit 6 |
| 2. Read tap Q3 | Wire from the Q3 flip-flop | Gives the value of bit 2 |
| 3. XOR | XOR gate | Combines the two taps into the new bit |
| 4. Shift | Clock edge on the shift register | Moves every bit up one place |
| 5. Truncate | Register only has 7 flip-flops | The bit shifted out of Q7 is lost |
| 6. Feed back | XOR output wired to Q1's D input | The new bit enters at the bottom |

The taps at bits Q7 and Q3 come from the polynomial x^7 + x^3 + 1 (bits counted from 0); I implemented each step in software modularly.

![7-bit LFSR, x^7 + x^3 + 1](images/lfsr_7bit.png)

**The one trick I used throughout:** sb + lbu keeps only the bottom 8 bits. sb (store byte) writes only bits 7–0 of a register to memory; lbu (load byte unsigned) reads that byte back with zeros above it. Storing a value and loading it back therefore gets rid of everything from bit 8 up; if the value changed, bit 8 must have been 1. That enabled me to be able to ask the question "is bit high?" using bne. This trick built the implementation of the XOR in software.

- *Step 1:* The trick above can only test bit 8, so I shifted bit 6 there using two `add` to self instructions (this gives x4, so a shift by 2). The above trick was then applied - store and reload; if the value changed then bit 6 was 1, the output of this went into `t3`.
- *Step 2:* Same method as step 1, but bit 2 had to be shifted 6 places to get into the bit 8 position. However, when shifting, bits 3-6 also passed bit 8 and messed up the test, so I doubled 5 times (bit 2 goes to 7), did a store and reload to throw away everything above bit 7, then doubled once more so only bit 2 was at bit 8. Then we used the trick like step 1; the output of this passed into `t4`.
- *Step 3 (XOR):* XOR of two bits is 1 when they are different and 0 when they are the same, and "are they different?" is exactly what bne checks. So I set `t5 = 1` and applied a simple bne; branch past the next line if `t3 != t4` - next line set `t5 = 0` - so the output was 1 if different, and 0 if the same, exactly what we wanted.

| `t3` (bit 6) | `t4` (bit 2) | `bne` jumps? | `t5` = XOR |
| :---: | :---: | :---: | :---: |
| 0 | 0 | no | 0 |
| 0 | 1 | yes | 1 |
| 1 | 0 | yes | 1 |
| 1 | 1 | no | 0 |

- *Step 4 (Shift):* add s1, s1, s1 doubles s1, which moves every bit up one place, the same as one clock edge of the shift register.
- *Step 5 (Truncate):* After the shift the old bit 6 sits at bit 7, outside the 7-bit register. Step 1 already proved whether it was 1 (t3), so if it was, 128 is subtracted (the value of bit 7) to remove it.
- *Step 6 (Feed back)*: After the shift bit 0 is always 0, so adding t5 (0 or 1) places the new bit there without affecting anything else.

```asm
got_bit2:
    # new bit = bit 6 XOR bit 2 (1 if they are different)
    addi    t5, zero, 1
    bne     t3, t4, got_xor
    addi    t5, zero, 0
got_xor:
    add     s1, s1, s1          # shift left by 1
    bne     t3, zero, drop_bit7 # old bit 6 is now bit 7, remove it if set
    jal     zero, add_new_bit
drop_bit7:
    addi    s1, s1, -128
add_new_bit:
    add     s1, s1, t5          # put the new bit into bit 0
    jalr    zero, ra, 0         # return
```

The `sb/lbu` trick uses one byte at data address 0x0 which was unavoidable.

### 3.5 Random Hold, Lights Out and Restart
*Requirement 2:*
Once all 8 lights are on, the program calls the `random` subroutine, turns its output into a hold time, fulfilling *req 2*.

```asm
jal     ra, random
add     a2, s1, s1
add     a2, a2, a2              # 4·s1
addi    a2, a2, STEP_DELAY      # minimum hold time
jal     ra, delay
addi    a0, zero, 0             # all lights out together
addi    a2, zero, OFF_DELAY
jal     ra, delay
jal     zero, restart
```

The hold time, as seen from the code above, is (4 x the random hold time) + `STEP_DELAY`. `STEP_DELAY` provides the minimum hold time, as the random hold time could be too small. All 8 lights then go out together in 1 instruction giving (`a0 = 0`), after a fixed pause (`OFF_DELAY`) the program jumps back to `restart` for the next sequence.

### 3.6 Debugging
- Random delays were mostly not noticeable. With the raw LFSR value as the delay, the difference between runs was too small to see, so the hold time became `(4 x s1) + STEP_DELAY` from `2 x s1 + STEP_DELAY`.
- An immediate was out of range; a constant was too large for a 12-bit addi immediate.

---

## 4. Hazard Unit
### 4.0 Commits
| Responsible for | Commits |
| :--- | :--- |
| Hazard unit: forwarding, load-use stall and flush logic | [b56f0bc](https://github.com/AlfredHong2006/Team10/commit/b56f0bc) |
| Unit testbench (12 tests) and results | [db978ca](https://github.com/AlfredHong2006/Team10/commit/db978ca), [2b0fd43](https://github.com/AlfredHong2006/Team10/commit/2b0fd43), [351ce86](https://github.com/AlfredHong2006/Team10/commit/351ce86) |
| Redirect input documented for the branch predictor (fed by `MispredictE`) | [6b7cd29](https://github.com/AlfredHong2006/Team10/commit/6b7cd29) |

### 4.1 Overview
Pipelining splits each instruction into five stages (Fetch, Decode, Execute, Memory, Writeback) so that up to five instructions are in progress at once. This leaves room for error; the pipelined CPU breaks if each instruction has not completely finished before the next one starts. 

*There are four ways this can go wrong:*
- **Reading a value too early:** An instruction can reach execute and read a register that an older instruction, still in memory or writeback, has already computed but not yet written back to the register file - so it reads an old value.
- **Using a load too early:** An ALU result is ready at the end of execute, so it can be forwarded straight into the next instruction. A load is different, because its value is only read out of data memory during the memory stage. In that same cycle the very next instruction is already in execute and needs the value at the start of the cycle, before memory has returned it. No forwarding can fix this due to the data not existing, so the next instruction has to wait one cycle.
- **Fetching from the wrong path:** A taken branch or jump is only resolved in execute, by which point the next two instructions have already been fetched from the wrong place.
- **Waiting on memory:** When a load or store misses in the L1 data cache, it has to wait several cycles for L2, and the instruction in memory cannot finish whilst the instructions after it would carry on.

Without anything to handle these cases the pipelined CPU could compute wrong answers - the hazard unit exists to prevent that; every cycle it compares the source and destination registers and the control signals of the instructions in each stage, detects these situations, and resolves them.

| Hazard | What causes it | Example |
| :--- | :--- | :--- |
| Data hazard (read after write) | **Reading a value too early** | `add t0, t1, t2` then `sub t3, t0, t4` |
| Load-use hazard | **Using a load too early** | `lbu t0, 0(a1)` then `add t2, t0, t1` |
| Control hazard | **Fetching from the wrong path** | a taken `bne t0, t1, loop` |
| Memory stall | **Waiting on memory** | `lbu` from an address not yet in the cache |

> **Diagram to add:** the 5-stage pipeline with the hazard unit underneath: `ForwardAE/BE` into Execute, `Stall` into PC and FD, `Flush` into FD and DE, `Freeze` into every pipeline register.

### 4.2 Forwarding
If the instruction in execute reads a register that the instruction in memory or writeback is about to write, the newer value goes straight to the ALU input instead of the old value from the register file:

```systemverilog
if ((Rs1E == RdM) && RegWriteM && (Rs1E != 0))      ForwardAE = 2'b10; // from Memory
else if ((Rs1E == RdW) && RegWriteW && (Rs1E != 0)) ForwardAE = 2'b01; // from Writeback
```

**Key design points:**
- **Memory beats Writeback.** If both stages write the same register, the instruction in Memory is more recent, so it is checked first.
- **Never forward `x0`.** `x0` is always zero, so an instruction "writing" `x0` must never override a read of it.
- **Only forward real writes.** Stores and branches have an `rd` field but don't write a register, so `RegWriteM` / `RegWriteW` must be set.

### 4.3 Load-Use Stall
If the instruction in execute is a load (`ResultSrcE == 01`) and the instruction in decode reads its destination, the PC and FD register hold for one cycle and an empty instruction goes into execute (see 4.1 for why forwarding can't help):

```systemverilog
assign LoadE = (ResultSrcE == 2'b01);
assign Stall = LoadE && (RdE != 0) && ((Rs1D == RdE) || (Rs2D == RdE));
```

### 4.4 Control Hazards and Freeze
A taken branch or jump is resolved in execute, so `Flush` clears the two instructions in fetch and decode. Each taken branch costs 2 cycles, which the branch predictor (Section 9) later removes. My cache controller produces `MemStall`; when Alfred integrated the cache he added `Freeze = MemStall` to the hazard unit, which holds the whole pipeline during a miss.

```systemverilog
assign Flush  = PCSrcE;    // later fed MispredictE by the branch predictor (section 9)
assign Freeze = MemStall;  // added by Alfred when the cache was integrated
```

### 4.5 Testing
`hazard_tb.cpp` drives the hazard unit's inputs directly and checks its outputs, one scenario per test:

| Test | What it proves |
| :--- | :--- |
| `NoHazard` | No forwarding, stall or flush when registers don't overlap |
| `ForwardAFromMemory`, `ForwardAFromWriteback` | Both forward paths for operand A |
| `MemoryBeatsWriteback` | Priority when both stages match |
| `ForwardBFromMemoryAndWriteback` | Both forward paths for operand B |
| `NeverForwardX0` | `x0` is never forwarded |
| `NoForwardWithoutRegWrite` | Stores and branches don't trigger forwarding |
| `LoadUseStalls` | A load followed by a dependent instruction stalls |
| `NoStallIfNotLoad` | ALU results forward instead of stalling |
| `NoStallForLoadIntoX0` | A load into `x0` causes no stall |
| `BranchTakenFlushes` | A taken branch flushes |
| `MemStallFreezes` | `MemStall` sets `Freeze` |

All 12 tests pass.

---

## 5. L1 Data Cache Controller
### 5.0 Commits
| Responsible for | Commits |
| :--- | :--- |
| Controller interface: ports to the Memory stage, L2 and the hazard unit | [f1fecdc](https://github.com/AlfredHong2006/Team10/commit/f1fecdc) |
| Hit check, replacement, LRU, write-through and `MemStall` | [3e1086e](https://github.com/AlfredHong2006/Team10/commit/3e1086e) |
| Unit testbench (12 tests) | [485863e](https://github.com/AlfredHong2006/Team10/commit/485863e), [299e52b](https://github.com/AlfredHong2006/Team10/commit/299e52b), [a6efb39](https://github.com/AlfredHong2006/Team10/commit/a6efb39) |
| Verilator 5.032 fix and results | [f005327](https://github.com/AlfredHong2006/Team10/commit/f005327), [7f4e06a](https://github.com/AlfredHong2006/Team10/commit/7f4e06a) |

### 5.1 Specification
The cache follows Alfred's spec: 4 KB, 2-way set-associative, one 32-bit word per block, write-through with write-allocate, and one LRU bit per set. The storage (`cache_storage.sv`) was written by Pravallika. The cache controller utilises and builds on them.

| Address bits | Field | Size |
| :--- | :--- | :--- |
| `[1:0]` | Byte in word (handled in `memory.sv`) | 2 bits |
| `[10:2]` | Set | 9 bits → 512 sets |
| `[31:11]` | Tag | 21 bits |

512 sets × 2 ways × 4 bytes = 4 KB.

> **Diagram to add:** the address split above, and `Memory stage ↔ cache_ctrl ↔ cache_storage`, with L2 underneath and `MemStall` going to the hazard unit.

### 5.2 A Combinational Controller
The controller has **no state register**. On a miss, `MemStall` freezes the pipeline, so the EM register keeps presenting the same address and data every cycle until L2 answers. The request itself holds the state, which removes a whole FSM.

```systemverilog
assign Hit      = Hit0 || Hit1;
assign Ready    = Hit || L2Ready;
assign MemStall = Req && !Ready;
assign L2Req    = Req && !Hit;
assign L2WE     = Req && WE && Ready;  // only once the access completes
```

**Key design points:**
- **`Ready = Hit || L2Ready`.** On a miss, the word from L2 goes straight to the pipeline in the cycle it arrives, with no extra cycle to read it back out of L1.
- **`L2WE` is gated by `Ready`.** Without the gate, a store miss would write to L2 on every stalled cycle while the request is in flight. With it, L2 is written exactly once.
- **Write-allocate.** On a store miss the word is written into L1 as well as L2, so a following load of the same address hits.

> **Diagram to add (store-miss timing waveform):** rows `clk`, `Req`, `WE`, `Hit`, `L2Ready`, `MemStall`, `L2WE`, and "pipeline" (frozen/moving), over about 5 cycles. A store reaches the memory stage in cycle 1: `Req` = `WE` = 1, `Hit` = 0, so `MemStall` goes high and the pipeline is frozen. `L2Ready` stays 0 for cycles 1 to 3, then pulses high in cycle 4. In cycle 4 `MemStall` drops, `L2WE` is high for **that one cycle only**, and the word is written into L1. In cycle 5 the pipeline moves on. Mark with a dashed line where `L2WE` *would* have been high every cycle without the `Ready` gate.

### 5.3 Replacement and LRU

```systemverilog
if (!V0)      ReplaceWay = 1'b0;  // fill an empty way first
else if (!V1) ReplaceWay = 1'b1;
else          ReplaceWay = U;     // both full: evict the least recently used
assign UNext = !Way;              // the LRU is the way we did not just use
```

With two ways, one bit per set gives true LRU: every completed access points the bit at the other way.

### 5.4 Debugging
- **Pushed code that didn't compile.** I pushed the finished controller before running Verilator on it. Alfred fixed the syntax errors while wiring the cache into the pipeline, so my mistake cost a teammate time. After that I always linted before pushing.
- **Store misses and L2 writes.** Working through a store miss cycle by cycle showed that `L2WE` had to be gated, otherwise the frozen store would write L2 repeatedly.
- **Cutting tests that tested nothing new.** My first testbench outline had overlapping tests; I removed them and kept 12 that each prove one rule 

### 5.5 Testing

| Test | What it proves |
| :--- | :--- |
| `NoRequestNoStall` | No stall or write without a request |
| `LoadMissCompletesWhenL2Ready` | A miss stalls until L2 answers, then returns L2's data |
| `LoadMissThenHit` | The filled word hits next time |
| `LoadNoWriteL2` | Loads never write L2 |
| `StoreMissStallsUntilL2Ready` | Store misses also wait for L2 |
| `StoreMissThenLoadHit` | Write-allocate |
| `StoreHitUpdatesData`, `StoreHitWritesThroughToL2` | Store hits update L1 and L2 |
| `SameSetDifferentTagMisses` | The tag check works |
| `SameSetTwoWaysBothHit` | Both ways are used |
| `ThirdTagEvictsLeastRecentlyUsed`, `HitUpdatesLeastRecentlyUsed` | LRU replacement |

All 12 tests pass. On the full CPU, my counters later measured an L1 hit rate of **91.6%** on PDF.

---

## 6. Extension Planning and Workflow
### 6.0 Commits
| Responsible for | Commits |
| :--- | :--- |
| `EXTENSIONS.md` and the `Extensions` branch | [5089feb](https://github.com/AlfredHong2006/Team10/commit/5089feb) |
| Extension list and owners | [7e414a5](https://github.com/AlfredHong2006/Team10/commit/7e414a5), [362cb73](https://github.com/AlfredHong2006/Team10/commit/362cb73) |

For the extensions we would all be changing shared files like `top.sv` and `control.sv` at the same time. I created the `Extensions` branch off the cache branch and wrote `EXTENSIONS.md` to set out how we would work to avoid conflicts.

**Basic overview of instructions:**
- each extension gets its own branch created from `Extensions`;
- each extension is written up in its own README, so READMEs can't conflict when merged;
- merge `Extensions` into your branch often, so conflicts in shared files stay small;
- open a pull request into `Extensions` and get it reviewed when finished.

I also planned which extensions to take on by checking time feasibility and actual possible benefit to the CPU; this resulted in the removal of FPGA synthesis, and later the instruction cache, since our `insmem.sv` is read combinationally (same cycle) so we would save no cycles.

---

## 7. Pipelined CPU Verification and Build Tooling
### 7.0 Commits
| Responsible for | Commits |
| :--- | :--- |
| F1 and five edge-case programs on the pipelined CPU | [bc2eb53](https://github.com/AlfredHong2006/Team10/commit/bc2eb53) |
| Full results on the merged pipelined CPU (12/12, including MulDiv) | [d226c12](https://github.com/AlfredHong2006/Team10/commit/d226c12) |
| Makefile to build and run every test and the F1 program | [3d06425](https://github.com/AlfredHong2006/Team10/commit/3d06425) |

### 7.1 Edge-Case Programs
The five reference programs don't cover some cases that are easy to get wrong in a pipeline, so I wrote five more. Each one just produces `a0`, which `verify.cpp` easily checks:

| Program | Expected `a0` | What it checks |
| :--- | :---: | :--- |
| `6_x0_reg` | 7 | `x0` is always 0: writing to it does nothing, and reading it always gives 0 |
| `7_imm_edges` | 42 | Immediates at their limits: the largest (2047) and smallest (-2048) 12-bit values, `li` where `lui` must round up, and overflow wrapping around |
| `8_byte_mem` | 647 | Byte loads and stores: `sb` stores only the low byte, `lbu` zero-extends and the last byte of data memory works |
| `9_nested_call` | 112 | Subroutine calls and branches: a call inside a call, returning through a saved address, and branches both taken and not taken |
| `10_lfsr` | 127 | The F1 `random` subroutine visits all 127 non-zero values before repeating |

- **`6_x0_reg`:** Writes 5 to `x0` and then reads `x0` straight away. This checks that the hazard unit doesn't forward a value for `x0`.
- **`7_imm_edges`:** Uses 2047 and -2048, builds `0x12FFF` (where `lui` must round up because the low 12 bits are negative) plus its negative, which must add to 0, and checks that `0x7FFFFFFF + 1` wraps to `0x80000000`. 
- **`8_byte_mem`:** Stores `0x1FF`, `0x80` and `-1` into neighbouring bytes, leaves a gap byte untouched, and writes to the last address `0x1FFFF`. The sum read back is only right if `sb` writes one byte and `lbu` zero-extends.
- **`9_nested_call`:** `outer` saves `ra` in `s0` before calling `inner` twice, then returns through `s0`. It also checks a branch that shouldn't be taken and one that should be; for example a0 = 112 only if every jump and return went to the right place.
- **`10_lfsr`:** Runs the F1 `random` subroutine from 1 until it returns to 1; running all 127 steps uniquely proves the lfsr works.

### 7.2 Makefile

| Command | What it runs |
| :--- | :--- |
| `make test` | Every program through `verify.cpp` (13 tests) |
| `make f1` | Only the F1 program |
| `make pdf` | Only the PDF program |
| `make unit` | Unit testbenches: hazard, cache_ctrl, perf_counts, btb, ras (52 tests) |
| `make all` | `test` and `unit` |

---

## 8. Extension: Performance Counters
Before trying to make the CPU faster, I wanted to measure where it loses cycles. I added hardware performance counters that count how many cycles a program takes, how many instructions it finishes, and where every other cycle goes. These numbers are how I (and the team for their respective isntructions) proved that each later extension actually helped, and by how much.

### 8.0 Commits

| Responsible for | Commits |
| :--- | :--- |
| Design written first in the README | [6df686c](https://github.com/AlfredHong2006/Team10/commit/6df686c), [e0f0473](https://github.com/AlfredHong2006/Team10/commit/e0f0473), [a5236c0](https://github.com/AlfredHong2006/Team10/commit/a5236c0) |
| Counter module (`perf_counts.sv`) | [b8cc00f](https://github.com/AlfredHong2006/Team10/commit/b8cc00f), [e586332](https://github.com/AlfredHong2006/Team10/commit/e586332) |
| L2 miss signal in `memory.sv`, wiring in `top.sv` | [e431396](https://github.com/AlfredHong2006/Team10/commit/e431396), [446bd77](https://github.com/AlfredHong2006/Team10/commit/446bd77) |
| CPU-level counter checks for every program, and results | [33eed4e](https://github.com/AlfredHong2006/Team10/commit/33eed4e), [0abe542](https://github.com/AlfredHong2006/Team10/commit/0abe542) |
| Unit testbench (13 tests) and results | [ec088c2](https://github.com/AlfredHong2006/Team10/commit/ec088c2), [4abb83f](https://github.com/AlfredHong2006/Team10/commit/4abb83f), [95e54ad](https://github.com/AlfredHong2006/Team10/commit/95e54ad) |
| Results and analysis | [1269842](https://github.com/AlfredHong2006/Team10/commit/1269842) |

### 8.1 Why Measure: CPI
The key measure is **CPI (cycles per instruction)**. From the lectures, CPU time = instructions × CPI × clock period, and CPI is the term our hardware choices actually change. In an ideal 5-stage pipeline one instruction finishes every cycle, so CPI = 1. Anything above 1 is cycles lost to hazards (Section 4).

### 8.2 Where the Lost Cycles Go
Every lost cycle comes from one of the hazards in section 4.1: a flush costs 2 cycles, a load-use stall 1 cycle, and a cache freeze 1 cycle for each frozen cycle.

Together these give the equation every program must satisfy:

cycles = instructions + 2 × flushes + load-use stalls + freeze cycles + ~2 (pipeline filling at the start)

### 8.3 What Is Counted
All counters are 32-bit, reset to 0 and are output ports of `top.sv`, so the testbench reads them the same way as `a0`.

| Counter | Increments when | Why |
| :--- | :--- | :--- |
| `cycles` | Every clock | Total run time |
| `instret` | `(RegWriteE \| MemWriteE \| BranchE \| JumpE) & !Freeze` | Instructions finished (see Count in Execute below) |
| `flushes` | `Flush & !Freeze` | Each flush wastes 2 cycles |
| `loaduse_stalls` | `Stall & !Freeze` | Each bubble wastes 1 cycle |
| `freeze_cycles` | `MemStall` | Cycles lost waiting for memory |
| `branches` | `(BranchE \| JumpE) & !Freeze` | Branches and jumps executed |
| `taken` | `PCSrcE & !Freeze` | Branches and jumps taken |
| `mem_accesses` | A load or store is in Memory and not frozen | L1 accesses |
| `cache_misses` | `MemStall & !MemStallPrev` | One per L1 miss (rising edge) |
| `l2_misses` | Main memory's `Ready` pulse | One per L2 miss |

`branches` and `taken` give the same value on the base CPU; they are separate so the predictor can be measured later.

### 8.4 Design
- **Separate, read-only module.** `perf_counts.sv` only reads signals that already exist in `top.sv` and drives nothing in the CPU, so it cannot change how any program runs.
- **Gate events with `!Freeze`.** During a cache miss every pipeline register holds its value, so the same instruction sits in Execute for several cycles. Without the gate, one load that missed would count as several instructions, and one branch as several flushes. Every event except `cycles` and `freeze_cycles` is ANDed with `!Freeze`.
- **A miss is the rising edge of `MemStall`.** `MemStall` stays high for the whole miss, so counting it every cycle would count cycles, not misses. One extra flip-flop, `MemStallPrev`, holds last cycle's value.
- **L2 misses use main memory's `Ready` pulse.** I added an `L2Miss` output to `memory.sv` from the one-cycle pulse main memory gives per request.
- **Count in Execute.** Branches are resolved there and the hazard signals already exist there. `pipe_de` clears every control signal on `clr`, and every real instruction sets at least one of `RegWrite`, `MemWrite`, `Branch` or `Jump`, so no extra valid bit has to travel down the pipeline.

> **Diagram to add (design):** the 5-stage pipeline drawn faintly at the top, with arrows *tapping off* existing signals into one `perf_counts` box below: `RegWriteE`, `MemWriteE`, `BranchE`, `JumpE`, `PCSrcE` from execute; `MemWriteM`, `ResultSrcM`, `MemStall` from memory; `Flush`, `Stall`, `Freeze` from the hazard unit; `L2Miss` from `memory.sv`. Inside the box, show a few event gates (e.g. `Flush` AND `!Freeze` → `FlushEvt`) feeding 32-bit counter registers, and the `MemStallPrev` flip-flop next to the `cache_misses` counter. The 10 counter outputs leave the box towards the testbench. **No arrow goes back into the CPU**: that shows it can't change how a program runs.

Each event is a one-line `assign`, and one `always_ff` block adds 1 to every counter whose event is true:

```systemverilog
assign InstrE    = (RegWriteE | MemWriteE | BranchE | JumpE) & !Freeze;
assign FlushEvt  = Flush & !Freeze;
assign L1MissEvt = MemStall & !MemStallPrev;

always_ff @(posedge clk) begin
    if (rst) begin
        cycles <= 32'd0;
        // ... every other counter and MemStallPrev reset to 0
    end
    else begin
        cycles <= cycles + 32'd1;
        if (InstrE)    instret       <= instret + 32'd1;
        if (FlushEvt)  flushes       <= flushes + 32'd1;
        if (MemStall)  freeze_cycles <= freeze_cycles + 32'd1;
        if (L1MissEvt) cache_misses  <= cache_misses + 32'd1;
        // ... same pattern for the other counters
        MemStallPrev <= MemStall;
    end
end
```

### 8.5 Debugging
- **Back-to-back L2 misses.** My first plan counted the rising edge of L2's request, but on back-to-back misses the request never drops between them, so the second miss would be lost. Switching to main memory's `Ready` pulse fixed this before it was built.
- **Counting hits more than once.** My first plan gated `mem_accesses` with `!MemStall`, which would miss a freeze from any other source; I changed it to `!Freeze` like every other event.
- **Making the testbench tell me when a counter is wrong.** `checkCounters` (below) uses the equation in 8.2, so any miscounted event makes the cycle total stop adding up.

### 8.6 Testing
1. **Unit level.** `perf_counts_tb.cpp` drives each event into the module by hand and checks the counts: `ResetClearsCounters`, `CyclesCountEveryClock`, `AllZeroNotCounted`, `StoreCounted`, `FrozenInstructionCountedOnce`, `TakenBranch`, `NotTakenBranch`, `FlushDuringFreezeCountedOnce`, `LoadUseStall`, `LoadHit`, `LoadMissCountedOnce`, `BackToBackMisses`, `L2MissPulses`. For example, a 3-cycle `MemStall` must give 1 miss and 3 freeze cycles, and a flush during a freeze must count once. All 13 pass.
2. **CPU level.** I changed the tests in `verify.cpp` to run until `a0` is correct and count the cycles, then `checkCounters` checks every program: `cycles` equals the cycles the testbench clocked, and `cycles − instret − 2·flushes − loaduse_stalls − freeze_cycles` is between 0 and 2.
3. **Cross-check.** The cycle and flush counts match the numbers I measured by hand in the testbench before this extension (for example `1_addi_bne`: 1,277 cycles, 254 flushes).

### 8.7 Results: Where the Cycles Go
**Cycles and CPI** (base pipelined CPU, before the branch predictor):

| Program | Cycles | Instructions | CPI | Flushes (×2 cycles) | Load-use stalls | Freeze cycles |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `1_addi_bne` | 1,277 | 767 | 1.66 | 254 | 0 | 0 |
| `2_li_add` | 8 | 6 | 1.33 | 1 | 0 | 0 |
| `3_lbu_sb` | 16 | 9 | 1.78 | 1 | 1 | 4 |
| `4_jal_ret` | 29 | 13 | 2.23 | 8 | 0 | 0 |
| `5_pdf` | 203,160 | 124,709 | 1.63 | 15,879 | 30,981 | 15,712 |
| `6_muldiv` | 12 | 10 | 1.20 | 1 | 0 | 0 |
| `6_x0_reg` | 6 | 4 | 1.50 | 0 | 0 | 0 |
| `7_imm_edges` | 19 | 17 | 1.12 | 1 | 0 | 0 |
| `8_byte_mem` | 31 | 21 | 1.48 | 1 | 0 | 8 |
| `9_nested_call` | 33 | 17 | 1.94 | 8 | 0 | 0 |
| `10_lfsr` | 5,279 | 3,748 | 1.41 | 699 | 127 | 4 |
| `f1` | 3,283 | 1,651 | 1.99 | 815 | 0 | 0 |

**Branches and cache:**

| Program | Branches | Taken | Taken rate | Mem accesses | L1 misses | L1 hit rate | L2 misses | L2 hit rate |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `1_addi_bne` | 254 | 254 | 100% | 0 | 0 | n/a | 0 | n/a |
| `2_li_add` | 1 | 1 | 100% | 0 | 0 | n/a | 0 | n/a |
| `3_lbu_sb` | 1 | 1 | 100% | 4 | 1 | 75.0% | 1 | 0% |
| `4_jal_ret` | 8 | 8 | 100% | 0 | 0 | n/a | 0 | n/a |
| `5_pdf` | 15,882 | 15,879 | 99.98% | 46,600 | 3,935 | 91.6% | 3,921 | 0.4% |
| `6_muldiv` | 1 | 1 | 100% | 0 | 0 | n/a | 0 | n/a |
| `6_x0_reg` | 0 | 0 | n/a | 0 | 0 | n/a | 0 | n/a |
| `7_imm_edges` | 2 | 1 | 50.0% | 0 | 0 | n/a | 0 | n/a |
| `8_byte_mem` | 1 | 1 | 100% | 9 | 2 | 77.8% | 2 | 0% |
| `9_nested_call` | 9 | 8 | 88.9% | 0 | 0 | n/a | 0 | n/a |
| `10_lfsr` | 952 | 699 | 73.4% | 762 | 1 | 99.9% | 1 | 0% |
| `f1` | 824 | 815 | 98.9% | 0 | 0 | n/a | 0 | n/a |

> **Diagram to add:** a stacked bar splitting PDF's 203,160 cycles into useful instructions (124,709, 61.4%), flushes (15,879 × 2 = 31,758, 15.6%), load-use stalls (30,981, 15.2%) and cache freeze (15,712, 7.7%), next to the same bar after the branch predictor (section 9.9).

**What the results show:**
- **Most branches are taken.** In every program with a loop, over 70% of branches and jumps are taken, but the pipeline always fetches PC+4, which is effectively predicting "not taken" every time. Flushes cost 1,630 of F1's 3,283 cycles, about half. This is why I built a branch predictor next.
- **A predictor alone has a ceiling on PDF.** PDF loses about 31.8k cycles to flushes, 31k to load-use stalls and 15.7k to cache freezes, so removing every flush could save at most about 16% of its run time. Load-use stalls are mostly fixed by reordering instructions in the program, not by hardware.
- **L2 barely helps PDF.** 3,921 of 3,935 L1 misses also miss in L2, because PDF reads each piece of data once, in order. L2 would only help a program whose data is bigger than L1 (4 KB) but fits in L2 (16 KB).
- These counters were also used as the baseline for the team's cache-blocks extension.

---

## 9. Extension: Branch Predictor
### 9.0 Commits
| Responsible for | Commits |
| :--- | :--- |
| Design written first in the README | [94a27e8](https://github.com/AlfredHong2006/Team10/commit/94a27e8), [7384f62](https://github.com/AlfredHong2006/Team10/commit/7384f62) |
| Branch target buffer with 2-bit counters (`btb.sv`) | [3f4cd8d](https://github.com/AlfredHong2006/Team10/commit/3f4cd8d), [5123328](https://github.com/AlfredHong2006/Team10/commit/5123328), [10f4fff](https://github.com/AlfredHong2006/Team10/commit/10f4fff) |
| Return address stack with mispredict repair (`ras.sv`) | [c135204](https://github.com/AlfredHong2006/Team10/commit/c135204) |
| Predictor unit: prediction, type decode, mispredict check (`branch_predictor.sv`) | [e54ce73](https://github.com/AlfredHong2006/Team10/commit/e54ce73), [4705e31](https://github.com/AlfredHong2006/Team10/commit/4705e31), [ff22c93](https://github.com/AlfredHong2006/Team10/commit/ff22c93) |
| Pipeline integration: fetch mux, pipeline register fields, top-level wiring | [d61e6fd](https://github.com/AlfredHong2006/Team10/commit/d61e6fd), [7f11bcf](https://github.com/AlfredHong2006/Team10/commit/7f11bcf), [afac95c](https://github.com/AlfredHong2006/Team10/commit/afac95c), [d3d429c](https://github.com/AlfredHong2006/Team10/commit/d3d429c), [9f1545a](https://github.com/AlfredHong2006/Team10/commit/9f1545a) |
| Results with the predictor off, on, and with the RAS off | [475473d](https://github.com/AlfredHong2006/Team10/commit/475473d), [00a3f41](https://github.com/AlfredHong2006/Team10/commit/00a3f41) |
| BTB testbench (8 tests) and results | [fdb2ebe](https://github.com/AlfredHong2006/Team10/commit/fdb2ebe), [f096eea](https://github.com/AlfredHong2006/Team10/commit/f096eea) |
| RAS testbench (7 tests) and results | [ec44ed8](https://github.com/AlfredHong2006/Team10/commit/ec44ed8), [92dffb8](https://github.com/AlfredHong2006/Team10/commit/92dffb8), [a11df24](https://github.com/AlfredHong2006/Team10/commit/a11df24) |

### 9.1 The Problem: Control Hazards
The base CPU always fetches PC+4 and only resolves a branch in execute, so it is already a predictor that always guesses "not taken" and pays a 2-cycle flush every time it's wrong (see section 4.1). The counters showed that guess is wrong on almost every branch (see section 8.7).

### 9.2 Background
**2-bit counter.** Lecture 11 introduces a 1-bit history: predict taken if the branch was taken last time. On a loop this mispredicts twice per run, once when the loop exits and again when it is re-entered. A 2-bit counter needs two wrong outcomes in a row before its prediction flips, and it moves one level at a time, so it can never go straight from 11 to 00:

| Counter | State | Predicts | If taken | If not taken |
| :---: | :--- | :--- | :---: | :---: |
| 11 | Strongly taken | Taken | 11 | 10 |
| 10 | Weakly taken | Taken | 11 | 01 |
| 01 | Weakly not taken | Not taken | 10 | 00 |
| 00 | Strongly not taken | Not taken | 01 | 00 |

> **Diagram to add (2-bit counter state diagram):** four circles in a row: 00 strongly not taken, 01 weakly not taken, 10 weakly taken, 11 strongly taken. "T" (taken) arrows move one step right, "NT" (not taken) arrows move one step left, with self-loops "T" on 11 and "NT" on 00. Shade 10 and 11 as "predict taken". Mark a new BTB entry starting at 10.

**Branch target buffer (BTB).** In Fetch the instruction hasn't been decoded, so the CPU doesn't know whether it is a branch or where it goes. Lecture 11 introduces the BTB: a table of branch instructions storing each one's destination and what it did most recently. My BTB is exactly that, with the history widened to the 2-bit counter above.

**Return address stack (RAS).** Lecture 11 shows that `jalr x0, 0(ra)` is `ret`, but not how to predict it. Returns are a problem for a BTB: in my `f1.s`, the `delay` subroutine is called from 3 places, so its `ret` goes back to a different address each time, while a BTB entry holds only one target. A RAS works like the program's call stack, last in first out: each call pushes its return address (PC+4), and each return pops the most recent one. 

**Two kinds of misprediction:**
- **Direction:** predicted taken but not taken, or the other way round.
- **Target:** predicted taken and taken, but to a different address (for example a `ret` to a different caller).

Both are caught in execute and fixed with the same flush as before, so a wrong prediction costs time but never gives a wrong result.

### 9.3 Design Overview
| Module | Job |
| :--- | :--- |
| `rtl/btb.sv` | Remembers each taken branch or jump: its target, its 2-bit counter and its type |
| `rtl/ras.sv` | Remembers return addresses for `ret` |
| `rtl/branch_predictor.sv` | Combines BTB and RAS into one prediction in Fetch, checks it in Execute, and trains both |
| `fetch.sv`, `pipe_fd.sv`, `pipe_de.sv`, `hazard.sv`, `top.sv` | Use the prediction, carry it down the pipeline, flush on a mispredict |

> **Diagram to add:** Fetch with `PCF` going into the BTB and RAS; a 3-way mux choosing `PCCorrectE` / `PredTargetF` / `PCPlus4F`; `PredTaken`, `PredTarget` and `RasSp` travelling through FD and DE; Execute sending `MispredictE` back to the mux, the hazard unit and the BTB update.

### 9.4 Branch Target Buffer
**Purpose:** given only the PC in Fetch, say whether this instruction is a known branch or jump, which way to guess, and where it goes.

| Field | Bits | Meaning |
| :--- | :---: | :--- |
| `valid` | 1 | The entry holds a real branch (all cleared on reset) |
| `tag` | 26 | `PC[31:6]`: which instruction the entry belongs to |
| `target` | 32 | Where the branch or jump went the last time it was taken |
| `ctr` | 2 | 2-bit saturating counter; `ctr[1]` is the guess |
| `type` | 2 | 00 branch, 01 jump, 10 call, 11 return |

**Size: 16 entries.** Our test programs have fewer than 20 branch and jump sites, and each needs only one entry, so 16 can hold nearly every taken branch at once.

**Lookup in Fetch: splitting the PC.** The lookup works like a direct-mapped cache:
- `PC[1:0]` is not used: every instruction is 4 bytes and starts at a multiple of 4, so these bits are always 00.
- `PC[5:2]` is the index (16 entries need 4 bits). These are the lowest bits that change from one instruction to the next.
- `PC[31:6]` is the tag. Index and tag together identify exactly one instruction, so a different branch with the same index can't falsely hit.

> **Diagram to add (BTB lookup):** a 32-bit PC drawn as three coloured boxes `[31:6] tag | [5:2] index | [1:0] 00`. The index arrow points to one row of a 16-row table with columns valid, tag, target, ctr, type. A comparator checks the stored tag against `PC[31:6]` and ANDs it with `valid` to give `HitF`; next to it, `ctr[1]` gives the direction and `target` gives where to go.

**What a hit means.** Entries are only created for branches and jumps that were taken, so a hit tells Fetch, before the instruction is decoded, that it is a branch or jump, which way to guess (`ctr[1]`) and where it goes. A miss fetches PC+4 as before, which is usually right for a branch that has never been taken. The lookup is combinational, like `insmem`, so the result is ready in the same cycle.

**Training in Execute.** A second read port at `PCE` lets Execute ask whether the branch is already in the table. Each branch or jump updates it once:

| Case | Condition | Action |
| :--- | :--- | :--- |
| Already in BTB | `UpdEnE` and `UpdHitE` | Counter +1 if taken, −1 if not, saturating at 11 and 00. If taken, rewrite target and type |
| Not in BTB, taken | `UpdEnE` and `TakenE` | Create the entry: valid = 1, tag, target, type, counter = 10 (weakly taken, since it has just been taken once) |
| Not in BTB, not taken | | Nothing: a miss already predicts not taken |

```systemverilog
if (UpdHitE) begin
    if( TakenE && ctr_mem[IdxE] != 2'b11) ctr_mem[IdxE] <= ctr_mem[IdxE] + 2'b01;
    if(!TakenE && ctr_mem[IdxE] != 2'b00) ctr_mem[IdxE] <= ctr_mem[IdxE] + 2'b11; // -1
end
else if(TakenE) begin   // allocate
    valid[IdxE] <= 1'b1;
    ctr_mem[IdxE] <= 2'b10;
end
```

**Why the counter lives inside the BTB entry** rather than in a separate table: a branch that is not taken is not allocated, and a BTB miss already means "predict not taken", so a separate table would add hardware without changing any prediction.

### 9.5 Return Address Stack
The RAS is a 4-entry stack. A call in Fetch pushes PC+4, and a return pops and uses the top as its target. Calls and returns are recognised from the register fields: a call is a jump with `rd = ra`, a return is a `jalr` with `rs1 = ra` and `rd = x0`.

**Mispredict repair.** Fetch runs ahead of Execute, so instructions on a wrong path may already have pushed or popped. Every instruction carries the previous value of the stack pointer (`RasSp`) down the pipeline. On a mispredict, the RAS restores the pointer from the mispredicted instruction's saved previous value and re-applies that instruction's own push or pop:

```systemverilog
else if(RestoreE) begin
    if(RestorePushE) begin stack[RestSpPlus1] <= RestoreAddrE; sp <= RestSpPlus1; end
    else if(RestorePopE) sp <= RestSpMinus1;
    else sp <= RestoreSpE;
end
```

Push and pop only happen when Fetch actually advances (not stalled, frozen or about to be flushed).

> **Diagram to add (RAS snapshots):** the 4-slot stack drawn three times side by side, using `9_nested_call`. (1) `main` calls `outer`: the return address into `main` is pushed and `sp` points at it. (2) `outer` calls `inner`: the return address into `outer` is pushed on top, `sp` moves up. (3) `inner` returns: the top is popped and used as the target, `sp` moves back down (the old value is still in the slot but above `sp`). Label each arrow "push PC+4" or "pop → target".

### 9.6 Prediction, Mispredict Detection and Integration
**Making the prediction.** On a BTB hit, the entry's type decides the guess: a branch follows its counter, a jump or call is always taken (a call also pushes PC+4 onto the RAS), and a return takes its target from the top of the RAS instead of the BTB:

```systemverilog
if (HitF) begin
    case (TypeF)
        2'b00: RawTakenF = CtrF[1];                         // branch: use the 2-bit counter
        2'b01: RawTakenF = 1'b1;                            // jump: always taken
        2'b10: begin RawTakenF = 1'b1; RawPushF = 1'b1; end // call: taken + push
        2'b11: begin                                        // return: taken + pop
            RawTakenF  = 1'b1;
            RawTargetF = RAS_EN ? TopF : BtbTargetF;
            RawPopF    = 1'b1;
        end
        default: ;
    endcase
end
```

**Checking it in execute.** The two kinds of misprediction from 9.2, and where fetch should really go:

```systemverilog
assign MispredictE = (PCSrcE != PredTakenE) | (PCSrcE & PredTakenE & (PCTargetE != PredTargetE));
assign PCCorrectE  = PCSrcE ? PCTargetE : PCPlus4E;
```

| File | Change |
| :--- | :--- |
| `fetch.sv` | Next PC is `PCCorrectE` on a mispredict, else `PredTargetF` if predicted taken, else `PCPlus4F` |
| `pipe_fd.sv`, `pipe_de.sv` | Carry `PredTaken`, `PredTarget` and `RasSp` to Execute, cleared on flush |
| `hazard.sv` | Flush only on `MispredictE`, not on every taken branch |
| `top.sv` | Predictor instance with `ENABLE` and `RAS_EN` parameters |

The fetch mux in `fetch.sv` puts it together; fixing a wrong guess always comes first:

```systemverilog
always_comb begin
    if(MispredictE) PCNextF = PCCorrectE;
    else if(PredTakenF) PCNextF = PredTargetF;
    else PCNextF = PCPlus4F;
end
```

`ENABLE = 0` turns prediction off (always predict not taken), so I could check that the new wiring alone changed nothing before turning it on.

### 9.7 Debugging
- **Endless mispredicts after a flush.** When I first turned the predictor on, the CPU flushed over and over. The `clr` block in `pipe_de.sv` cleared the old control signals on a flush but not my new `PredTaken`/`PredTarget`/`RasSp` fields, so after each flush still "predicted taken", Execute saw a mispredict and flushed again. I found it because the flush counter rose instead of falling, and fixed it by clearing the new fields.
- **Calls not recognised.** My first draft identified calls using `JalrE`, which only matches `jalr`, so `jal` calls would never push. Calls are any jump with `rd = ra`, so the finished version uses `JumpE`.
- **Updating the wrong BTB entry.** One counter update read `ctr_mem[index]`, a leftover name, instead of `ctr_mem[IdxE]`, the entry of the branch being resolved.
- **A testbench that passed while empty.** An early version of the BTB testbench reported every test passing while the test bodies were still empty. Since then I make sure each new test fails at least once before trusting a pass.

### 9.8 Testing

1. **Predictor off equals baseline.** With `ENABLE = 0`, every counter for every program matched the pre-predictor results exactly.
2. **Unit tests.**
   - `btb_tb.cpp`: `EmptyAfterReset`, `TakenBranchCreatesEntry`, `NotTakenMissCreatesNothing`, `TagStopsFalseHit`, `SaturatesHigh`, `FlipsAndSaturatesLow`, `ReplaceOnConflict`, `NoUpdateWhenDisabled` (8/8).
   - `ras_tb.cpp`: `ResetSp`, `PushThenTop`, `NestedLifo`, `OverflowWraps`, `RestoreUndoesWrongPath`, `RestoreRedoesCall`, `RestoreRedoesReturn` (7/7).
3. **Full CPU.** All 13 programs give the correct `a0` with the predictor on, and `checkCounters` still accounts for every cycle.

### 9.9 Results
| Program | Cycles before | Cycles after | Change | Flushes before | Flushes after |
| :--- | ---: | ---: | ---: | ---: | ---: |
| `5_pdf` | 203,160 | 171,430 | **−15.6%** | 15,879 | 14 |
| `f1` | 3,283 | 1,677 | **−48.9%** | 815 | 13 |
| `1_addi_bne` | 1,277 | 771 | −39.6% | 254 | 1 |
| `10_lfsr` | 5,279 | 4,907 | −7.0% | 699 | 514 |
| `4_jal_ret` | 29 | 25 | −13.8% | 8 | 6 |
| `9_nested_call` | 33 | 31 | −6.1% | 8 | 7 |

| Program | CPI before | CPI after |
| :--- | :---: | :---: |
| `5_pdf` | 1.63 | 1.37 |
| `f1` | 1.99 | 1.02 |
| `1_addi_bne` | 1.67 | 1.01 |

**Effect of the return address stack** (`RAS_EN = 0` vs `1`):
| Program | BTB only | BTB + RAS |
| :--- | ---: | ---: |
| `4_jal_ret` | 29 cycles / 8 flushes | 25 / 6 |
| `9_nested_call` | 33 / 8 | 31 / 7 |
| `f1` | 1,677 / 13 | 1,677 / 13 |

**What this shows:**
- On loop-heavy code almost every flush disappears. PDF's 14 remaining flushes are the first time each branch is seen, before it is in the BTB.
- PDF is now limited by load-use stalls (30,981 cycles lost) and cache freezes (15,712 lost), not branches, which shows where future work should've gone.
- `10_lfsr` improves least because its branches depend on random bits and keep changing direction, which a 2-bit counter can't follow.
- The RAS only helps when returns go back to different callers; the F1 test stops once all lights are on (`a0 = 255`), and up to that point `delay` is only called from inside the light loop, so the BTB's stored target is already right and the RAS changes nothing.

---

## 10. Full RV32I: Branch Instructions
### 10.0 Commits
| Responsible for | Commits |
| :--- | :--- |
| Decode every B-type branch; signed and unsigned compare in the ALU | [5f604cf](https://github.com/AlfredHong2006/Team10/commit/5f604cf) |
| Branch test program, test in `verify.cpp`, updated results | [0942d42](https://github.com/AlfredHong2006/Team10/commit/0942d42), [090dd3b](https://github.com/AlfredHong2006/Team10/commit/090dd3b) |

### 10.1 Design
Our CPU only supported `bne`. The control unit now accepts every B-type `funct3`, and the ALU's `Cond` output is chosen by `funct3`:

| `funct3` | Instruction | Condition |
| :---: | :--- | :--- |
| 000 | `beq` | `A == B` |
| 001 | `bne` | `A != B` |
| 100 | `blt` | signed `A < B` |
| 101 | `bge` | signed `A >= B` |
| 110 | `bltu` | unsigned `A < B` |
| 111 | `bgeu` | unsigned `A >= B` |

**Signed compare:** SystemVerilog compares `logic` vectors as unsigned. If the signs differ, the negative number is smaller; if they are the same, an unsigned compare gives the right answer:

```systemverilog
assign LessThanSigned = (SrcA[31] != SrcB[31]) ? SrcA[31] : (SrcA < SrcB);
```

### 10.2 Testing
`branches.s` checks `beq`, `blt`, `bge`, `bltu` and `bgeu` each taken and not taken. It uses `-1` and `1` because they give opposite answers for signed and unsigned compares (signed `-1 < 1`, but unsigned `0xFFFFFFFF > 1`). Each correct branch adds 1 to `a0` and any wrong branch jumps to a fail label, so a working CPU ends with `a0 = 10`. It passes in 37 cycles with the predictor, and all 13 CPU tests still pass.

---

## 11. Lessons Learned & Future Work

### What I Learnt
- **Measure before optimising.** The counters showed branches and load-use stalls each cost about 15% of PDF's run time and the cache under 8%, which made choosing the next extension a data-driven decision.
- **Plan in the README first.** Writing the design and expected results before the code meant I knew what each module had to do and how to test it.
- **Stalls, flushes and freezes interact.** My hardest bugs were at those boundaries: an event counted again during a freeze, a bubble carrying stale prediction bits, a store writing L2 on every frozen cycle.
- **Test at two levels.** Unit testbenches proved each module's rules; the CPU-level cycle balance caught integration bugs that no unit test could.
- **Lint before pushing.** One unchecked push cost a teammate time.

### What Went Wrong
- I started the extensions late, so the instruction cache I had planned was dropped.
- Full RV32I was left until the last day, so only the branch instructions are mine.
- Some early RTL fixes were replaced by the team's integrated version; agreeing on one integration branch sooner would have saved time.

### If I Had More Time
- **Static vs dynamic comparison** across every program, and a sweep of BTB size and RAS depth.
- **Global history (gshare)** to predict branches like the LFSR's that depend on other branches.
- **Reduce load-use stalls**, now the biggest loss on PDF.
- **Instruction cache with a next-line prefetcher**, and an L2 that returns whole blocks so multi-word L1 blocks reduce cycles, not just misses.

---

## 12. Reflection
Before this project, I was unaware of timelines and was inexperienced when it came to working in teams, but this experience taught me how to work in a team with strict, tight deadlines. 

The branch predictor was the part I enjoyed most. It went beyond the course material (the return address stack is not covered in lectures), and seeing PDF's flushes drop from 15,879 to 14 was the clearest proof that a design decision worked. It also connects to what I want to do next: low-latency hardware and FPGA design, where knowing exactly where every cycle goes matters.

Working in a team of four on one codebase taught me as much as the hardware. Agreeing on port names, setting up a branch workflow so we didn't overwrite each other, and merging into shared files like `top.sv` were problems I had to solve alongside the RTL.

