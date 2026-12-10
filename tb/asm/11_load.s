.text
.globl main
main:
    li s0, 0x00010000   # create pointer to base of data array

    li t1, 0x11
    sb t1, 0(s0)    # store 0x11 at addresses 0x00010000
    li t2, 0xFF
    sb t2, 1(s0)    # store 0xFF at addresses 0x00010001

    # test 1: lh with negative number
    li a0, 1
    lh t3, 0(s0)
    li t4, 0xFFFFFF11
    bne t3, t4, finish

    # test 2: lhu
    li a0, 2
    lhu t3, 0(s0)
    li t4, 0x0000FF11
    bne t3, t4, finish

    # test 3: lb with negative number
    li a0, 3
    lb t3, 1(s0)
    li t4, 0xFFFFFFFF
    bne t3, t4, finish

    li t1, 0xEE
    sb t1, 2(s0)    # store 0xEE at addresses 0x00010002
    li t2, 0x22
    sb t2, 3(s0)    # store 0x22 at addresses 0x00010003

    # test 4: lw
    li a0, 4
    lw t3, 0(s0)
    li t4, 0x22EEFF11
    bne t3, t4, finish

    # test 5: lh with positive number
    li a0, 5
    lh t3, 2(s0)
    li t4, 0x000022EE
    bne t3, t4, finish

    # test 6: lb with positive number
    li a0, 6
    lb t3, 3(s0)
    li t4, 0x22
    bne t3, t4, finish


    li a0, 99
    bne     a0, zero, finish    # enter finish state

finish:     # expected result is 99
    bne     a0, zero, finish     # loop forever
