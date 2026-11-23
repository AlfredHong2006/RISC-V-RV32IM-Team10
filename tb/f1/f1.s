# F1 starting lights. a0 holds the light pattern.
# pattern values : 0, 7, 15, 31,... 255

main:
    addi a0, zero, 0        # all lights off
    addi t1, zero, 255      # pattern when all 8 lights on
loop:
    jal ra, delay           # wait, saving the address in ra
    add a0, a0, a0          # doubles a0
    addi a0, a0, 1          # adds 1
    bne t1, a0, loop        # makes the code loop
done:
    jal zero, done          # jump to itself forever

delay:                      # delay subroutine
    addi t0, zero, 100      # delay length (need to tune)    
wait:
    addi t0, t0, -1         # count down until it reaches zero
    bne t0, zero, wait
    jalr zero, ra, 0        # return to the caller
