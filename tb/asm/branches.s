.text
.globl main
# checks beq, blt, bge, bltu, bgeu each one taken and not taken
# -1 vs 1 shows signed vs unsigned: signed -1 < 1, but unsigned 0xFFFFFFFF > 1
# a0 goes up by 1 for every correct branch, so a working CPU ends with a0 = 10
# any wrong branch jumps to fail, which sets a0 = 1
main:
    addi    a0, zero, 0
    addi    t0, zero, -1        # t0 = -1
    addi    t1, zero, 1         # t1 = 1
    addi    t2, zero, 1         # t2 = 1

    # beq
    beq     t1, t2, beq_taken         # 1 == 1, must jump
    j       fail
beq_taken:
    addi    a0, a0, 1
    beq     t0, t1, fail              # -1 == 1, must not jump
    addi    a0, a0, 1

    # blt (signed)
    blt     t0, t1, blt_taken         # -1 < 1, must jump
    j       fail
blt_taken:
    addi    a0, a0, 1
    blt     t1, t0, fail              # 1 < -1, must not jump
    addi    a0, a0, 1

    # bge (signed)
    bge     t1, t0, bge_taken         # 1 >= -1, must jump
    j       fail
bge_taken:
    addi    a0, a0, 1
    bge     t0, t1, fail              # -1 >= 1, must not jump
    addi    a0, a0, 1

    # bltu (unsigned)
    bltu    t1, t0, bltu_taken         # 1 < 0xFFFFFFFF -> must jump
    j       fail
bltu_taken:
    addi    a0, a0, 1
    bltu    t0, t1, fail                # 0xFFFFFFFF < 1 -> must not jump
    addi    a0, a0, 1

    # bgeu (unsigned)
    bgeu    t0, t1, bgeu_taken         # 0xFFFFFFFF >= 1 -> must jump
    j       fail
bgeu_taken:
    addi    a0, a0, 1
    bgeu    t1, t0, fail               # 1 >= 0xFFFFFFFF -> must not jump
    addi    a0, a0, 1

finish:     # expected result is 10
    bne     a0, zero, finish
fail:
    addi    a0, zero, 1                 # wrong branch -> a0 = 1
    j       finish
