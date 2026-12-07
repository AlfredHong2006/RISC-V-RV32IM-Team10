# Extension - Performance Counters

## Overview:

**Why build it?** 
At the moment, we can only say 'The pdf test passes', building a counter to check how many CPU cycles each instruction took, how many instructions it finished and where other cycles went. 

This gives us a way to profile the CPU and numbers to show that each extension actually helped; we will be using this to prove that the extensions my teammates and I build have helped, and will help show by how much.

**Key Measure: CPI**
CPI is cycles per instruction; in an ideal world, the 5-stage pipeline finishes 1 instruction per cycle, so CPI = 1 and anything above 1 is wasted on hazards (explained in the hazards part of the README).

From lectures: CPU time = instructions x CPI x clock period, so CPI is the term that is actually mostly changed by our hardware choices.

## Where the lost cycles go:
**Flush:**
The system only finds out that a branch has been taken after the execute instruction, by then our primitive prediction system has already fetched 2 wrong instructions. This costs 2 cycles. 

Jumps are always taken, so jal and jalr flush every time they are used; this is why I am building the branch-predictor extension.

**Load-use stall:**
lbu only gets its data in the memory stage; if the next instruction needs that register, it waits one cycle. 1 cycle is wasted.

**Cache freeze:**
On a L1 cache miss, L1 waits for L2 and then if not even in L2 then for main memory; so then the whole pipeline stops (MemStall->Freeze). It costs 1 cycle for every miss, so there is cycle wastage here too.

**Whole equation:**
cycles = instructions + 2(flushes) + stalls + freeze cycles + around 2 (pipeline filling up)

## What to count:
| Counter | Counts +1 when | Why |
|---|---|---|
| `cycles` | every clock | total time |
| `instret` | `(RegWriteE \| MemWriteE \| BranchE \| JumpE) & !Freeze` | a real instruction leaves Execute; bubbles have all control signals at 0 so they are never counted |
| `flushes` | `Flush & !Freeze` | taken branch/jump cleared 2 instructions |
| `loaduse_stalls` | `Stall & !Freeze` | bubble inserted for a load-use hazard |
| `freeze_cycles` | `MemStall` | pipeline stopped waiting for memory |
| `branches` | `(BranchE \| JumpE) & !Freeze` | branch or jump executed |
| `taken` | `PCSrcE & !Freeze` | branch/jump taken |
| `mem_accesses` | `MemReqM & !MemStall` | load/store finished |
| `cache_misses` | `MemStall & !MemStallPrev` | start of a miss (rising edge) |


The `branches` and `taken` signals are separate for the purposes of the predictor later, they will return the same value on the base CPU.

## Design:
This system will run using a `perf_counts.sv` module separate from the rest of the CPU. It will read only existing signals from `top.sv` and doesn't drive anything in the CPU so can't change how any program runs (only uses outputs into a separate module).

Each separate counter is a 32-bit register that resets to 0 and adds 1 every time it detects the desired event is true.

**Counting during a freeze:**
While the cache stalls, every pipeline register holds its value, so the same instruction stays in execute for several cycles. Without taking caution, one load that missed could count as several instructions and a branch as several flushes.

To stop this, every event except `cycles` and `freeze_cycles` is ANDed with !freeze. A cache miss is counted on the rising edge of MemStall, so a miss counts once however long it takes - this however needs one extra flip-flop `MemStallPrev`.

**Counting in execute:**
Instructions are counted in the execute stage because that is where branches are resolved and where the hazard signals already exist. A bubble has all its control signals at 0 (pipe_de clears them on clr), and every real instruction sets at least one of RegWrite, MemWrite, Branch or Jump. So no extra valid bit has to be passed down the pipeline.

**Reading the counters:**
The counters are output ports of top, so the testbench reads them the same way as a0.

