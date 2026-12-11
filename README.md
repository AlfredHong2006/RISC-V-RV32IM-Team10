# Extension 1: RV32M Multiplication and Division

## Summary of Contributions

| Contribution                                                                                | Files                                                                                     | Commits                                                                                                                                |
|---------------------------------------------------------------------------------------------|-------------------------------------------------------------------------------------------|----------------------------------------------------------------------------------------------------------------------------------------|
| Implementation of all eight RV32M instructions, including signedness and edge-case handling | `rtl/muldiv.sv`                                                                           | [feca881](https://github.com/AlfredHong2006/Team10/commit/feca881), [1f05e29](https://github.com/AlfredHong2006/Team10/commit/1f05e29) |
| RV32M control logic and pipeline integration                                                | `rtl/control.sv`, `rtl/decode_stage.sv`, `rtl/pipe_de.sv`, `rtl/execute.sv`, `rtl/top.sv` | [f788089](https://github.com/AlfredHong2006/Team10/commit/f788089)                                                                     |
| Standalone RV32M unit testing and debugging                                                 | `tb/tests/muldiv_tb.cpp`, `rtl/muldiv.sv`                                                 | [1f05e29](https://github.com/AlfredHong2006/Team10/commit/1f05e29)                                                                     |
| CPU-level RV32M integration testing                                                         | `tb/asm/6_muldiv.s`, `tb/tests/verify.cpp`                                                | [f788089](https://github.com/AlfredHong2006/Team10/commit/f788089)                                                                     |

## RV32M Arithmetic Unit

All eight RV32M instructions share the same R-type opcode (`0110011`) and `funct7` (`0000001`). Thus, `Funct3` is used to distinguish between the eight operations.

| Instruction | `funct3` | `SrcA`   | `SrcB`   | Result           |
|-------------|----------|----------|----------|------------------|
| MUL         | `000`    | Any      | Any      | `Product[31:0]`  |
| MULH        | `001`    | Signed   | Signed   | `Product[63:32]` |
| MULHSU      | `010`    | Signed   | Unsigned | `Product[63:32]` |
| MULHU       | `011`    | Unsigned | Unsigned | `Product[63:32]` |
| DIV         | `100`    | Signed   | Signed   | `SrcA / SrcB`    |
| DIVU        | `101`    | Unsigned | Unsigned | `SrcA / SrcB`    |
| REM         | `110`    | Signed   | Signed   | `SrcA % SrcB`    |
| REMU        | `111`    | Unsigned | Unsigned | `SrcA % SrcB`    |

As multiplication of two 32-bit operands can produce a 64-bit result, I used sign extension and zero extension to obtain the three different products:

```systemverilog
assign Result_SS = {{DATA_WIDTH{SrcA[DATA_WIDTH-1]}}, SrcA}*{{DATA_WIDTH{SrcB[DATA_WIDTH-1]}}, SrcB};
assign Result_SU = {{DATA_WIDTH{SrcA[DATA_WIDTH-1]}}, SrcA} * {{DATA_WIDTH{1'b0}},SrcB};
assign Result_UU = {{DATA_WIDTH{1'b0}},SrcA} * {{DATA_WIDTH{1'b0}},SrcB};
```

The lower 32 bits are independent of operand signedness, so `MUL` can reuse `Result_SS`.

For division and remainder, I referred to the [official RISC-V M-extension specification](https://docs.riscv.org/reference/isa/v20260120/unpriv/m-st-ext.html):

> The quotient of division by zero has all bits set, and the remainder of division by zero equals the dividend. Signed division overflow occurs only when the most-negative integer is divided by −1. The quotient of a signed division with overflow is equal to the dividend, and the remainder is zero. Unsigned division overflow cannot occur.

```systemverilog
assign SafeSrcB = (DivByZero || SignedOverflow) ? {{(DATA_WIDTH-1){1'b0}}, 1'b1}: SrcB; //pass B if safe
assign QuotientSigned = $signed(SrcA) / $signed (SafeSrcB); //$signed casts as two's-compliment
assign RemainderSigned = $signed(SrcA) % $signed(SafeSrcB);
```

`SafeSrcB` substitutes the divisor with 1 for signed division and remainder in either exceptional case, whilst the output logic returns the result specified by RISC-V.

Whilst combinational multiplication and division had simplified the  pipeline integration, the divider could potentially lengthen the critical path through Execute, which would reduce the maximum clock frequency. Instead, an iterative divider could both reduce hardware resource usage and shorten this path, only at the cost of additional execution cycles and pipeline-control logic. These trade-offs were not evaluated through synthesis.

## Pipeline Integration

A separate `MulDiv` control signal was implemented rather than expanding `ALUControl`.

Within the R-type opcode (`0110011`), RV32M instructions are identified by `funct7 = 7'b0000001`.

```systemverilog
if (instr[31:25] == 7'b0000001) begin //funct7: Multiply,Divide,REM
    MulDiv =        1;
    RegWrite=       1;
end
```

`MulDivD` is propagated through the D/E pipeline register to `MulDivE`, whilst accounting for reset, clear and freeze.

The forwarded operands are connected to `muldiv`, and a multiplexer was created to select between the ALU and RV32M results, allowing reuse of the existing forwarding and writeback paths without modifying the hazard unit.

```systemverilog
muldiv muldiv(
    .SrcA(SrcAE),
    .SrcB(SrcBE),
    .Funct3(Funct3E),
    .MulDivResult(MulDivResultE)
);

assign ALUResultE = MulDivE ? MulDivResultE : ALUOutE;
```


## Debugging and Verification

Initially, signed division and remainder operations incorrectly returned 1 and 0 respectively. `SafeSrcB`, `QuotientSigned` and `RemainderSigned` were not explicitly declared, resulting in implicit one-bit nets rather than 32-bit signals. This was resolved by explicitly declaring their widths:


```systemverilog
logic [DATA_WIDTH-1:0] SafeSrcB;
logic [DATA_WIDTH-1:0] QuotientSigned;
logic [DATA_WIDTH-1:0] RemainderSigned;
```

This was a recurrence of the implicit-net issue I encountered during Phase 1, which could have been prevented through stricter compilation checks.

All 10 standalone tests passed, covering all eight instructions, signed division by zero and signed overflow.

`6_muldiv.s` was written to test pipeline integration and forwarding.

```assembly
li t1, 2                #put 2 in t1
li t2, 3                #put 3 in t2
mul t3, t1, t2          #multiply 3*2 = 6
add a0, t3, t3          #a0 = t3*2 = 12, to test forwarding
```

The immediate use of `t3` by ADD tests whether the multiplication result is correctly forwarded. The subsequent division and remainder operations give an expected final value of 16 in `a0`.

Following integration, all 12 CPU tests passed, including `TestMulDiv`, the five original reference programs and the additional verification programs.

```text
[==========] 12 tests from 1 test suite ran. (2228 ms total)
[  PASSED  ] 12 tests.
```
