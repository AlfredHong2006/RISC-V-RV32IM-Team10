.text
.globl main
# Edge case: sb only writes the low byte, lbu zero-extends, neighbours untouched
main:
    li      s0, 0x10000
    li      t1, 0x1FF           # only 0xFF should be stored
    sb      t1, 0(s0)
    li      t2, 0x80
    sb      t2, 1(s0)           # 0x80 must read back as 128, not -128
    li      t3, -1
    sb      t3, 3(s0)           # unaligned byte addresses
    lbu     a1, 0(s0)           # 255
    lbu     a2, 1(s0)           # 128
    lbu     a3, 2(s0)           # untouched byte = 0
    lbu     a4, 3(s0)           # 255
    li      s1, 0x1FFFF         # last byte of data memory
    addi    t4, zero, 9
    sb      t4, 0(s1)
    lbu     a5, 0(s1)           # 9
    add     a0, a1, a2
    add     a0, a0, a3
    add     a0, a0, a4
    add     a0, a0, a5          # 255+128+0+255+9 = 647
finish:     # expected result is 647
    bne     a0, zero, finish
