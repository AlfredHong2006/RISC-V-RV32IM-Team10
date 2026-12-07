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




