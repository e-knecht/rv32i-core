# RV32I ISA Notes

## Instruction Formats
(format diagrams go here)

## Instruction Table
| Instruction | Format | Opcode | funct3 | funct7 | What it does |
|---|---|---|---|---|---|
| add | R | 0110011 | 000 | 0000000 | rd = rs1 + rs2 |

## Hand Encodings

### add x3, x1, x2 (worked example)
`0000000 00010 00001 000 00011 0110011` -> `0x002081B3`

### addi x5, x0, -1
`111111111111 00000 000 00101 0010011` -> `0xFFF00293`

### sw x6, 8(x2)
`0000000 00110 00010 010 01000 0100011` -> `0x00612423`

### srai x7, x8, 3
`0100000 00011 01000 101 00111 0010011` -> `0x40345393`

### beq x1, x2, -16
`1 111111 00010 00001 000 1000 1 1100011` -> `0xFE2088E3`

### jal x1, 2048
`0 0000000000 1 00000000 00001 1101111` -> `0x001000EF`

### lui x10, 0xDEADB
`11011110101011011011 01010 0110111` -> `0xDEADB537`

## Written Questions

`imm[11] is split in B-type instructions. Why?`

## Written Answers



## Design Decisions

`ALU decoder Milestone 4, use funct3 plus instruction bit 30 to pick ALU operation for srl/sra and add/sub`
`This is not the case for addi because it is an I-type instruction because it pulls in an immediate and uses the full 12 bits`
`subi doesn't exist because in an I-type instruction, bit 30, which would be part of funct7 in R-type instructions, is part of the data in the immediate. Instead you use negative immediates for subtraction`
