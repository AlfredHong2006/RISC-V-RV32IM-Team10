.text
.globl main

# repeatedly access the same word.
#the first access misses both caches, but subsequent accessess hit L1

# Temporal locality: AAAAAAAAA access pattern
main:
    li t1, 0x10000

    lbu t2, 0(t1)
    lbu t2, 0(t1)
    lbu t2, 0(t1)

    lbu t2, 0(t1)
    lbu t2, 0(t1)
    lbu t2, 0(t1)

    lbu t2, 0(t1)
    lbu t2, 0(t1)
    lbu t2, 0(t1)

    addi a0, zero, 1     # experiment complete

finish:
    bne a0, zero, finish
    