## Testing
1. Unit test (perf_counters_tb.cpp): drives events into the module by hand and checks the counts. For example, a 3-cycle MemStall gives 1 miss and 3 freeze cycles, and a flush during a freeze is not counted.
2. Whole-CPU test (verify.cpp): every test program prints its counters, and the test checks that the equation above balances.
3. Cross-check: the cycle and flush counts match the numbers measured before this extension (e.g. 1_addi_bne: 1277 cycles, 254 flushes).

### Where the cycles go

| Program | Cycles | Instructions | CPI | Flushes (×2 cycles) | Load-use stalls | Freeze cycles |
|---|---|---|---|---|---|---|
| 1_addi_bne | 1277 | 767 | 1.66 | 254 | 0 | 0 |
| 2_li_add | 8 | 6 | 1.33 | 1 | 0 | 0 |
| 3_lbu_sb | 16 | 9 | 1.78 | 1 | 1 | 4 |
| 4_jal_ret | 29 | 13 | 2.23 | 8 | 0 | 0 |
| 5_pdf | 203160 | 124709 | 1.63 | 15879 | 30981 | 15712 |
| 6_muldiv | 12 | 10 | 1.20 | 1 | 0 | 0 |
| 6_x0_reg | 6 | 4 | 1.50 | 0 | 0 | 0 |
| 7_imm_edges | 19 | 17 | 1.12 | 1 | 0 | 0 |
| 8_byte_mem | 31 | 21 | 1.48 | 1 | 0 | 8 |
| 9_nested_call | 33 | 17 | 1.94 | 8 | 0 | 0 |
| 10_lfsr | 5279 | 3748 | 1.41 | 699 | 127 | 4 |
| f1 | 3283 | 1651 | 1.99 | 815 | 0 | 0 |

### Branches and cache

| Program | Branches | Taken | Taken rate | Mem accesses | L1 misses | L1 hit rate | L2 misses | L2 hit rate |
|---|---|---|---|---|---|---|---|---|
| 1_addi_bne | 254 | 254 | 100% | 0 | 0 | n/a | 0 | n/a |
| 2_li_add | 1 | 1 | 100% | 0 | 0 | n/a | 0 | n/a |
| 3_lbu_sb | 1 | 1 | 100% | 4 | 1 | 75.0% | 1 | 0% |
| 4_jal_ret | 8 | 8 | 100% | 0 | 0 | n/a | 0 | n/a |
| 5_pdf | 15882 | 15879 | 99.98% | 46600 | 3935 | 91.6% | 3921 | 0.4% |
| 6_muldiv | 1 | 1 | 100% | 0 | 0 | n/a | 0 | n/a |
| 6_x0_reg | 0 | 0 | n/a | 0 | 0 | n/a | 0 | n/a |
| 7_imm_edges | 2 | 1 | 50.0% | 0 | 0 | n/a | 0 | n/a |
| 8_byte_mem | 1 | 1 | 100% | 9 | 2 | 77.8% | 2 | 0% |
| 9_nested_call | 9 | 8 | 88.9% | 0 | 0 | n/a | 0 | n/a |
| 10_lfsr | 952 | 699 | 73.4% | 762 | 1 | 99.9% | 1 | 0% |
| f1 | 824 | 815 | 98.9% | 0 | 0 | n/a | 0 | n/a |

### What the base results on the pipelined CPU show:
Across the programs >70% of branches and jumps are taken (went through the execute stage and actually changed the PC). The current pipeline always fetches PC + 4, effectively predicting that the branch is not taken each time; this is hugely inefficient as we can see. Flushes cost 1630 out of 3283 cycles in F1, about half. The branch predictor is necessary.

pdf runs at a CPI 1.63, out of 203160 cycles about 31.8k are lost because of flushes, 31k to load-use stalls and about 15.7k to cache freezes. So a branch predictor by itself could save only about 16% of the run time on pdf. The main way to reduce these losses is by reordering the program, not really by hardware.

In the testing, L2 makes little difference to pdf, most misses in L1 also missed in L2. L2 would likely help if the program data set was bigger than 4KB (L1 cache) but less than 16KB (L2 cache).




