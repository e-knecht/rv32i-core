add x16, x23, x29
sub x31, x18, x5
sll x7, x9, x13
addi x4, x30, 16
addi x6, x13, -234
srai x8, x18, 4
slli x7, x9, 29
lw x18, 2040(x1)
lbu x20, -12(x2)
sw x6, 8(x2)
beq x3, x9, first
.space 0x3E8
first:
jal x4, second
.space 0x4B4
second:
jalr x5, 426(x9)
lui x29, 227
auipc x30, 28
fence
ecall
ebreak
