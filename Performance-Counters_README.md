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
| 1_addi_bne | | | | | | |
| 2_li_add | | | | | | |
| 3_lbu_sb | | | | | | |
| 4_jal_ret | | | | | | |
| 5_pdf | | | | | | |
| 6_muldiv | | | | | | |
| 6_x0_reg | | | | | | |
| 7_imm_edges | | | | | | |
| 8_byte_mem | | | | | | |
| 9_nested_call | | | | | | |
| 10_lfsr | | | | | | |
| f1 | | | | | | |

### Branches and cache

| Program | Branches | Taken | Taken rate | Mem accesses | Cache misses | Hit rate |
|---|---|---|---|---|---|---|
| 1_addi_bne | | | | | | |
| 2_li_add | | | | | | |
| 3_lbu_sb | | | | | | |
| 4_jal_ret | | | | | | |
| 5_pdf | | | | | | |
| 6_muldiv | | | | | | |
| 6_x0_reg | | | | | | |
| 7_imm_edges | | | | | | |
| 8_byte_mem | | | | | | |
| 9_nested_call | | | | | | |
| 10_lfsr | | | | | | |
| f1 | | | | | | |





