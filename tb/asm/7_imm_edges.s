.text
.globl main
# Edge case: immediate extremes and sign extension
main:
    addi    t1, zero, 2047      # largest positive 12-bit immediate
    addi    t2, zero, -2048     # most negative 12-bit immediate
    add     t3, t1, t2          # 2047 + (-2048) = -1
    addi    t3, t3, 2           # -1 + 2 = 1
    li      t4, 0x12FFF         # lui+addi where addi is negative (lui rounds up)
    li      t5, -0x12FFF
    add     t4, t4, t5          # = 0
    add     a0, t3, t4          # a0 = 1
    li      t6, 0x7FFFFFFF      # largest positive int
    addi    t6, t6, 1           # overflows to 0x80000000
    li      s0, 0x80000000
    bne     t6, s0, fail        # overflow must wrap, not saturate
    addi    a0, a0, 41          # a0 = 42
finish:     # expected result is 42
    bne     a0, zero, finish
fail:
    addi    a0, zero, 1         # wrong answer -> a0 = 1
    j       finish
