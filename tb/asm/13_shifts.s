.text
.globl main

main:
    # test 1: slli
    li a0, 1
    li t1, 1
    slli t3, t1, 4       # t3 = 0x10
    li t4, 0x10
    bne t3, t4, finish

    # test 2: srli
    li a0, 2
    li t1, 0x80000000
    srli t3, t1, 4       # t3 = 0x08000000
    li t4, 0x08000000
    bne t3, t4, finish

    # test 3: srai
    li a0, 3
    srai t3, t1, 4       # t3 = 0xF8000000
    li t4, 0xF8000000
    bne t3, t4, finish

    # test 4: sll uses only the low 5 bits of the register shift amount
    li a0, 4
    li t1, 1
    li t2, 33
    sll t3, t1, t2       # t3 = 0x2
    li t4, 2
    bne t3, t4, finish

    li t1, 0x80000000
    li t2, 4

    # test 5: sra sign-fills
    li a0, 5
    sra t3, t1, t2       # t3 = 0xF8000000
    li t4, 0xF8000000
    bne t3, t4, finish

    # test 6: srl zero-fills
    li a0, 6
    srl t3, t1, t2       # t3 = 0x08000000
    li t4, 0x08000000
    bne t3, t4, finish

    # test 7: shifting by zero leaves the value unchanged
    li a0, 7
    li t2, 0
    slli t3, t1, 0
    bne t3, t1, finish
    srli t3, t1, 0
    bne t3, t1, finish
    srai t3, t1, 0
    bne t3, t1, finish
    sll t3, t1, t2
    bne t3, t1, finish
    srl t3, t1, t2
    bne t3, t1, finish
    sra t3, t1, t2
    bne t3, t1, finish

    li a0, 8              # all tests passed

finish:     # expected result is 8
    bne     a0, zero, finish     # loop forever
