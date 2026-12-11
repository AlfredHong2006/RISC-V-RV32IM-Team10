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
13. [References](#13-references)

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

The hold time, as seen from the code above, is (4 x the random hold time) + STEP_DELAY. STEP_DELAY provides the minimum hold time, as the random hold time could be too small. All 8 lights then go out together in 1 instruction giving (`a0 = 0`), after a fixed pause (`OFF_DELAY`) the program jumps back to `restart` for the next sequence.

### 3.6 Debugging
- Random delays were mostly not noticeable. With the raw LFSR value as the delay, the difference between runs was too small to see, so the hold time became `(4 x s1) + STEP_DELAY` from `2 x s1 + STEP_DELAY`.
- An immediate was out of range; a constant was too large for a 12-bit addi immediate.

*maybe testing here?

---

## 4. Hazard Unit
### 4.0 Commits
| Responsible for | Commits |
| :--- | :--- |
| Hazard unit: forwarding, load-use stall and flush logic | [b56f0bc](https://github.com/AlfredHong2006/Team10/commit/b56f0bc) |
| Unit testbench (12 tests) and results | [db978ca](https://github.com/AlfredHong2006/Team10/commit/db978ca), [2b0fd43](https://github.com/AlfredHong2006/Team10/commit/2b0fd43), [351ce86](https://github.com/AlfredHong2006/Team10/commit/351ce86) |
| Redirect input documented for the branch predictor (fed by `MispredictE`) | [6b7cd29](https://github.com/AlfredHong2006/Team10/commit/6b7cd29) |

### 4.1 Overview:
| Hazard | What causes it | Example | How the hazard unit handles it |
| :--- | :--- | :--- | :--- |
| Data hazard (read after write) | An instruction in Execute reads a register that an older instruction in Memory or Writeback has computed but not yet written to the register file | `add t0, t1, t2` then `sub t3, t0, t4` | **Forward** the new value straight to the ALU input (`ForwardAE` / `ForwardBE`) |
| Load-use hazard | A load's data only exists at the end of Memory, one cycle too late to forward to the very next instruction | `lbu t0, 0(a1)` then `add t2, t0, t1` | **Stall** PC and FD for one cycle and insert a bubble in Execute (`Stall`), then forward |
| Control hazard | A taken branch or jump is only resolved in Execute, after two instructions from the wrong path have already been fetched | `bne t0, t1, loop` that is taken | **Flush** the two wrong instructions in Fetch and Decode (`Flush`); 2 cycles lost per taken branch |
| Memory stall | A load or store misses in the L1 cache and has to wait several cycles for L2 | `lbu` from an address not yet in the cache | **Freeze** every pipeline register and the PC until the data arrives (`Freeze = MemStall`) |


