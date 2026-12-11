# Team 10: RISC-V RV32I Processor

## Overview

Team 10 designed, built and verified a RISC-V processor in SystemVerilog, simulated with Verilator and demonstrated on Vbuddy. We started from the Lab 4 reduced CPU and built it up in stages: a single-cycle processor, a five-stage pipeline with hazard handling, and a two-level data cache. We then extended it beyond the brief.

**The final processor is on `main`.** It:

- implements **every RV32I instruction except `FENCE`, `ECALL` and `EBREAK`**, plus the **RV32M** multiply and divide instructions;
- is a **five-stage pipeline** with forwarding, load-use stalls and flushes;
- has a **two-level, 2-way set-associative write-through data cache** (4 KB L1, 16 KB L2, LRU replacement) in front of a main memory with a modelled delay, freezing the pipeline on a miss;
- has a **branch predictor** (branch target buffer with 2-bit counters and a return-address stack), which cut the PDF program from 203,160 to 171,430 cycles;
- has **performance counters** that measure where cycles are lost: instructions completed, flushes, load-use stalls, cache misses and cycles spent waiting for memory.

It passes **all 19 CPU tests** (the brief's reference programs and our own), and runs the **F1 starting lights** and **PDF** programs on Vbuddy. Every phase and extension was developed on its own branch, and all branches are kept to show the history (see [Branches](#branches)).

## Contents

1. [Team Members and Individual Statements](#team-members-and-individual-statements)
2. [What We Built](#what-we-built)
3. [Branches](#branches)
4. [How to Run](#how-to-run)
5. [Evidence](#evidence)
6. [Known Limitations](#known-limitations)
7. [Additional Documentation](#additional-documentation)
8. [Individual Contributions](#individual-contributions)

## Team Members and Individual Statements

| **Name** | **CID** | **Individual Statement** |
|---|---|---|
| Alfred Hong | 02689889 | [Alfred's Statement](personal_statements/Alfred.md) |
| Ojas | 02679839 | [Ojas's Statement](personal_statements/Ojas.md) |
| Pravallika Chittapragada | 02677676 | [Pravallika's Statement](personal_statements/Pravallika.md) |
| Ridhima Cheepala | 02651885 | [Ridhima's Statement](personal_statements/Ridhima.md) |

## What We Built

| Stage | What it does | Branch |
|---|---|---|
| Lab 4 | Reduced RISC-V CPU (`addi`, `bne`) | `Lab4` |
| Single-cycle | The instructions used by the reference programs (`addi`, `add`, `lui`, `lbu`, `sb`, `bne`, `jal`, `jalr`); runs the F1 and PDF programs | `Single-cycle` |
| Pipelined | 5 stages with forwarding, load-use stalls and flushing on taken branches and jumps | `Pipeline` |
| Data cache | 2-way set-associative write-through L1 (4 KB) and L2 (16 KB) with LRU replacement, in front of a main memory with a modelled delay. On a miss the whole pipeline freezes | `Cache` |
| Extensions | See below | See below |

### Extensions

| Extension | What it adds | Owner | Branch |
|---|---|---|---|
| RV32M | `mul`, `mulh`, `mulhsu`, `mulhu`, `div`, `divu`, `rem`, `remu` | Alfred | [`Extensions-MulDiv`](https://github.com/AlfredHong2006/Team10/tree/Extensions-MulDiv) |
| AMAT experiment | Average memory access time for different access patterns | Alfred | [`Extensions-AMAT-Experiment`](https://github.com/AlfredHong2006/Team10/tree/Extensions-AMAT-Experiment) |
| Performance counters | Counters for where cycles are lost: instructions, flushes, stalls and cache misses | Ojas | [`Performance-Counters`](https://github.com/AlfredHong2006/Team10/tree/Performance-Counters) |
| Branch prediction | Branch target buffer with 2-bit counters and a return-address stack | Ojas | [`branch-predictor`](https://github.com/AlfredHong2006/Team10/tree/branch-predictor) |
| RV32I branches | `beq`, `blt`, `bge`, `bltu`, `bgeu` | Ojas | [`RV32I-Branches-Extension`](https://github.com/AlfredHong2006/Team10/tree/RV32I-Branches-Extension) |
| Multi-word cache blocks | 4-word block fill from L2 into L1 | Ridhima | [`Extensions-Cache-Blocks`](https://github.com/AlfredHong2006/Team10/tree/Extensions-Cache-Blocks) |
| RV32I loads and stores | `lb`, `lh`, `lw`, `lhu`, `sh`, `sw` | Pravallika | [`RV32I-Memory`](https://github.com/AlfredHong2006/Team10/tree/RV32I-Memory) |
| RV32I ALU instructions | `sub`, `and(i)`, `or(i)`, `xor(i)`, `slt(i)`, `slt(i)u`, `sll(i)`, `srl(i)`, `sra(i)`, `auipc` | Pravallika | [`RV32I-ALU-Extension`](https://github.com/AlfredHong2006/Team10/tree/RV32I-ALU-Extension) |

Each extension was developed and tested on its own branch. They were then merged together into the `RV32I` branch, the top level was fixed, and `RV32I` was merged into **`main`, which holds the final processor**. All 19 CPU tests in `tb/tests/verify.cpp` pass on `main`.

Every extension above is on `main` except **multi-word cache blocks**, which is only on `Extensions-Cache-Blocks`. The RV32M and AMAT branches each also have one extra documentation commit that is not on `main`.

## Branches

We kept every branch, including finished feature branches, so the history of the project can be followed. We did not fix a naming rule at the start, so the names are not fully consistent (for example `Lab4` against `Single-cycle`, or `RV32I-auipc-Extension` against `RV32I-ALU-Extension`), but they follow a general pattern:

| Kind | Pattern | Examples | Purpose |
|---|---|---|---|
| Final design | `main` | `main` | The final integrated processor and all tests |
| Phase branches | Phase name, capitalised | `Lab4`, `Single-cycle`, `Pipeline`, `Cache`, `Extensions` | The working CPU at the end of each phase. Feature branches for that phase branch off and merge back into it |
| Feature branches | Mostly lower-case `phase-module` | `pipeline-alu`, `pipeline-fetch`, `pipeline-memwb`, `cache-storage`, `cache-L2`, `cache-integration` | One branch per GitHub issue, merged into the phase branch with a pull request |
| Extension branches | `Extensions-*`, `RV32I-*`, or the extension name | `Extensions-MulDiv`, `RV32I-Memory`, `RV32I-ALU-Extension`, `branch-predictor`, `Performance-Counters` | One branch per extension, created from `Extensions` |
| Integration | `RV32I` | `RV32I` | The extensions merged together before going into `main` |
| Testing and Vbuddy | Descriptive | `datamem-tests`, `f1-vbuddy`, `single-cycle-vbuddy` | Testbenches and Vbuddy demonstrations |
| Documentation | Descriptive | `cache-spec`, `Final-Documentation` | Specifications and the final write-up |

Exceptions: a few early branches are named after their author (`ojas-hazard-unit`, `ojas-testbench`, `ojas-tests`), and one is named after its GitHub issue number (`60-cache-ctrl`).


## How to Run

Requires Verilator and GoogleTest. From the repo root:

| Command | What it does |
|---|---|
| `make` | Runs everything: the CPU tests and the unit tests |
| `make test` | Runs every program in `tb/asm` on the CPU and checks `a0` (`tb/tests/verify.cpp`) |
| `make unit` | Runs the unit testbenches (hazard unit, L1 cache controller, performance counters, BTB, RAS, AMAT) |
| `make f1` | Runs only the F1 starting lights test |
| `make pdf` | Runs only the PDF reference program test |
| `make clean` | Deletes the test output in `tb/test_out` |

The F1 lights on Vbuddy use `tb/f1_vbuddy.cpp`, with the Vbuddy port set in `tb/vbuddy.cfg`.

## Evidence

- **CPU tests:** [`tb/verify_results.txt`](tb/verify_results.txt)
- **Unit tests:** [`hazard`](tb/hazard_results.txt), [`cache_ctrl`](tb/cache_ctrl_results.txt), [`perf_counts`](tb/perf_counts_results.txt), [`btb`](tb/btb_results.txt), [`ras`](tb/ras_results.txt), [`amat`](tb/amat_results.txt)
- **F1 lights on Vbuddy:** [`tb/f1_video.mp4`](tb/f1_video.mp4)

## Known Limitations

- Misaligned halfword and word loads and stores are not supported.

## Additional Documentation

- [RV32M Multiplication and Division Extension](https://github.com/AlfredHong2006/Team10/tree/Extensions-MulDiv)
- [AMAT Experiment](https://github.com/AlfredHong2006/Team10/tree/Extensions-AMAT-Experiment)
- [AI Usage Declaration](AI_USAGE.md)

## Individual Contributions

The following tables summarise each team member's contributions throughout the project.

### Contribution Key

| Symbol | Description |
| :---: | :--- |
| +++ | Principal contributor |
| ++ | Substantial contributor |
| + | Minor contributor |
| | No recorded direct contribution |

### Phase 1: Single-Cycle Processor

| Task | Alfred | Ojas | Pravallika | Ridhima |
| :--- | :---: | :---: | :---: | :---: |
| Control unit | +++ | ++ | | + |
| Sign extension | +++ | + | | |
| Program counter | +++ | | | |
| Instruction memory | +++ | + | | |
| ALU | + | + | +++ | |
| Register file | | | +++ | |
| Data memory | | + | +++ | |
| Lab 4 integration | ++ | + | + | +++ |
| Single-cycle integration | +++ | ++ | + | |
| Reference testbench setup | + | +++ | | ++ |

### Phase 2: Pipelined Processor

| Task | Alfred | Ojas | Pravallika | Ridhima |
| :--- | :---: | :---: | :---: | :---: |
| Pipeline architecture | +++ | | | |
| Interface specification | +++ | | | |
| Pipelined control unit | +++ | | | |
| Fetch stage | +++ | | | |
| Decode stage | + | | | +++ |
| Execute stage | +++ | | | |
| Memory stage | +++ | | | |
| Writeback stage | +++ | | | |
| FD and DE registers | | + | | +++ |
| EM and MW registers | | | +++ | |
| ALU and LUI forwarding | ++ | ++ | +++ | |
| Register-file timing | ++ | | +++ | |
| Hazard unit | ++ | +++ | | |
| Top-level integration | +++ | | | |
| Debugging and verification | +++ | ++ | ++ | + |

### Phase 3: Cache Hierarchy

| Task | Alfred | Ojas | Pravallika | Ridhima |
| :--- | :---: | :---: | :---: | :---: |
| Cache architecture | +++ | | | |
| Cache specification | +++ | | | |
| Shared cache storage | ++ | | +++ | |
| L1 cache controller | + | +++ | | |
| L2 cache controller | +++ | | | |
| Main memory | +++ | | | |
| Memory latency modelling | +++ | | | |
| Word writes and byte handling | +++ | | + | |
| Pipeline register enables | + | | | +++ |
| Pipeline freeze mechanism | +++ | | | ++ |
| Cache hierarchy integration | +++ | + | + | |
| Cache system debugging | +++ | + | + | |

### Phase 4: Extensions

| Task | Alfred | Ojas | Pravallika | Ridhima |
| :--- | :---: | :---: | :---: | :---: |
| RV32M arithmetic unit | +++ | | | |
| RV32M pipeline integration | +++ | | | |
| RV32M arithmetic unit tests	| +++ | | | |
| RV32M assembly and CPU integration test	| +++ | | | |
| RV32M load-use hazard verification | +++ | | | |
| Performance counters module | | +++ | | |
| Performance counter integration | | +++ | | |
| Performance-counter correctness tests | | +++ | | |
| AMAT experiment: temporal locality and cache conflict misses | +++ | | | |
| CPU performance measurement across all test programs | | +++ | | |
| Branch target buffer with 2-bit saturating counters | | +++ | | |
| Return-address stack with mispredict recovery | | +++ | | |
| Branch predictor unit | | +++ | | |
| Branch predictor pipeline integration | | +++ | | |
| Branch predictor performance evaluation | | +++ | | |
| Additional load instructions | | | +++ | |
| Additional store instructions | | | +++ | |
| Memory stage integration | | | +++ | |
| Assembly tests for new instructions | | | +++ | |
| Logic, set-less-than and `sub` instructions | | | +++ | |
| Shift instructions and 4-bit `ALUControl` | | | +++ | |
| `auipc` (PC as ALU operand) | | | +++ | |
| Assembly tests for new ALU instructions | | | +++ | |
| RV32I branch decode | | +++ | | |
| Signed and unsigned branch comparison in ALU | | +++ | | |
| Branch instruction assembly test and CPU test | | +++ | | |

### Testing and Verification

| Task | Alfred | Ojas | Pravallika | Ridhima |
| :--- | :---: | :---: | :---: | :---: |
| Lab 4 unit testbenches | + | | | +++ |
| Makefile | | +++ | | |
| Control unit testbench | | | | +++ |
| Execute stage testbench | +++ | | | |
| Hazard unit testbench | | +++ | | |
| Data memory testbench | | | +++ | |
| Cache storage testbench | | | +++ | |
| L1 cache testbench | | +++ | | |
| L2 cache testbench | +++ | | | |
| Main memory testbench | +++ | | | |
| RV32M unit testbench | +++ | | | |
| RV32M CPU integration test | +++ | | | |
| Brief test programs in verify.cpp | | +++ | | + |
| Edge-case assembly tests | | +++ | | |
| Branch target buffer testbench | | +++ | | |
| Return-address stack testbench | | +++ | | |
| Performance counter unit testbench | | +++ | | |
| CPU-level counter checks in verify.cpp | | +++ | | |
| F1 assembly program | | +++ | | |
| F1 testbench | | +++ | | |
| F1 and PDF Vbuddy demonstrations | | + | +++ | |
| System-level verification | +++ | +++ | ++ | + |
| AMAT assembly workloads and testbench | +++ | | | |

### Project Management and Documentation

| Task | Alfred | Ojas | Pravallika | Ridhima |
| :--- | :---: | :---: | :---: | :---: |
| Repository setup and management | +++ | ++ | | |
| Task allocation and milestones | +++ | ++ | | |
| Technical specifications | +++ | ++ | | |
| Code review and PR integration | +++ | | | |
| Development coordination | +++ | ++ | | |
| Final integration | +++ | +++ | + | |
| Project README and contribution tables | ++ | | +++ | |

Each team member wrote their own personal statement.

The contribution indicators describe involvement in individual
tasks and are not numerical measures of overall workload.
