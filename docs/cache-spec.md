# Phase 3 — Data cache spec (Team10)
All decisions are by Alfred; spec text drafted with Claude, reviewed and edited by Alfred.

---

## 1. Decisions

| | L1 | L2 |
|---|---|---|
| Organisation | 2-way set associative (L9 S16) | 2-way set associative |
| Capacity / block | 4 KB, 1-word blocks | 16 KB, 1-word blocks |
| Sets | 512 | 2048 |
| Address split | tag `[31:11]` · set `[10:2]` · byte `[1:0]` | tag `[31:13]` · set `[12:2]` · byte `[1:0]` |
| Per way / per set | V + 21-bit tag + 32-bit data; 1 U bit per set | V + 19-bit tag + 32-bit data; 1 U bit per set |
| Extra cycles on a hit | 0 | `N_L2` = 2 **(confirm)** |

Main memory: `N_MEM` = 10 extra cycles **(confirm)**, provided by a latency wrapper around `datamem`.

- **Hit** = V && tag match per way (L9 S13, S16).
- **Replacement:** true LRU, updated on hits and fills. U points to the LRU way (L9 S21). On a miss, fill an empty way first, otherwise way U.
- **Write-through** (L9 S23): every `sb` writes L1, L2 and `datamem`.
- **Store miss:** allocate, with the new byte merged into the word.
- **Stores don't stall**; only fetching a word from L2 or memory stalls.
- **Non-inclusive:** L2 evicting a line does not affect L1.
- **Byte path** in `memory.sv`; the caches store whole words.
- **Reset:** synchronous `rst` clears all V and U bits.

---

## 2. Pipeline freeze (L8 S11–12)

On a miss, `memory.sv` raises `MemStall`, which goes into `hazard.sv`. The whole pipeline freezes (PC, FD, DE, EM, MW) until the data arrives.
- `pipe_de`, `pipe_em` and `pipe_mw` get an `en` port.
- `clr` is blocked while frozen (clr beats en), so the instruction in E isn't lost.

---

## 3. Modules

| File | Owner | Job |
|---|---|---|
| `cache_storage.sv` | Pravi | V / tag / data for 2 ways + U per set; async read by set, sync write; size as a parameter so L2 reuses it |
| `cache_ctrl.sv` | Ojas | Hit, way select, victim, LRU update, `MemStall` |
| `hazard.sv` | Ojas | `MemStall` in → freeze out |
| `l2_cache.sv` + `datamem` latency wrapper | Alfred | L2 with `N_L2`; wrapper with `N_MEM` |
| `memory.sv` | Alfred | Connects L1, L2 and the wrapper; byte select for `lbu`, byte merge for `sb` |
| `en` on `pipe_de/em/mw` | Ridhima / Pravi **(confirm)** | Freeze support |
| Performance counters | Ridhima | L1/L2 hits and misses, cycles, stall cycles |


## module - cache_storage
SET_BITS = 9 (4kb so 4096/4 = 1024 blcoks / 2 = 512 sets) for Level 1.
SET_BITS = 11 (16kb -> by same logic 2048 sets)

TAG_BITS = 30 - SET_BITS (21 for L1 and 19 for L2)
V0, V1 for V value way (V0 = Way0)
Tag0, Tag1 for Way0/1
U (either 0/1) - LRU is (0 = way 0, 1 = way 1)

Way (0/1) which way to write when WE =1 -> Controller chooses this. 
Set
clk, rst, Data0, Data1, WE, WTag, WData, UNext, UWE (write enable)



Each issue: branch off `Cache`, PR base `Cache`, unit tests required. The exact port lists get agreed in each PR.