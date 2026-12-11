.text
.globl main

#Addresses separated by 0x2000 map to the same set in both L1 and L2 cache.
# Three words competing for two ways cause continuous conflict misses.

#ABCABCABC access pattern
main:
    li t1, 0x10000 
    li t2, 0x12000 #t1 + 0x2000
    li t3, 0x14000 #t2 + 0x2000

    lbu t4, 0(t1)
    lbu t4, 0(t2)
    lbu t4, 0(t3)

    lbu t4, 0(t1)
    lbu t4, 0(t2)
    lbu t4, 0(t3)

    lbu t4, 0(t1)
    lbu t4, 0(t2)
    lbu t4, 0(t3)

    addi a0, zero, 1     # experiment complete

finish:
    bne a0, zero, finish
    