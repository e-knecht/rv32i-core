addi x5, x0, 2047
sw x6, -8(x2)

beq x1, x2, fwd
addi x0, x0, 0
addi x0, x0, 0
addi x0, x0, 0
fwd:
addi x0, x0, 0
back:
.space 0x800
jal x1, back

lui x10, 0x12345

beq x1, x2, fwd2
.space 0x7FC
fwd2:
addi x0, x0, 0
