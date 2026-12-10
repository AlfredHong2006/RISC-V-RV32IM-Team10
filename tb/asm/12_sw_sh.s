.text
.globl main
main:
    li s0, 0x00010000   # create pointer to base of data array

    li t1, 0x11223344
    sw t1, 0(s0)    # store 0x11223344 at addresses 0x00010000 to 0x00010003
    li t2, 0x55667788
    sh t2, 4(s0)    # store 0x7788 at addresses 0x00010004 to 0x00010005
    sh t2, 6(s0)    # store 0x7788 at addresses 0x00010006 to 0x00010007

    li a0, 1                    # test 1: check sw works
    lw t3, 0(s0)
    bne t1, t3, finish

    li a0, 2                    # test 2: check sh works
    lw t3, 4(s0)
    li t4, 0x77887788
    bne t3, t4, finish
    

    li a0, 99
    bne     a0, zero, finish    # enter finish state

finish:     # expected result is 99
    bne     a0, zero, finish     # loop forever
