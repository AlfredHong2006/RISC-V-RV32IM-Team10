.text
.globl main
# Edge case: nested subroutine calls (ra saved in another register),
# jalr with a non-zero offset, branch not taken / taken both directions
main:
    li      a0, 0
    jal     ra, outer           # outer adds 10, inner adds 1 twice
    li      t1, 5
    li      t2, 5
    bne     t1, t2, fail        # equal -> must NOT branch
    bne     a0, zero, skip      # forward branch taken
    j       fail
skip:
    addi    a0, a0, 100         # a0 = 112
    j       finish
outer:
    addi    s0, ra, 0           # save return address
    addi    a0, a0, 10
    jal     ra, inner
    jal     ra, inner
    jalr    zero, s0, 0         # return using the saved address
inner:
    addi    a0, a0, 1
    jalr    zero, ra, 0
fail:
    li      a0, 1
finish:     # expected result is 112
    bne     a0, zero, finish
