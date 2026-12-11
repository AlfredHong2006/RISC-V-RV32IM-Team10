## Team Members and Individual Statements

| **Name** | **CID** | **Individual Statement** |
|---|---|---|
| Alfred Hong | 02689889 | [Alfred's Statement](personal_statements/Alfred.md) |
| Ojas | TBC | [Ojas's Statement](personal_statements/Ojas.md) |
| Pravallika Chittapragada | TBC | [Pravallika's Statement](personal_statements/Pravallika.md) |
| Ridhima Cheepala | TBC | [Ridhima's Statement](personal_statements/Ridhima.md) |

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
| RV32I branch decode | | +++ | | |
| Signed and unsigned branch comparison in ALU | | +++ | | |
| Branch instruction assembly test and CPU test | | +++ | | |
| Multi word cache blocks | | | | +++ |


*Work developed on separate extension branches. Final integration and verification status must be confirmed separately.*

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

The contribution indicators describe involvement in individual
tasks and are not numerical measures of overall workload.
