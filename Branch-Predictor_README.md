# Extension - Branch Predictor

## Overview

### The problem; control hazards in the pipeline
Right now, every time there is a branch or jump, 2 cycles are wasted - in F1 this is half of all the cycles; these results can be found in the Performance-Counters_README.md.

**The system right now:**
1. Fetch always guesses not taken - it always fetches PC + 4 and PC + 8 (in rtl/fetch.sv the only next choice for PC is  `PCNextF = PCSrcE ? PCTargetE : PCPlus4F`)
2. A branch is resolved in a later stage (execute), which means the next two instructions have no choice but to guess (in rtl/execute.sv, `PCSrcE = JumpE | (BranchE & CondE)`), and if `PCSrcE` is 1 the PC value (`PCTargetE`) is given by `PCE + ImmExtE` or `rst1 + imm`
3. This means that the next two instructions are already in the fetch and decode stages
4. If `PCSrcE` is 1, then rtl/hazard.sv sets `Flush = PCSrcE`. In top.sv this clears pipe_fd (`clr = Flush & !Freeze`) and pipe_de (`clr = Stall | Flush`)

We can define the *branch penalty* as 2 cycles in the base CPU; this system acts as a basic predictor which always predicts *not-taken*.

### Where the most cycles are lost
| Program | Cycles | Flushes | Cycles lost to flushes | Share of run time |
| --- | --- | --- | --- | --- |
| f1 | 3283 | 815 | 1630 | 49.6% |
| 1_addi_bne | 1277 | 254 | 508 | 39.8% |
| 10_lfsr | 5279 | 699 | 1398 | 26.5% |
| 5_pdf | 203160 | 15879 | 31758 | 15.6% |

This is mainly in pdf, where (from the values in the Performance-Counters readme) 15879 out of 15882 instructions are taken, so not-taken is the wrong gamble 99.98% of the time. load-use stalls also take time, so we should find a way later to tackle this if possible.
