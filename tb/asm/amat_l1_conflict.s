.text
.globl main

#Addresses separated by 0x800 have mapping to the same L1 set but different L2 sets.
#There are Three words competing for Two L1 ways.

#ABCABCABC access pattern
main:
    li t1, 0x10000 
    li t2, 0x10800 #t1 + 0x800
    li t3, 0x11000 #t2 + 0x800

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
    