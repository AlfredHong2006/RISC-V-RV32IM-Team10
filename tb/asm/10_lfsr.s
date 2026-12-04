.text
.globl main
# Checks the Lab 3 LFSR subroutine: starting from 1 it must take
# exactly 127 steps to come back to 1 (all non-zero 7-bit values).
main:
    addi    s1, zero, 1         # seed
    addi    a0, zero, 0         # step counter
    addi    s2, zero, 1
step:
    jal     ra, random
    addi    a0, a0, 1
    bne     s1, s2, step        # until back to the seed
finish:     # expected result is 127
    bne     a0, zero, finish

# random: one step of the Lab 3 7-bit LFSR, x^7 + x^3 + 1.
# s1 holds the 7-bit register (1..127, never 0).
# new s1 = (s1 shifted left by 1, bit 7 dropped) + (bit 6 XOR bit 2)
# Uses t3, t4, t5, t6 as temporaries and data memory byte 0 as scratch.
random:
    # --- read bit 6 into t3 ---
    add     t5, s1, s1          # s1 * 2
    add     t5, t5, t5          # s1 * 4: bit 6 is now bit 8
    sb      t5, 0(zero)         # store only the low 8 bits
    lbu     t6, 0(zero)         # read them back
    addi    t3, zero, 1         # guess bit 6 = 1
    bne     t5, t6, got_bit6    # something fell off -> it really was 1
    addi    t3, zero, 0         # otherwise bit 6 = 0
got_bit6:
    # --- read bit 2 into t4 ---
    add     t5, s1, s1          # s1 * 2
    add     t5, t5, t5          # s1 * 4
    add     t5, t5, t5          # s1 * 8
    add     t5, t5, t5          # s1 * 16
    add     t5, t5, t5          # s1 * 32: bit 2 is now bit 7
    sb      t5, 0(zero)
    lbu     t5, 0(zero)         # keep bits 7..0 only
    add     t5, t5, t5          # double: bit 2 is now bit 8
    sb      t5, 0(zero)
    lbu     t6, 0(zero)
    addi    t4, zero, 1         # guess bit 2 = 1
    bne     t5, t6, got_bit2    # something fell off -> it really was 1
    addi    t4, zero, 0         # otherwise bit 2 = 0
got_bit2:
    # --- new bit = bit 6 XOR bit 2 (1 if they are different) ---
    addi    t5, zero, 1
    bne     t3, t4, got_xor
    addi    t5, zero, 0
got_xor:
    # --- shift left and drop bit 7 ---
    add     s1, s1, s1          # shift left by 1
    bne     t3, zero, drop_bit7 # old bit 6 is now bit 7, remove it if set
    jal     zero, add_new_bit
drop_bit7:
    addi    s1, s1, -128
add_new_bit:
    add     s1, s1, t5          # put the new bit into bit 0
    jalr    zero, ra, 0         # return
