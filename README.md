## Individual Contributions

The following table summarises each team member's contributions throughout the development of the processor.

**Contribution key:**

- `+++` Principal contributor — primary design, implementation or ownership.
- `++` Substantial contributor — significant development, testing or integration.
- `+` Minor contributor — smaller modifications, debugging, review or assistance.
- Blank — no recorded direct contribution.

| Task                                              | Alfred | Ojas | Pravallika | Ridhima |
|:--------------------------------------------------|:------:|:----:|:----------:|:-------:|
| **Phase 1 — Single-Cycle Processor**              |        |      |            |         |
| Control unit                                      |  +++   |  +   |            |    +    |
| Sign extension                                    |  +++   |  +   |            |         |
| Program counter                                   |  +++   |      |            |         |
| Instruction memory                                |  +++   |  +   |            |         |
| ALU                                               |   +    |      |    +++     |         |
| Register file                                     |        |      |    +++     |         |
| Data memory                                       |        |  +   |    +++     |         |
| Lab 4 integration and verification                |   ++   |  +   |     +      |   +++   |
| Single-cycle datapath integration                 |  +++   |  ++  |     +      |         |
| Reference testbench setup                         |   +    | +++  |            |   ++    |
| **Phase 2 — Pipelined Processor**                 |        |      |            |         |
| Pipeline architecture and interface specification |  +++   |      |            |         |
| Pipelined control unit                            |  +++   |      |            |         |
| Fetch stage                                       |  +++   |      |            |         |
| Decode stage                                      |   +    |      |            |   +++   |
| Execute stage                                     |  +++   |      |            |         |
| Memory stage                                      |  +++   |      |            |         |
| Writeback stage                                   |  +++   |      |            |         |
| Fetch–Decode and Decode–Execute registers         |        |      |            |   +++   |
| Execute–Memory and Memory–Writeback registers     |        |      |    +++     |         |
| ALU modifications and LUI forwarding design       |   ++   |      |    +++     |         |
| Register-file timing modification                 |   ++   |      |    +++     |         |
| Hazard unit and forwarding logic                  |   ++   | +++  |            |         |
| Top-level pipeline integration                    |  +++   |      |            |         |
| Pipeline debugging and verification               |  +++   |  ++  |     ++     |    +    |
| **Phase 3 — Cache Hierarchy**                     |        |      |            |         |
| Cache architecture and specification              |  +++   |      |            |         |
| Shared cache storage                              |   ++   |      |    +++     |         |
| L1 cache controller                               |   +    | +++  |            |         |
| L2 cache controller                               |  +++   |      |            |         |
| Main memory and latency modelling                 |  +++   |      |            |         |
| Word writes and byte handling                     |  +++   |      |     +      |         |
| Pipeline register enable logic                    |   +    |      |            |   +++   |
| Pipeline freeze mechanism                         |  +++   |      |            |   ++    |
| Cache hierarchy integration                       |  +++   |  +   |     +      |         |
| Cache system debugging                            |  +++   |  +   |     +      |         |
| **Phase 4 — Extensions**                          |        |      |            |         |
| RV32M multiplication and division unit            |  +++   |      |            |         |
| RV32M pipeline integration                        |  +++   |      |            |         |
| Performance counters*                             |        | +++  |            |         |
| Branch prediction*                                |        | +++  |            |         |
| Additional memory instructions*                   |        |      |    +++     |         |
| **Testing and Verification**                      |        |      |            |         |
| Lab 4 unit testbenches                            |   +    |      |            |   +++   |
| Control unit testbench                            |        |      |            |   +++   |
| Execute stage testbench                           |  +++   |      |            |         |
| Hazard unit testbench                             |        | +++  |            |         |
| Data memory testbench                             |        |      |    +++     |         |
| Cache storage testbench                           |        |      |    +++     |         |
| L1 cache controller testbench                     |        | +++  |            |         |
| L2 cache controller testbench                     |  +++   |      |            |         |
| Main memory testbench                             |  +++   |      |            |         |
| RV32M unit testbench                              |  +++   |      |            |         |
| RV32M CPU integration test                        |  +++   |      |            |         |
| Additional assembly edge-case tests               |        | +++  |            |         |
| F1 assembly program and testbench                 |        | +++  |            |         |
| F1 and PDF Vbuddy demonstrations                  |        |  +   |    +++     |         |
| System-level verification                         |  +++   | +++  |     ++     |    +    |
| **Project Management and Documentation**          |        |      |            |         |
| Repository setup and management                   |  +++   |  +   |            |         |
| Task allocation and milestones                    |  +++   |  ++  |            |         |
| Technical documentation and specifications        |  +++   |  ++  |            |         |
| Code review and pull request integration          |  +++   |      |            |         |
| Development coordination                          |  +++   |  ++  |            |         |

*Developed on separate extension branches. Final integration and verification status are documented separately.*

Contribution indicators reflect involvement in individual tasks rather than numerical measures of overall workload.

### Individual Contribution and Reflection Statements

- [Alfred Hong](personal_statements/Alfred.md)
- [Ojas](personal_statements/Ojas.md)
- [Pravallika Chittapragada](personal_statements/Pravallika.md)
- [Ridhima Cheepala](personal_statements/Ridhima.md)