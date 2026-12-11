# Extension 2: AMAT Experiment

## Why do we need the AMAT experiment?

Previous tests established the functional correctness of the cache hierarchy, but did not directly quantify memory-access latency.

Using performance counters from Ojas, we implemented three workloads to investigate both conflict misses and temporal locality, and their effects on AMAT (Average Memory Access Time).

## How does it work?

Three assembly programs were created, each performing a series of nine `LBU` instructions, with memory addresses chosen to generate different cache behaviours whilst keeping the number of memory accesses constant.

After the ninth load, `a0` is set to 1 to indicate completion. The testbench runs each program and compares the measured counter values against the expected values.

| Counter | What it measures |
|---|---|
| `mem_accesses` | Completed memory accesses |
| `cache_misses` | L1 misses |
| `l2_misses` | Misses in both caches |
| `freeze_cycles` | Cycles spent waiting for memory |

AMAT is calculated using the following formula:

$$
AMAT = 1 + \frac{N_{freeze}}{N_{accesses}}
$$

```cpp
return 1.0 + static_cast<double>(top->freeze_cycles)
           / top->mem_accesses;
```

## Theoretical Model

| Access outcome | Additional cycles | Total cycles |
|---|---:|---:|
| L1 hit | 0 | 1 |
| L1 miss, L2 hit | 2 | 3 |
| L1 and L2 miss | 4 | 5 |

*The latencies are non-cumulative, as an L2 miss does not incur the two-cycle delay associated with an L2 hit before accessing main memory. Instead, the request is forwarded to main memory, incurring a four-cycle delay.*

## Experimental Design

| Property | L1 | L2 |
|---|---:|---:|
| Capacity | 4 KB | 16 KB |
| Associativity | 2-way | 2-way |
| Block size | 4 bytes | 4 bytes |
| Number of sets | 512 | 2048 |

$$
\text{Set Index} = \left\lfloor\frac{Address}{4}\right\rfloor \bmod N_{sets}
$$

Each block contains four bytes, thus the set mapping repeats every:

- L1: 512 × 4 = 2048 bytes (`0x800`)
- L2: 2048 × 4 = 8192 bytes (`0x2000`)

As `0x2000` is four times `0x800`, the L2 set index repeats every fourth increment of the L1 mapping interval.

| Address | L1 set | L2 set |
|---|---:|---:|
| `0x10000` | 0 | 0 |
| `0x10800` | 0 | 512 |
| `0x11000` | 0 | 1024 |
| `0x11800` | 0 | 1536 |
| `0x12000` | 0 | 0 |

Using this, we can deliberately generate conflict misses in either L1 or both caches by changing the memory addresses.

### Workloads

| Workload | Addresses | Pattern |
|---|---|---|
| Temporal locality | `0x10000` | AAAAAAAAA |
| L1 conflict | `0x10000`, `0x10800`, `0x11000` | ABCABCABC |
| L1 and L2 conflict | `0x10000`, `0x12000`, `0x14000` | ABCABCABC |

*Temporal locality: One compulsory miss in both caches, followed by eight L1 hits.*

*L1 conflict: Three words compete for two ways in the same L1 set, causing continuous L1 misses. However, the addresses map to different L2 sets, allowing all three words to remain in L2.*

*L1 and L2 conflict: The addresses map to the same set in both caches. As there are only two ways in each set, neither cache can retain all three words, causing continuous misses.*

### Expected Freeze Cycles

**Temporal locality:** One main-memory access and eight L1 hits.

1 × 4 = 4 freeze cycles.

**L1 conflict:** Three main-memory accesses and six L2 hits.

3 × 4 + 6 × 2 = 24 freeze cycles.

**L1 and L2 conflict:** All nine accesses miss both caches.

9 × 4 = 36 freeze cycles.

## Experimental Results

| Measurement | Temporal locality | L1 conflict | L1 and L2 conflict |
|---|---:|---:|---:|
| Memory accesses | 9 | 9 | 9 |
| L1 hits | 8 | 0 | 0 |
| L1 misses | 1 | 9 | 9 |
| L2 hits | 0 | 6 | 0 |
| L2 misses | 1 | 3 | 9 |
| Freeze cycles | 4 | 24 | 36 |
| Predicted AMAT | 1.444 | 3.667 | 5.000 |
| Measured AMAT | 1.444 | 3.667 | 5.000 |
| Test result | PASS | PASS | PASS |

![Predicted vs Measured AMAT](images/AMAT_Results.png)

![Cache Access Distribution](images/AMAT_Cache_Distribution.png)

## Evaluation

All three tests passed, with the AMAT/Performance counter values matching our predictions.

Temporal locality resulted in a 71.1% reduction in comparison with continuous misses in both caches.

Despite both conflict workloads having a 100% L1 miss rate, the six L2 hits reduced AMAT by 26.7%, which is demonstrative of the benefit of the L2 cache.

## Relevant Files

- [Temporal locality](tb/asm/amat_temporal.s)
- [L1 conflict](tb/asm/amat_l1_conflict.s)
- [L1 and L2 conflict](tb/asm/amat_l2_conflict.s)
- [AMAT Testbench](tb/tests/top-amat_tb.cpp)
- [Simulation Results](tb/amat_results.txt)


