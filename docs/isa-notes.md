# RV32I ISA Notes

## Instruction Formats
| Format | Fields (instruction bit range) | Used by |
|---|---|---|
| R | funct7 [31:25] · rs2 [24:20] · rs1 [19:15] · funct3 [14:12] · rd [11:7] · opcode [6:0] | register-register ALU ops (add, sub, slt, ...) |
| I | imm[11:0] [31:20] · rs1 [19:15] · funct3 [14:12] · rd [11:7] · opcode [6:0] | ALU immediate ops, loads, jalr |
| I (shift) | imm[11:5] acts as funct7 [31:25] · shamt [24:20] · rs1 · funct3 · rd · opcode | slli, srli, srai |
| S | imm[11:5] [31:25] · rs2 [24:20] · rs1 [19:15] · funct3 [14:12] · imm[4:0] [11:7] · opcode [6:0] | stores |
| B | imm[12] [31] · imm[10:5] [30:25] · rs2 [24:20] · rs1 [19:15] · funct3 [14:12] · imm[4:1] [11:8] · imm[11] [7] · opcode [6:0] | branches |
| U | imm[31:12] [31:12] · rd [11:7] · opcode [6:0] | lui, auipc |
| J | imm[20] [31] · imm[10:1] [30:21] · imm[11] [20] · imm[19:12] [19:12] · rd [11:7] · opcode [6:0] | jal |

