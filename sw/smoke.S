addi x2, x0, 10
addi x3, x0, 0
addi x4, x0, 18
add x5, x2, x4
addi x6, x0, 28
bne x5, x6, here
addi x3, x0, 1
here:
ecall
