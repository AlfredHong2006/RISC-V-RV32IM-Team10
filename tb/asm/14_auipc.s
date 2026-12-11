.text
.globl main

main:
    auipc t0, 1                 # PC = 0xBFC00000, t0 = 0xBFC01000
    nop                         # PC = 0xBFC00004
    auipc t1, 1                 # PC = 0xBFC00008, t1 = 0xBFC01008

    # test 1: auipc at the first instruction
    li a0, 1
    li t2, 0xBFC01000
    bne t0, t2, finish

    # test 2: auipc after one nop
    li a0, 2
    li t2, 0xBFC01008
    bne t1, t2, finish

    li a0, 8                    # both tests passed

finish:                         # expected result is 8
    bne a0, zero, finish
