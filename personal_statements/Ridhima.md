# Ridhima Cheepala: Individual Contributions and Reflection

## Table of Contents

1. [Introduction](#1-introduction)
2. [Phase 1: Lab 4 & Single-Cycle Processor](#2-phase-1-lab-4--single-cycle-processor)
   - [2.0 Summary of Contributions](#20-summary-of-contributions)
   - [2.1 Unit Testbenches](#21-unit-testbenches)
3. [Phase 2: Pipelined Processor](#3-phase-2-pipelined-processor)
   - [3.0 Summary of Contributions](#30-summary-of-contributions)
   - [3.1 Pipelined Control Unit Testbench](#31-pipelined-control-unit-testbench)
   - [3.2 Decode Stage](#32-decode-stage)
   - [3.3 FD and DE Pipeline Registers](#33-fd-and-de-pipeline-registers)
4. [Phase 3: Cache Hierarchy](#4-phase-3-cache-hierarchy)
   - [4.0 Summary of Contributions](#40-summary-of-contributions)
   - [4.1 Pipeline Enable Ports](#41-pipeline-enable-ports)
5. [Phase 4: Extension — Multi-Word Cache Blocks](#5-phase-4-extension--multi-word-cache-blocks)
   - [5.0 Summary of Contributions](#50-summary-of-contributions)
   - [5.1 Design](#51-design)
   - [5.2 Results](#52-results)
   - [5.3 Verification](#53-verification)
6. [Personal Reflection](#6-personal-reflection)

---

## 1. Introduction

My original role (Role 4) was testbench design and verification of the processor using GTKWave and Vbuddy. As the project moved to a pipeline and a cache hierarchy, I also built the Decode stage, the FD and DE pipeline registers, and the enable ports used to freeze the pipeline on a cache miss. In Phase 4 I designed and implemented the multi-word cache blocks extension for the L1 data cache.

This report documents my individual contributions, verification work, pipeline and cache design details, issue tracking, and reflections across the RISC-V CPU project.

---

## 2. Phase 1: Lab 4 & Single-Cycle Processor

### 2.0 Summary of Contributions

| Contribution | Branch | Files | Commits |
| :--- | :--- | :--- | :--- |
| Lab 4 unit testbenches, verification and top-level integration (#5) | `Lab4` | `tb/tests/alu_tb.cpp`, `control_tb.cpp`, `regfile_tb.cpp`, `signext_tb.cpp`, `rtl/top.sv` | `5fe7b4d` |
| Final Lab 4 ALU, control unit and top level | `Lab4` | `rtl/alu.sv`, `rtl/control.sv`, `rtl/top.sv` | `30a836e` |
| Test scripts for the reference testbench (with Ojas) | `Single-cycle` | `tb/assemble.sh`, `tb/doit.sh` | `b93b221` |

### 2.1 Unit Testbenches

I finalised the Lab 4 ALU, control unit, and top-level integration (`30a836e`), integrated them, and constructed an isolated GoogleTest testbench suite for each individual module (`5fe7b4d`). Verifying each sub-block in complete isolation prior to full-datapath assembly was essential: it allowed us to diagnose subtle bugs in arithmetic operations, branch equality flag evaluation (`Zero`), control decode signal mapping, register write-enable/read coherence, and I-type immediate sign extension without having to trace through multi-cycle or multi-module feedback paths.

To streamline simulation across the team, I also worked on automated test scripting (`b93b221`). The `assemble.sh` script assembled raw RISC-V assembly test routines into memory-image hex files, while `doit.sh` drove the end-to-end Verilator compilation and test execution, ensuring reproducible and rapid validation across different development environments.

| Testbench | Tests | What it checks |
| :--- | :--- | :--- |
| `alu_tb.cpp` | 2 | Addition; the equality (`Zero`) flag used by `bne` |
| `control_tb.cpp` | 1 | Control signals for `addi` |
| `regfile_tb.cpp` | 1 | A write followed by a read of the same register |
| `signext_tb.cpp` | 1 | I-type immediate sign extension |

All four still build and pass.

---

## 3. Phase 2: Pipelined Processor

### 3.0 Summary of Contributions

| Contribution | Branch | Files | Commits |
| :--- | :--- | :--- | :--- |
| Pipelined control unit testbench (#25) | `pipeline-control-tb` | `tb/tests/control_tb.cpp` | `35e32fa` |
| Decode stage (#41) | `pipeline-decode-stage` | `rtl/decode_stage.sv` | `23af009` |
| FD and DE pipeline registers (#28) | `pipeline-registers` | `rtl/pipe_fd.sv`, `rtl/pipe_de.sv` | `d462197`, `a4a1388` |

### 3.1 Pipelined Control Unit Testbench

When transitioning to the pipelined microarchitecture, branch target calculation and branch comparison were relocated from Decode to Execute. Consequently, the ALU `Zero` input was decoupled from the main control unit, as branch decision logic is resolved directly in the Execute stage rather than determining next-PC selection combinatorially in Decode. The control unit was therefore refactored to focus purely on generating stage-appropriate control bundles.

To verify this refactored block, I expanded the unit testbench from a single baseline test to 9 distinct test cases: one dedicated test for each of the 8 supported instructions (`addi`, `add`, `lui`, `bne`, `lbu`, `sb`, `jal`, `jalr`), and a critical negative test evaluating an invalid opcode (`0xFFFFFFFF`). The negative test ensured that illegal or unsupported instruction words behave as safe NOPs without inadvertently setting architectural write flags (`RegWrite` or `MemWrite`) or triggering spurious branches or jumps. All 9 tests pass cleanly.

### 3.2 Decode Stage

`decode_stage.sv` establishes a modular boundary around the three primary components comprising the Decode stage: the main control unit, the dual-port register file, and the sign-extension block. The module receives the raw instruction word from the Fetch-Decode (FD) register and extracts the operand indices and metadata by bit-slicing: `rs1` (bits `19:15`) and `rs2` (bits `24:20`) for asynchronous register reading, `rd` (bits `11:7`) for downstream forwarding and writeback destination tracking, and `funct3` along with opcode fields to drive control signal generation. The resulting source operands, sign-extended immediate, and control vectors are bundled and routed directly to the Decode-Execute (DE) register.

The register file write port closes the feedback loop from the end of the datapath, accepting `RegWriteW`, the destination register address `RdW`, and the writeback value `ResultW` from the Writeback stage.

Internally, I implemented the module interface using descriptive `snake_case` port names (such as `rd1_out`, `rd2_out`, and `imm_ext`). To integrate cleanly with the team's Harris & Harris naming conventions, top-level port mappings in `top.sv` translated these to stage-suffixed signals (such as `RD1D`, `RD2D`, and `ImmExtD`). Alfred subsequently standardised and unified several of these port definitions during system-wide integration (`990c93a`).

### 3.3 FD and DE Pipeline Registers

| Register | Stall | Flush |
| :--- | :--- | :--- |
| `FD` | `en = 0` holds the instruction in Decode during a load-use stall | `clr` clears it when a branch or jump is taken |
| `DE` | Not held, because Decode's instruction must not run twice | `clr` inserts a bubble on a load-use stall or a branch/jump flush |

The operational contrast between `pipe_fd` and `pipe_de` reflects the fundamental asymmetry of pipeline hazard resolution. When a load-use hazard is detected, the dependent instruction currently residing in Decode cannot advance until the memory data has returned. Thus, `pipe_fd` is stalled by deasserting its enable (`en = 0`), preventing it from latching new instructions from Fetch and preserving the Decode stage state. Conversely, `pipe_de` cannot hold its current contents—doing so would re-execute the dependent instruction in Execute twice. Instead, `pipe_de` must synchronously clear (`clr = 1`), injecting an all-zero control bubble into Execute while the load completes. On control hazards (taken branches or jumps), both `pipe_fd` and `pipe_de` are flushed via `clr` to discard mispredicted speculative instructions.

I initially authored both registers (`d462197`) and converted them to synchronous clock-edge resets (`a4a1388`) to maintain clocking consistency with the rest of the processor. In the initial revision of `pipe_de`, asynchronous clear and reset conditions were combined under a single branch (`if (rst || clr)`). As described in Section 4.1, separating clear from reset and gating clear with the enable condition became strictly necessary when adding memory stall freeze logic.

---

## 4. Phase 3: Cache Hierarchy

### 4.0 Summary of Contributions

| Contribution | Branch | Files | Commits |
| :--- | :--- | :--- | :--- |
| `en` ports on DE, EM and MW registers (#68) | `cache-enport` | `rtl/pipe_de.sv`, `rtl/pipe_em.sv`, `rtl/pipe_mw.sv` | `f0c2529` |

### 4.1 Pipeline Enable Ports

When an L1 data cache miss occurs in the Memory stage, the cache controller cannot serve the requested word immediately and asserts `MemStall`. In response, the hazard detection unit asserts a global `Freeze` line. Unlike a single-stage load-use stall that only delays Fetch and Decode, a memory stall requires freezing the entire pipeline in place so that the architectural and execution states remain perfectly stationary while L2 or main memory is queried. I added clock enable (`en`) inputs to `pipe_de`, `pipe_em`, and `pipe_mw` (`f0c2529`), wired to `en = !Freeze`. When frozen (`en = 0`), all registers inhibit state updates across clock edges until data returns and `Freeze` drops.

A subtle but critical priority condition arose in `pipe_de`: `en` must be evaluated before `clr`. If a load-use hazard or a branch flush condition coincided with an active cache-miss freeze, an unprioritised `clr` would evaluate and flush the DE register, destroying the instruction waiting in Execute while memory was stalled. By ensuring that `clr` is only sampled when `en = 1`, the frozen pipeline holds its state immutably until memory servicing completes. Alfred hooked up these enable lines to the hazard unit's `Freeze` output in `top.sv` during full cache integration.

---

## 5. Phase 4: Extension — Multi-Word Cache Blocks

Full write-up: [`Cache-Blocks_README.md`](https://github.com/AlfredHong2006/Team10/blob/Extensions-Cache-Blocks/Cache-Blocks_README.md)

### 5.0 Summary of Contributions

| Contribution | Branch | Files | Commits |
| :--- | :--- | :--- | :--- |
| 4-word block storage | `Cache-Blocks` | `rtl/cache_line_storage.sv` | `605d10f` |
| L1 controller: block fetch, word select, store merge | `Cache-Blocks` | `rtl/cache_ctrl.sv` | `ba1c7ea` |
| 14 unit tests | `Cache-Blocks` | `tb/tests/cache_ctrl_tb.cpp` | `8d093b4` |
| Block-size measurements and README | `Cache-Blocks` | `docs/extensions/Cache-Blocks_README.md` | `67490de` |

### 5.1 Design

The baseline L1 data cache operated with 1-word (4-byte) blocks across 512 sets with 2 ways, yielding a 4 KB total capacity. While functionally sound, a single-word block misses out entirely on spatial locality. I restructured the cache line architecture to hold 4 contiguous 32-bit words (16 bytes per block) while maintaining the 2-way set-associative arrangement and 4 KB total capacity. To keep total storage unchanged, the set count was reduced by a factor of 4 from 512 to 128 sets.

Under this partitioning, address bits `[3:2]` act as the word offset selecting which of the 4 words within the line is addressed by the CPU, bits `[10:4]` index one of the 128 sets, and bits `[31:11]` form the 21-bit tag matching against the stored tags in both ways.

| Address bits | Field |
| :--- | :--- |
| `[1:0]` | Byte in word |
| `[3:2]` | Word in block |
| `[10:4]` | Set |
| `[31:11]` | Tag |

1. On a cache read miss, the controller enters a multi-cycle block refill state machine where an internal counter, `WordNumber`, iterates from `0` through `3`, requesting each sequential 32-bit word from the L2 memory bus.
2. Once the final word of the 16-byte burst is received, the assembled 4-word block is written into the selected victim way (chosen via LRU replacement), its tag and valid bit are updated, and the original processor access re-evaluates as an immediate hit on the subsequent cycle.
3. For store operations under our write-through policy, a hit modifies only the targeted word within the line storage while synchronously writing the modified word through to L2, preserving coherency without corrupting adjacent block words.
4. The storage and controller modules were designed parametrically around `WORD_BITS` and `SET_BITS`, allowing 2-word, 4-word, and 8-word configurations to be synthesized and benchmarked without rewriting the core control FSM.

### 5.2 Results

| Block size | Sets | `5_pdf` misses | Hit rate |
| :--- | :--- | :--- | :--- |
| 1 word (base) | 512 | 3935 | 91.6% |
| 2 words | 256 | 1967 | 95.8% |
| 4 words | 128 | 984 | 97.9% |
| 8 words | 64 | 493 | 98.9% |

The benchmark results on the memory-intensive `5_pdf` test program demonstrate the direct benefits of spatial locality. Because array scans and instruction streams access sequential memory words, bringing 4 words on an initial miss prevents misses on the subsequent 3 word accesses. As block size doubles from 1 word to 2, 4, and 8 words, total misses halve almost perfectly from 3935 down to 1967, 984, and 493. With the 4-word block design, the L1 hit rate improves significantly from 91.6% to 97.9%, drastically cutting the cycles spent in pipeline freeze stalls.

### 5.3 Verification

- `cache_ctrl_tb.cpp`: 14 targeted GoogleTest unit tests verifying the multi-word controller FSM in isolation, covering multi-cycle burst refills, spatial locality neighbour hits within an allocated block, store hits with word merging, store misses with write-through propagation, 2-way associative tag matching, and accurate LRU way eviction.
- `verify.cpp`: Full-system integration regression ensuring that all 12 reference CPU assembly and C test programs compile and pass bit-accurately with the multi-word cache hierarchy integrated into the datapath.

---

## 6. Personal Reflection

Coming into this project, I had barely any prior experience with Git and found the workflow quite daunting at first. Through the course of the project, I learned how to use it to collaborate effectively, navigating branching, commits, and pull requests so that I could develop and verify my work on dedicated feature branches without breaking main or interfering with the rest of the team.

Working across interdependent stages also highlighted how critical clear, timely communication is. Whenever a module or task directly depended on another person's interface or timing assumptions, such as port naming conventions in the Decode stage or coordinating enable and stall semantics with the hazard unit, small misunderstandings could easily arise. Active alignment on signal definitions early on proved essential to preventing integration difficulty later.

Looking back, I wish I had taken on more top-level and integration work alongside module-level implementation and testing. While building self-contained components like the Decode stage, pipeline registers, and the multi-word cache extension gave me deep insight into those specific blocks, taking greater ownership of the top-level wiring would have helped me better understand how the full processor fits and interacts overall.