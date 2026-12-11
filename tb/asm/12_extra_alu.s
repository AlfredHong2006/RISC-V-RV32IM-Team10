.text
.globl main

main:
    li t1, 5            # t1 = 5
    li t2, 7            # t2 = 7

    # test 1: sub
    li a0, 1
    sub t3, t1, t2      # t3 = -2 = 0xFFFFFFFE
    li t4, -2
    bne t3, t4, finish

    li t1, 0xF0
    li t2, 0x3C

    # test 2: and
    li a0, 2
    and t3, t1, t2      # t3 = 0x30
    li t4, 0x30
    bne t3, t4, finish

    # test 3: andi
    li a0, 3
    andi t3, t1, 0x3C    # t3 = 0x30
    li t4, 0x30
    bne t3, t4, finish

    # test 4: or
    li a0, 4
    or t3, t1, t2        # t3 = 0xFC
    li t4, 0xFC
    bne t3, t4, finish

    # test 5: ori
    li a0, 5
    ori t3, t1, 0x3C     # t3 = 0xFC
    li t4, 0xFC
    bne t3, t4, finish

    # test 6: xor
    li a0, 6
    xor t3, t1, t2       # t3 = 0xCC
    li t4, 0xCC
    bne t3, t4, finish

    # test 7: xori
    li a0, 7
    xori t3, t1, 0x3C    # t3 = 0xCC
    li t4, 0xCC
    bne t3, t4, finish

    li a0, 8              # all tests passed

finish:     # expected result is 8
    bne     a0, zero, finish     # loop forever
