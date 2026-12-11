.text
.globl main

main:
    li t1, -1           # t1 = -1
    li t2, 1            # t2 = 1

    # testing slt and u/i variations
    slt t3, t1, t2      # t3 = 1
    sltu t4, t1, t2     # t4 = 0
    add a0, t3, t4
    slti t5, t1, 3      # t5 = 1
    add a0, a0, t5
    sltiu t6, t2, -1    # t6 = 1
    add a0, a0, t6      # a0 = 3

    bne     a0, zero, finish    # enter finish state

finish:     # expected result is 3
    bne     a0, zero, finish     # loop forever
