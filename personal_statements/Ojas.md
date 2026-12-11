# Ojas Joshi: Individual Contributions and Reflection
## Table of Contents
## 1. Introduction
My role in Team10 was mainly focused on verification and testing across the core processor work, covering the single-cycle processor, the pipelined processor and the cache hierarchy. Alongside this I took on architecture work that needed a deep understanding of how the CPU behaves cycle by cycle, in particular the hazard unit and the L1 data cache controller.

At the start of the project I wrote the team's division of work and the shared port names for the control unit. In the single-cycle phase I imported the reference testbench and test programs from the brief, fixed the issues in `top.sv`, `datamem.sv` and `control.sv` that stopped the CPU from building, and got all five reference programs passing. I also wrote the F1 starting lights program, which uses a JAL subroutine and a software LFSR for the random delay, together with its test in `verify.cpp`.

For the pipelined processor I designed the hazard unit (forwarding, load-use stalls and flushes) and wrote a 12-test unit testbench for it. For the cache hierarchy I designed the L1 data cache controller, a 2-way set-associative, write-through cache with LRU replacement, including the `MemStall` signal that freezes the pipeline on a miss, and wrote a 12-test testbench for it. I also wrote five extra assembly programs that test edge cases on the full CPU, such as writes to `x0`, immediate limits, byte memory access, nested calls and an LFSR.

For the extensions I took on more of an architectural and planning role. I set up the extension workflow (`EXTENSIONS.md` and the `Extensions` branch) and distributed the extensions across the team. I then took my testing a step further by building performance counters, which measure cycles, instructions, flushes, stalls and cache misses, and gave us a way to measure differences across the CPU. I used them to design and evaluate a branch predictor, made of a branch target buffer with 2-bit counters and a return address stack. With it, the PDF program drops from 203,160 to 171,430 cycles and its flushes from 15,879 to 14. Finally, I worked on the RV32I branch extension (`beq`, `blt`, `bge`, `bltu`, `bgeu`) and its assembly test, and built the Makefile that builds and runs every test and the F1 program.

The following sections detail my contributions and the design decisions taken throughout the project.

## 2. Single-Cycle CPU
I set up the team's division of work and shared port names for Lab 4, then took on testing for the single-cycle processor: importing the reference testbench, fixing the issues that stopped the CPU from building, getting all five reference programs passing, and writing the F1 starting lights program.

### 2.0 Summary of Contributions
| Contribution | Files | Commits |
| :--- | :--- | :--- |
| Division of work between team members | `division-of-work.md` | [eb51e54](https://github.com/AlfredHong2006/Team10/commit/eb51e54), [b3330cc](https://github.com/AlfredHong2006/Team10/commit/b3330cc), [842d0c9](https://github.com/AlfredHong2006/Team10/commit/842d0c9) |
| Shared port names for the control unit | `docs/port-names.md` | [2f40aff](https://github.com/AlfredHong2006/Team10/commit/2f40aff), [a0286c6](https://github.com/AlfredHong2006/Team10/commit/a0286c6) |
| Import of reference testbench and test programs from the brief | `tb/` | [26cbeba](https://github.com/AlfredHong2006/Team10/commit/26cbeba) |
| Instruction memory loads `program.hex` from the testbench directory | `insmem.sv` | [24ed93f](https://github.com/AlfredHong2006/Team10/commit/24ed93f) |
| Data memory syntax fixes, `trigger` port, register file and ALU instantiated in top | `datamem.sv`, `top.sv` | [e4f2954](https://github.com/AlfredHong2006/Team10/commit/e4f2954) |
| Missing control unit logic and top-level parameters | `control.sv`, `top.sv` | [135ff83](https://github.com/AlfredHong2006/Team10/commit/135ff83) |
| Result select multiplexer and first F1 program | `mux4.sv`, `control.sv`, `top.sv`, `f1.s` | [625d42e](https://github.com/AlfredHong2006/Team10/commit/625d42e) |

## 3. F1 Starting Lights Program

## 4. Pipelined CPU

## 5. Cache Hierarchy

## 6. Extensions