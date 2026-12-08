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

## Background
**2-bit counter:**
Lecture 11 introduces a *1-bit* history which suggests taking a branch if it was taken last time. On a simple loop, this *1-bit* approach mispredicts twice each run. If we expand this to a *2-bit* counter, it now needs two wrong outcomes in a row before it changes its prediction.

| Counter | State | Predicts | If taken | If not taken |
|---|---|---|---|---|
| 11 | Strongly taken | Taken | 11 | 10 |
| 10 | Weakly taken | Taken | 11 | 01 |
| 01 | Weakly not taken | Not taken | 10 | 00 |
| 00 | Strongly not taken | Not taken | 01 | 00 |

The counter also now drops or increases by a level each time, and cannot go straight from 11 to 00 flipping the outcome directly, which was an issue with the *1-bit* history.

**Branch target buffer:**
In fetch, the instruction hasn't been decoded yet, so the CPU doesn't know whether it's a branch or where it goes. Lecture 11 introduces the BTB as a table of branch instructions storing the destination address and what happened most recently. The BTB I implement here is just that, but the history just widened to a *2-bit* counter like shown above.

It is organised is explained in the design stage.

**Return-address stack:**
Lecture 11 covers `jal` and `jalr`, and shows that `jalr x0, 0(ra)` is `ret`. We are not shown however, how to predict returns. These are a problem for a BTB; in the f1.s file which I wrote, the `delay` subroutine is called from 3 places, so its `ret` goes back to a different address each time; whereas the BTB can only hold one target.

Consequently, we also need a return-address stack (RAS) to predict where each return goes. It works like the program's call stack, last in, first out: each call pushes its return address (PC+4), and each return pops the most recent one.

**Misprediction:**
There are two kinds of misprediction from this branch-predictor:
- *Direction:* predicted taken but not taken
- *Target:* predicted taken and taken, but to a different address

Both are caught in the execute stage and fixed with the same 2-cycle flush from the original system, so a misprediction can't give a wrong result.

## Design
### Overview:
The design shows how a branch would be interpreted in the pipeline in the order the hardware handles it:
1. Store what we know about each branch (the BTB entry)
2. Find the entry for the instruction being fetched (BTB lookup)
3. Predict the next PC in fetch
4. Carry the prediction down the pipeline with the instruction
5. Check the prediction in execute
6. Recover when the prediction was wrong
7. Add to the BTB with the real outcome
8. Predict returns with the return-address stack

| Module | Job |
|---|---|
| `rtl/btb.sv` | Remembers each taken branch or jump: its target, its 2-bit counter and its type |
| `rtl/ras.sv` | Remembers return addresses for `ret` |
| `rtl/branch_predictor.sv` | Combines BTB and RAS into one prediction in Fetch; checks it in Execute; trains both |
| `fetch.sv`, `pipe_fd.sv`, `pipe_de.sv`, `hazard.sv`, `top.sv` | Uses the prediction, carries it down the pipe, flushes on a mispredict |

Block diagram here...

### Branch target buffer:
*Purpose:* Given only the PC in fetch we have to say whether this instruction is a known branch or jump, which way to guess, and where it goes.

| Field | Width | Meaning |
|---|---|---|
| `valid` | 1 | The entry holds a real branch. Cleared on reset |
| `tag` | 26 (`PC[31:6]`) | Which instruction the entry belongs to |
| `target` | 32 | Where the branch or jump went the last time it was taken |
| `ctr` | 2 | 2-bit saturating counter (section 3.1). `ctr[1]` is the guess |
| `type` | 2 | 00 branch, 01 jump, 10 call, 11 return |

This buffer will have 16 entries (starting choice, will be changed based off what performance counter says later). This is because our test programs have less than 20 branch and jump sites and a branch only needs one entry, so 16 entries should be able to hold every taken branch at once.

*Tests to fill in later to check:*
| BTB entries | `IDX_BITS` | f1 flushes | pdf flushes | 10_lfsr flushes |
|---|---|---|---|---|
| 8  | 3 | | | |
| 16 | 4 | | | |
| 32 | 5 | | | |
| 64 | 6 | | | |

**Lookup in fetch: splitting the PC**
The lookup works like the direct-mapped cache; the PC is split into 3 fields.
- Bits[\1:0] aren't used, this is because each RV32I instruction is 4 bytes, and starts at a multiple of 4, so these bits are always 00
- Bits [\5:2] are the index (16 entries need 4 bits), these are the lowest bits that change from one instruction to the next
- Bits [\31:6] are the tag; this helps identify the specific instruction (index + tag give one instruction)

**What a hit does:**
Entries are only created for branches and jumps that were taken, so a hit tells fetch before the instruction is decoded that; this is a branch or jump, which way to guess (`ctr[1]`) and where it goes. A miss means that the CPU fetches PC + 4 like before, which is usually correct for branches that haven't been taken before.

The lookup is combinational, like `insmem`, so the result is ready in the same cycle.

**Updating in execute: training**
The BTB has a second read port at PCE, so execute has to option to ask whether this branch was already in the table. It's updated once per branch or jump.

| Case | Condition | Action |
|---|---|---|
| Already in BTB | `UpdEnE` and `UpdHitE` | Counter +1 if taken, −1 if not, saturating at 11 and 00. If taken, rewrite target and type |
| Not in BTB, taken | `UpdEnE` and `TakenE` | Create the entry: valid = 1, tag, target, counter = `10`, type |
| Not in BTB, not taken | — | Nothing. A miss already predicts not taken |

**Ports:**
| Port | Dir | Width | Meaning |
|---|---|---|---|
| `clk`, `rst` | in | 1 | Clock and synchronous reset |
| `PCF` | in | 32 | PC being fetched |
| `HitF`, `TargetF`, `CtrF`, `TypeF` | out | 1, 32, 2, 2 | Lookup result |
| `UpdEnE` | in | 1 | A branch or jump is in Execute and not frozen |
| `PCE` | in | 32 | Its PC |
| `TakenE` | in | 1 | `PCSrcE` |
| `TargetE` | in | 32 | `PCTargetE` |
| `TypeE` | in | 2 | Its type (decided in 4.4) |

