# F1 starting lights. a0 has the light pattern.
# the trigger we chose is automatic, sequence starts as soon as program runs (could be updated later)
# pattern values : 0, 1, 3, 7, 15, 31,... 255

.text 
.globl main                 # makes label main visible outside file so every other file knows where it starts
.equ STEP_DELAY, 100        # wait between lights (needs tuning)
.equ OFF_DELAY, 100         # pause with lights off before restarting

main:
    addi s1, zero, 1        # random seed for lfsr random sequence (anything but zero)
    addi t1, zero, 255      # pattern with all 8 lights on

restart:
    addi a0, zero, 0        # all lights off

lights:
    addi    a2, zero, STEP_DELAY    # wait between lights
    jal     ra, delay               # wait
    add     t2, a0, a0  
    addi    a0, t2, 1               # move onto next step in F1 sequence
    bne     a0, t1, lights          # loop until reaches end of sequence

    jal     ra, random              # find a random value for a random delay
    add     a2, s1, s1
    add     a2, a2, a2              # added this line because the random changes to the delay were not noticable across tests at the start of the primitive sequence
    addi    a2, a2, STEP_DELAY      # add STEP_DELAY to the random value to ensure there is a minimum delay
    jal     ra, delay               # execute the delay by switching to the delay subroutine

    addi    a0, zero, 0             # reset lights
    addi    a2, zero, OFF_DELAY     # keep them off for a fixed delay
    jal     ra, delay               # implement delay by switching to subroutine
    jal     zero, restart           # restart the entire loop

delay:                              # delay subroutine
    addi    a2, a2, -1                
    bne     a2, zero, delay         # decrease value of a2 by 1 until it reaches zero (countdown)
    jalr    zero, ra, 0             # return to point after delay stored in ra

# random subroutine using LFSR principle with basic commands; using bne as xor
# primitive polynomial is  x^7 + x^3 + 1

random:                         # more complex version, could be made easier once more advanced commands implemented     
    # read bit 6 into t3
    add     t5, s1, s1          # s1 * 2
    add     t5, t5, t5          # s1 * 4: bit 6 is now bit 8
    sb      t5, 0(zero)         # store only the low 8 bits
    lbu     t6, 0(zero)         # read them back
    addi    t3, zero, 1         # guess bit 6 = 1
    bne     t5, t6, got_bit6    # something fell off -> it really was 1
    addi    t3, zero, 0         # otherwise bit 6 = 0
got_bit6:
    # read bit 2 into t4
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
    # new bit = bit 6 XOR bit 2 (1 if they are different)
    addi    t5, zero, 1
    bne     t3, t4, got_xor
    addi    t5, zero, 0
got_xor:
    # shift left and drop bit 7 
    add     s1, s1, s1          # shift left by 1
    bne     t3, zero, drop_bit7 # old bit 6 is now bit 7, remove it if set
    jal     zero, add_new_bit
drop_bit7:
    addi    s1, s1, -128
add_new_bit:
    add     s1, s1, t5          # put the new bit into bit 0
    jalr    zero, ra, 0         # return




