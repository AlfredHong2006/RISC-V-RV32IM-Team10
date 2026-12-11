# Extension - Multi-Word Cache Blocks

## Overview

The base L1 data cache holds one word (4 bytes) per block, so a program reading memory in order misses on every new word. This extension makes each block hold 4 adjacent words (16 bytes), so one miss brings in the neighbouring words too.

**Base cache:**

1. 512 sets × 2 ways, one word per way: `set = A[10:2]`, `tag = A[31:11]` (`rtl/cache_storage.sv`).

2. A miss asks L2 for that word only (`L2A = A`) and finishes the cycle L2 answers.

3. While waiting, `MemStall` freezes the whole pipeline (`rtl/hazard.sv`). A miss costs about 4 stall cycles.

4. Stores are write-through and write-allocate.

**Base CPU measurements:**

| Program | Cycles | L1 accesses | L1 misses | Hit rate | Stall cycles | Share of run time | 
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | 
| `5_pdf` | 203160 | 46600 | 3935 | 91.6% | 15712 | 7.7% | 
| `10_lfsr` | 5279 | 762 | 1 | 99.9% | 4 | 0.1% | 
| `8_byte_mem` | 31 | 9 | 2 | 77.8% | 8 | 25.8% | 
| `3_lbu_sb` | 16 | 4 | 1 | 75.0% | 4 | 25.0% | 

`5_pdf` is the one that matters: its misses are first-time reads, in order. The other programs are short, so their percentages come from one or two misses.

## Design

Capacity stays at 4 KB for a fair comparison: 128 sets × 2 ways × 16 bytes.

| Address bits | Field | 
| ----- | ----- | 
| `[1:0]` | Byte in word (handled in `memory.sv`) | 
| `[3:2]` | Word in block | 
| `[10:4]` | Set | 
| `[31:11]` | Tag (same 21 bits as before) | 

| Module | Job | 
| ----- | ----- | 
| `rtl/cache_line_storage.sv` | Per way: valid bit, 21-bit tag, 128-bit block. Per set: LRU bit. Same ports as `cache_storage`, but `WData`/`Data0`/`Data1` are 128 bits wide. L2 still uses `cache_storage`. | 
| `rtl/cache_ctrl.sv` | Hit check, word select, block fetch, store merge, victim choice, LRU update, `MemStall`. | 

**Hit:** the requested word is sliced out of the block and returned with no stall and no L2 request.

**Miss:** `MemStall` goes high and `WordNumber` steps 0 to 3, asking L2 for each word of the block in turn. Words 0 to 2 are held in `WordBuf`; when word 3 arrives, the whole block is written to the victim way (an empty way first, else the LRU way). The access then finishes next cycle as a hit, which updates the LRU bit.

**Store:** a store miss fetches the block first (write-allocate). On the hit, only the stored word in the block is replaced (`OldBlock`) and that word is written through to L2. `L2WE` stays low during the block fetch. Byte merging for `sb` stays in `memory.sv`.

## Results

Measured in a Verilator testbench that counts the cache's signals each cycle, on the base CPU and on this branch with the same programs:

* **Cycles:** from the end of reset until `a0` first shows the expected result.

* **Accesses:** loads and stores that complete (`Req && Ready`).

* **Misses:** accesses that start a stall (`MemStall` rising).

* **Stall cycles:** cycles with `MemStall` high.

**1-word vs 4-word blocks:**

| Program | Misses (1 word) | Misses (4 words) | Hit rate (1 word) | Hit rate (4 words) | Cycles (1 word) | Cycles (4 words) | 
| ----- | ----- | ----- | ----- | ----- | ----- | ----- | 
| `5_pdf` | 3935 | 984 | 91.6% | 97.9% | 203160 | 207096 | 
| `10_lfsr` | 1 | 1 | 99.9% | 99.9% | 5279 | 5295 | 
| `8_byte_mem` | 2 | 2 | 77.8% | 77.8% | 31 | 63 | 
| `3_lbu_sb` | 1 | 1 | 75.0% | 75.0% | 16 | 32 | 

**Block size on `5_pdf`** (4 KB kept by changing `SET_BITS` and `WORD_BITS` in `cache_ctrl`):

| Block size | Sets | Misses | Stall cycles | Cycles | 
| ----- | ----- | ----- | ----- | ----- | 
| 1 word (base) | 512 | 3935 | 15712 | 203160 | 
| 2 words | 256 | 1967 | 19642 | 207090 | 
| 4 words | 128 | 984 | 19648 | 207096 | 
| 8 words | 64 | 493 | 19672 | 207120 | 

**What this shows:**

* **4 times fewer misses on `5_pdf`:** 3935 → 984, with the same 4 KB of storage.

* **Hit rate up from 91.6% to 97.9%:** one miss now brings in the three neighbouring words, so the next three reads hit.

* **Misses fall in proportion to block size:** 3935 → 1967 → 984 → 493 for 1, 2, 4 and 8-word blocks, which shows the cache is exploiting spatial locality as designed.

* The short programs only touch one or two blocks, so their miss counts stay the same.

## Why it is useful

* **It cuts the miss rate**, which is the main measure of how well a cache works, by 4 times on the program that reads the most data.

* **It is parameterised.** Block size and set count are set by `WORD_BITS` and `SET_BITS`, so 1, 2, 4 and 8-word blocks were compared without changing any logic.

* **It is correct.** Whole-block fills, single-word store updates inside a block, write-through and LRU are all covered by 14 unit tests, and all 12 CPU programs still pass.

## Testing

* `tb/tests/cache_ctrl_tb.cpp`: 14 unit tests covering no-request behaviour, block refills and neighbour hits, loads never writing to L2, store misses, store hits with write-through, 2-way tag matching, and LRU replacement.

* `tb/tests/verify.cpp`: all 12 CPU programs still give the right answers.

## Limitations

* L2 and main memory still work one word at a time, so one miss costs about 20 cycles.

* The block is always fetched from word 0, even if a later word was requested.

* The access finishes one cycle after the last word arrives, because the word is read from L1 rather than passed straight through from L2.

* A store miss fetches the whole block first.