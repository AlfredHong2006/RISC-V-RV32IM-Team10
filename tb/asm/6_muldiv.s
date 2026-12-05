.text
.globl main
main:
    li t1, 2                #put 2 in t1
    li t2, 3                #put 3 in t2
    mul t3, t1, t2          #multiply 3*2 = 6
    add a0, t3, t3          #a0 = t3*2 = 12, to test forwarding

    li t4, 5
    div t5, a0, t4          #t5 = 12/5 = 2
    rem t6, a0, t4          #12-10 = 2
    add a0, a0, t5          #12 + 2 = 14
    add a0, a0, t6          #14 + 2 = 16
finish:
    bne a0, zero, finish    #loop forever