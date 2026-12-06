.text
.globl main
# Edge case: writes to x0 must be ignored, reads of x0 always give 0
main:
    addi    zero, zero, 5       # try to write 5 into x0 (must be ignored)
    add     t1, zero, zero      # t1 = 0 + 0 = 0
    addi    a0, t1, 7           # a0 = 7 only if x0 stayed 0
    add     a0, a0, zero        # adding x0 must not change a0
finish:     # expected result is 7
    bne     a0, zero, finish