Notes:
- B and J never store bit 0 of the offset (it's always 0).
- B offset is 13 bits (±4 KiB); J offset is 21 bits (±1 MiB).
- I-type shifts: only bit 30 differs between srli and srai (same as add/sub, srl/sra).

## Instruction Table (grouped by opcode)

| Instruction(s) | Format | Opcode | funct3 | funct7 | Operation |
|---|---|---|---|---|---|
| lui | U | 0110111 | — | — | rd = imm << 12 |
| auipc | U | 0010111 | — | — | rd = PC + (imm << 12) |
| jal | J | 1101111 | — | — | rd = PC + 4; PC = PC + imm |
| jalr | I | 1100111 | 000 | — | rd = PC + 4; PC = (rs1 + imm) & ~1 |
| beq / bne / blt / bge / bltu / bgeu | B | 1100011 | 000 / 001 / 100 / 101 / 110 / 111 | — | if (rs1 cmp rs2) PC = PC + imm, else PC = PC + 4. blt/bge signed, bltu/bgeu unsigned |
| lb / lh / lw / lbu / lhu | I | 0000011 | 000 / 001 / 010 / 100 / 101 | — | rd = M[rs1 + imm]. lb/lh sign-extend, lbu/lhu zero-extend |
| sb / sh / sw | S | 0100011 | 000 / 001 / 010 | — | M[rs1 + imm] = low 8 / 16 / 32 bits of rs2 |
| addi / slti / sltiu / xori / ori / andi | I | 0010011 | 000 / 010 / 011 / 100 / 110 / 111 | — | rd = rs1 op imm (imm sign-extended, even for sltiu) |
| slli / srli / srai | I (shift) | 0010011 | 001 / 101 / 101 | 0000000 / 0000000 / 0100000 | rd = rs1 shifted by shamt. srai is arithmetic (sign-fill) |
| add / sll / slt / sltu / xor / srl / or / and | R | 0110011 | 000 / 001 / 010 / 011 / 100 / 101 / 110 / 111 | 0000000 | rd = rs1 op rs2 |
| sub / sra | R | 0110011 | 000 / 101 | 0100000 | rd = rs1 - rs2 / rs1 >>> rs2[4:0] |
| fence | I | 0001111 | 000 | — | NOP in this core (fence.tso and pause are special fence encodings) |
| ecall / ebreak | I | 1110011 | 000 | — | imm = 0 (ecall) / 1 (ebreak). Halts simulation in this core |


## Assembly Reference

If an instruction writes a register, rd is always the first operand. Stores and branches don't write a register, so their first operand is a source.

| Group | How you write it | What it does | Writes a register? |
|---|---|---|---|
| R-type ALU | `add rd, rs1, rs2` | rd = rs1 + rs2 | yes |
| I-type ALU | `addi rd, rs1, imm` | rd = rs1 + imm | yes |
| Load | `lw rd, imm(rs1)` | rd = Memory[rs1 + imm] | yes |
| Store | `sw rs2, imm(rs1)` | Memory[rs1 + imm] = rs2 | no |
| Branch | `beq rs1, rs2, label` | if rs1 == rs2: PC = PC + offset | no |
| jal | `jal rd, label` | rd = PC + 4; PC = PC + offset | yes |
| jalr | `jalr rd, imm(rs1)` | rd = PC + 4; PC = rs1 + imm (bit 0 cleared) | yes |
| lui | `lui rd, imm` | rd = imm << 12 | yes |
| auipc | `auipc rd, imm` | rd = PC + (imm << 12) | yes |

Note: jalr is written like a load, but rs1 + imm is where to jump, not a memory address to read.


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
`Answered below. It allows for smaller and less MUXes in the immediate generator by keeping the maximum number of immediate bits to be placed in the same position in the instruction accross many formats. It also allows for the sign bit to be at bit 31 in every instruction which allows for sign-extending to be done before knowing the instructions format.`

## Written Answers

# Question 1
`Why don't B-type and J-type encode bit 0 offset?`
`It is because they always need an even offset which needs bit 0 to be 0 and storing it would be a waste when you can double the amout of offset in the instruction when you leave it out. It only drops bit 0 and not also it 1, since each instruction is 4 bytes wide so a multiple of 4, because of the optional extension C that adds 16-bit instructions which wouldn't be able access those instructions with an offset if bit 1 was also dropped.`

# Question 2
`Why are the B-type and J-type immediates scrambled instead of stored in order?`
`It is so that the sign bit is always at the most significant bit and there are fewer different source positions for each immediate bit. This means that fewer MUXes are needed in the immediate generator which makes it smaller and faster. Also, having the sign bit in the same position regardless of instruction format allows the hardware to start sign-extending before it knows the instruction's format.`

# Question 3
`How do you load arbitrary 32-bit constant into a register?`
`lui instruction sets top 20 bits (0s the bottom 12), addi adds a 12-bit sign-extended immediate. To load 0x12345678 into register x5, run lui x5, 0x12345, addi x5, x5, 0x678. To load 0x12345FFF into register x5, if you run it with the same format, you end up with 0x12344FFF in x5. Instead, run lui x5, 0x12346, addi x5, x5, -1. Because bit 11 of the low 12 bits = 1, you must add a carry in into the top 20 bits.`

# Question 4
`What's the difference between slt and sltu? Give an operand pair where they disagree.`
`Both compute "set rd = 1 if rs1 < rs2, else 0". slt treats the registers as signed values and sltu treats them as unsigned values. Any 2 32-bit values with different bit 31 values will have the 2 instructions disagree. Suppose 0x80000000 is in rs1 and 0x00000000 is in rs2. If slt were to run, rd = 1, but if sltu were to run, rd = 0. This is because to slt, 0x80000000 is -2147483648, but to sltu, 0x80000000 is 2147483647.`

# Question 5
`What does jalr do to bit 0 of the target address?`
`jalr (jump and link register) is the I-type cousin of jal. Instead of jumping to PC + offset, it jumps to some address computed from a register. jalr is used for any jump to an address stored in a register, but is commonly used to return from a function. jalr x0, 0(x1) jumps back to the return address jal saved in x1 before its jump. For jalr, the target address is obtained by adding the sign-extended 12-bit I-immediate to the register rs1, then setting the least-significant bit of the result to 0. Then, the next instruction after the jump (PC + 4) is written into register rd. The reason for bit 0 being set to 0 is because it simplifies the hardware, and it lets software store extra information in th low bit of the function pointers, since the hardware will ignore that bit anyways.`

## Design Decisions

`ALU decoder Milestone 4, use funct3 plus instruction bit 30 to pick ALU operation for srl/sra and add/sub`
`This is not the case for addi because it is an I-type instruction because it pulls in an immediate and uses the full 12 bits`
`subi doesn't exist because in an I-type instruction, bit 30, which would be part of funct7 in R-type instructions, is part of the data in the immediate. Instead you use negative immediates for subtraction`

`FENCE / ECALL / EBREAK`
`Intructions is RV32I, but they're about the system around the processor rather than computation.`
`FENCE guarantees memory operations happen in a certain order as seen by other cores or deivces. It matters in multi-core systems, or when caches or buffers can reorder memory accesses. Not super applicable in my single core with simple memory that completes each memory access in order` 
#### I WILL LEAVE IT FOR LATER IF I WANT TO INCREASE SCALE OF PROJECT
`ECALL (environment call) is how a program asks the operating system for something, like a system call. EBREAK hands control to a debugger. Both are supposed to trap: stop the current program and jump to a handler. A real trap needs special registers to record where and why it happened. Those are defined in the privileged spec, not in RV32I`
`Can treat as a NOP: do nothing and PC + 4`
`Halt the simulation: the core stops and the testbench sees it and ends the run. Very common in hobby and course cores`
`Implement real traps: add CSRs and trap handling. That's the bigger job and outside the scope of my project AS OF NOW`
#### TREAT ECALL AND EBREAK AS HALT FOR MY TESTING
