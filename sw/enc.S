target:
    addi x5, x0, -1
    sw x6, 8(x2)
    srai x7, x8, 3
    addi x0, x0, 0
    beq x1, x2, target
    jal x1, far
    .space 2044
far:
    addi x0, x0, 0
    lui x10, 0xDEADB
li x5, 0x12345FFF
