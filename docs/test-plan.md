# Test Plans

## Branch Comparator (rtl/common/branch_cmp.sv)

| a | b | eq | lt | ltu | Why this case |
|---|---|---|---|---|---|
| 0x00000002 | 0x00000002 | 1 | 0 | 0 | equal, positive |
| 0x00000002 | 0x00000003 | 0 | 1 | 1 | a < b, both positive |
| 0x00000003 | 0x00000002 | 0 | 0 | 0 | a > b, both positive |
| 0x00000002 | 0xFFFFFFFE | 0 | 0 | 1 | 2 vs -2: signs differ |
| 0x00000001 | 0xFFFFFFFF | 0 | 0 | 1 | 1 vs -1: signs differ |
| 0xFFFFFFFF | 0xFFFFFFFF | 1 | 0 | 0 | equal, negative |
| 0xFFFFFFFF | 0x00000000 | 0 | 1 | 0 | -1 vs 0 |
| 0x7FFFFFFF | 0x80000000 | 0 | 0 | 1 | largest positive vs most negative |
| 0x80000000 | 0x7FFFFFFF | 0 | 1 | 0 | same, reversed |
| 0x00000000 | 0x00000000 | 1 | 0 | 0 | both zero |


## ALU (rtl/common/alu.sv)

| Op | a | b | Expected | Why this case |
|---|---|---|---|---|
| ADD | 0x7FFFFFFF | 0x00000001 | 0x80000000 | largest positive + 1 |
| ADD | 0xFFFFFFFF | 0x00000001 | 0x00000000 | wraps around to 0 |
| ADD | 0xFFFFFFFF | 0xFFFFFFFF | 0xFFFFFFFE | -1 + -1 |
| ADD | 0x00000000 | 0xDEADB000 | 0xDEADB000 | 0 + imm: this is exactly what lui does |
| SUB | 0x80000000 | 0x00000001 | 0x7FFFFFFF | most negative - 1 |
| SUB | 0x00000000 | 0x00000001 | 0xFFFFFFFF | 0 - 1 |
| SUB | 0xFFFFFFFF | 0xFFFFFFFF | 0x00000000 | -1 - (-1) |
| SUB | 0x7FFFFFFF | 0xFFFFFFFF | 0x80000000 | largest positive - (-1): overflows past the sign bit |
| SLL | 0x00000001 | 0x00000005 | 0x00000020 | normal shift |
| SLL | 0x80000000 | 0x00000000 | 0x80000000 | shift by 0 |
| SLL | 0x00000001 | 0x00000020 | 0x00000001 | shift by 32: only low 5 bits used |
| SLL | 0x00000001 | 0x0000001F | 0x80000000 | shift by 31 |
| SLL | 0x80000000 | 0x00000001 | 0x00000000 | 1 shifted out the top |
| SRL | 0x00000001 | 0x00000001 | 0x00000000 | 1 shifted out the bottom |
| SRL | 0xFFFFFFF0 | 0x00000003 | 0x1FFFFFFE | negative input: zero-fill |
| SRL | 0x80000000 | 0x00000020 | 0x80000000 | shift by 32: only low 5 bits used |
| SRA | 0xFFFFFFF0 | 0x00000003 | 0xFFFFFFFE | negative input: sign-fill (compare to SRL row) |
| SRA | 0x80000000 | 0x0000001F | 0xFFFFFFFF | most negative >> 31 |
| SRA | 0x70000000 | 0x00000004 | 0x07000000 | positive input: same as SRL |
| SRA | 0x80000000 | 0x00000021 | 0xC0000000 | shift amount 33, low 5 bits = 1 |
| SRA | 0x7FFFFFFF | 0x0000001F | 0x00000000 | positive >> 31: should fill with 0s, not 1s |
| SLT | 0x00000001 | 0x00000002 | 0x00000001 | plain positive less-than: the "normal" true case |
| SLT | 0x80000000 | 0x7FFFFFFF | 0x00000001 | most negative vs largest positive |
| SLT | 0x00000000 | 0xFFFFFFFF | 0x00000000 | 0 vs -1 |
| SLT | 0xFFFFFFFF | 0xFFFFFFFF | 0x00000000 | equal |
| SLTU | 0x80000000 | 0x7FFFFFFF | 0x00000000 | same as SLT row, unsigned |
| SLTU | 0x00000000 | 0xFFFFFFFF | 0x00000001 | 0 vs largest unsigned |
| SLTU | 0xFFFFFFFF | 0xFFFFFFFF | 0x00000000 | equal |
| XOR | 0xF0F0F0F0 | 0xFF00FF00 | 0x0FF00FF0 | pattern |
| OR | 0xF0F0F0F0 | 0xFF00FF00 | 0xFFF0FFF0 | pattern |
| AND | 0xF0F0F0F0 | 0xFF00FF00 | 0xF000F000 | pattern |
| XOR | 0x80000000 | 0xFFFFFFFF | 0x7FFFFFFF | high bit |
| OR | 0x80000000 | 0xFFFFFFFF | 0xFFFFFFFF | high bit |
| AND | 0x80000000 | 0xFFFFFFFF | 0x80000000 | high bit |
| unused (1111) | 0x12345678 | 0x9ABCDEF0 | 0x00000000 | unused ALUControl code: should output 0 |


## Register File (rtl/common/regfile.sv)

Setup: write xN = 0x1000_0000 + N for N = 0..31, then read all back. Steps run in order; each starts from the state left by the previous steps.

| Step | Write (RegWrite, rd, data) | Read (rs1, rs2) | When checked | Expected rd1 | Expected rd2 | Why |
|---|---|---|---|---|---|---|
| Setup | 1, xN, 0x1000_0000+N | xN, xN | after edge | 0x1000_0000 + N (0 for x0) | same as rd1 | every register stores and reads back; distinct values catch address aliasing; x0 always 0 |
| 1a | 1, x5, 0xDEAD_BEEF | x5, x1 | before edge | 0x1000_0005 | 0x1000_0001 | read during write: sees old value |
| 1b | (same) | x5, x1 | after edge | 0xDEAD_BEEF | 0x1000_0001 | new value visible after the edge |
| 2 | 0, x3, 0xBAD0_0003 | x0, x3 | after edge | 0x0000_0000 | 0x1000_0003 | RegWrite = 0: x3 unchanged; x0 reads 0 |
| 3 | 1, x4, 0x4444_4444 | x4, x4 | after edge | 0x4444_4444 | 0x4444_4444 | same register on both ports |
| 4 | 1, x0, 0xFFFF_FFFF | x0, x7 | after edge | 0x0000_0000 | 0x1000_0007 | write to x0 is ignored |


## Immediate Generator (rtl/common/imm_gen.sv)

| Instruction | Encoding | ImmSel | Expected imm | Why |
|---|---|---|---|---|
| addi x5, x0, -1 | 0xFFF00293 | I | 0xFFFFFFFF | negative I-type: sign-extends |
| addi x5, x0, 2047 | 0x7FF00293 | I | 0x000007FF | largest positive I-type immediate |
| sw x6, 8(x2) | 0x00612423 | S | 0x00000008 | split immediate reassembled |
| sw x6, -8(x2) | 0xFE612C23 | S | 0xFFFFFFF8 | negative S-type: sign-extends |
| beq x1, x2, -16 | 0xFE2088E3 | B | 0xFFFFFFF0 | negative B-type, bit 0 = 0 |
| beq x1, x2, +16 | 0x00208863 | B | 0x00000010 | positive B-type, bit 0 = 0 |
| beq x1, x2, +2048 | 0x002080E3 | B | 0x00000800 | imm[11] = 1 but sign = 0: catches mixing up instr bits 7 and 31 |
| jal x1, 2048 | 0x001000EF | J | 0x00000800 | imm[11] lives at instr bit 20 |
| jal x1, -2048 | 0x801FF0EF | J | 0xFFFFF800 | negative J-type: sign-extends |
| lui x10, 0xDEADB | 0xDEADB537 | U | 0xDEADB000 | bit 31 = 1: no sign extension, low 12 = 0 |
| lui x10, 0x12345 | 0x12345537 | U | 0x12345000 | bit 31 = 0, low 12 = 0 |

Encodings verified with the assembler (sw/imm_tests.S, plus the Milestone 1 encodings).

**Coverage gap found by fault injection:** swapping instr[7] and instr[31] in the B-type line originally caused 0 failures, because in both B test cases those two bits happened to be equal. Added beq +2048 (imm[11] = 1, sign = 0) so the two bits differ; the swap now fails 1 test.


## Control Unit (rtl/common/control.sv)

Output vector layout (22 bits, port order):
`imm_sel(3)_alu_src_a(2)_alu_src_b(1)_alu_control(4)_mem_write(1)_result_src(2)_reg_write(1)_branch(1)_jal(1)_jalr(1)_halt(1)_illegal(1)_mem_unsigned(1)_mem_size(2)`

Each test compares only the bits set in its mask. Illegal tests use MASK_ILLEGAL, which checks only Illegal and the state-changing signals.

| Test | Encoding | Mask | Expected | Why |
|---|---|---|---|---|
| add x16, x23, x29 | 0x01DB8833 | MASK_R | 000_00_0_0000_0_00_1_0_0_0_0_0_0_00 | rs2 = x29 sets bit24: catches funct7 slicing bug |
| sub x31, x18, x5 | 0x40590FB3 | MASK_R | 000_00_0_1000_0_00_1_0_0_0_0_0_0_00 | funct7 = 0100000 |
| ILL R sub-funct7 with sll | 0x40D493B3 | MASK_ILLEGAL | 000_00_0_0000_0_00_0_0_0_0_0_1_0_00 | wrong funct7 value for sll |
| addi x4, x30, 16 | 0x010F0213 | MASK_I_JALR_LUI_AUIPC | 000_00_1_0000_0_00_1_0_0_0_0_0_0_00 | addi with positive immediate |
| addi x6, x13, -234 | 0xF1668313 | MASK_I_JALR_LUI_AUIPC | 000_00_1_0000_0_00_1_0_0_0_0_0_0_00 | addi with negative immediate |
| srai x8, x18, 4 | 0x40495413 | MASK_I_JALR_LUI_AUIPC | 000_00_1_1101_0_00_1_0_0_0_0_0_0_00 | funct7 = 0100000 sets bit30: catches bit30 slicing bug |
| ILL slli funct7=0100000 | 0x41D49393 | MASK_ILLEGAL | 000_00_0_0000_0_00_0_0_0_0_0_1_0_00 | wrong funct7 value for slli |
| lw x18, 2040(x1) | 0x7F80A903 | MASK_LOAD | 000_00_1_0000_0_01_1_0_0_0_0_0_0_10 | testing load instruction |
| lbu x20, -12(x2) | 0xFF414A03 | MASK_LOAD | 000_00_1_0000_0_01_1_0_0_0_0_0_1_00 | load unsigned with negative offset |
| ILL load funct3=011 | 0x7F80B903 | MASK_ILLEGAL | 000_00_0_0000_0_00_0_0_0_0_0_1_0_00 | invalid load funct3 |
| sw x6, 8(x2) | 0x00612423 | MASK_STORE | 001_00_1_0000_1_00_0_0_0_0_0_0_0_10 | testing store instruction |
| ILL store funct3=011 | 0x00613423 | MASK_ILLEGAL | 000_00_0_0000_0_00_0_0_0_0_0_1_0_00 | invalid store funct3 |
| beq x3, x9, 1004 | 0x3E918663 | MASK_BRANCH | 010_00_0_0000_0_00_0_1_0_0_0_0_0_00 | testing branch instruction |
| ILL branch funct3=010 | 0x0091A463 | MASK_ILLEGAL | 000_00_0_0000_0_00_0_0_0_0_0_1_0_00 | invalid branch funct3 |
| jal x4, 1208 | 0x4B80026F | MASK_JAL | 100_00_0_0000_0_10_1_0_1_0_0_0_0_00 | testing jump instruction |
| jalr x5, 426(x9) | 0x1AA482E7 | MASK_I_JALR_LUI_AUIPC | 000_00_1_0000_0_10_1_0_0_1_0_0_0_00 | testing jump and link register instruction |
| ILL jalr funct3=001 | 0x1AA492E7 | MASK_ILLEGAL | 000_00_0_0000_0_00_0_0_0_0_0_1_0_00 | invalid jalr funct3 |
| lui x29, 227 | 0x000E3EB7 | MASK_I_JALR_LUI_AUIPC | 011_10_1_0000_0_00_1_0_0_0_0_0_0_00 | testing load upper immediate instruction |
| auipc x30, 28 | 0x0001CF17 | MASK_I_JALR_LUI_AUIPC | 011_01_1_0000_0_00_1_0_0_0_0_0_0_00 | testing add upper immediate to PC instruction |
| fence | 0x0FF0000F | MASK_FENCE_EC_EB | 000_00_0_0000_0_00_0_0_0_0_0_0_0_00 | testing fence instruction |
| ILL fence funct3=001 | 0x0FF0100F | MASK_ILLEGAL | 000_00_0_0000_0_00_0_0_0_0_0_1_0_00 | invalid fence instruction |
| ecall | 0x00000073 | MASK_FENCE_EC_EB | 000_00_0_0000_0_00_0_0_0_0_1_0_0_00 | testing ecall instruction |
| ILL system funct12=2 | 0x00200073 | MASK_ILLEGAL | 000_00_0_0000_0_00_0_0_0_0_0_1_0_00 | invalid funct12 value for ecall |
| ebreak | 0x00100073 | MASK_FENCE_EC_EB | 000_00_0_0000_0_00_0_0_0_0_1_0_0_00 | testing ebreak instruction |
| ILL unknown opcode 0000000 | 0x76543200 | MASK_ILLEGAL | 000_00_0_0000_0_00_0_0_0_0_0_1_0_00 | testing invalid instruction |


## Data Memory and Load-Store Unit (rtl/common/dmem.sv, rtl/common/lsu.sv)

| Step | Operation | Address | Store data / size | Expected (byte_en, read result, misaligned) | Why |
|---|---|---|---|---|---|
| 1a | sw | 0x00 | 0x11223344 / 10 | 1111 / -- / 0 | storing word on valid memory address |
| 1b | sw | 0x04 | 0x11223344 / 10 | 1111 / -- / 0 | storing word on valid memory address |
| 1c | sw | 0x08 | 0x80FF7F01 / 10 | 1111 / -- / 0 | storing word on valid memory address |
| 1d | lw | 0x00 | -- / 10 | 0000 / 0x11223344 / 0 | loading word from valid memory address |
| 2a | sb | 0x00 | 0x10 / 00 | 0001 / -- / 0 | storing byte at offest 0 for address 0x00 |
| 2b | lw | 0x00 | -- / 10 | 0000 / 0x11223310 / 0 | loading word to check for exactly one lane changed per store |
| 2c | sb | 0x01 | 0x20 / 00 | 0010 / -- / 0 | storing byte at offest 1 for address 0x00 |
| 2d | lw | 0x00 | -- / 10 | 0000 / 0x11222010 / 0 | loading word to check for exactly one lane changed per store |
| 2e | sb | 0x02 | 0x30 / 00 | 0100 / -- / 0 | storing byte at offest 2 for address 0x00 |
| 2f | lw | 0x00 | -- / 10 | 0000 / 0x11302010 / 0 | loading word to check for exactly one lane changed per store |
| 2g | sb | 0x03 | 0x40 / 00 | 1000 / -- / 0 | storing byte at offest 3 for address 0x00 |
| 2h | lw | 0x00 | -- / 10 | 0000 / 0x40302010 / 0 | loading word to check for exactly one lane changed per store |
| 3a | sh | 0x04 | 0x1234 / 01 | 0011 / -- / 0 | storing half-word at offset 0 |
| 3b | lw | 0x04 | -- / 10 | 0000 / 0x11221234 / 0 | loading word to check for exactly 2 lanes changed |
| 3c | sh | 0x06 | 0x5678 / 01 | 1100 / -- / 0 | storing half-word at offset 2 |
| 3d | lw | 0x04 | -- / 10 | 0000 / 0x56781234 / 0 | loading word to check for exactly 2 lanes changed |
| 4a | lb | 0x0A | -- / 00 | 0000 / 0xFFFFFFFF / 0 | checking sign extension with top bit set (signed)|
| 4b | lbu | 0x0A | -- / 00 | 0000 / 0x000000FF / 0 | checking sign extension with top bit set (unsigned)|
| 4c | lb | 0x08 | -- / 00 | 0000 / 0x00000001 / 0 | checking sign extension with top bit not set (signed)|
| 4d | lbu | 0x08 | -- / 00 | 0000 / 0x00000001 / 0 | checking sign extension with top bit not set (unsigned)|
| 4e | lh | 0x08 | -- / 01 | 0000 / 0x00007F01 / 0 | checking sign extension with top bit not set on half word (signed)|
| 4f | lhu | 0x08 | -- / 01 | 0000 / 0x00007F01 / 0 | checking sign extension with top bit not set on half word (unsigned)|
| 4g | lh | 0x0A | -- / 01 | 0000 / 0xFFFF80FF / 0 | checking sign extension with top bit set on half word (signed)|
| 4h | lhu | 0x0A | -- / 01 | 0000 / 0x000080FF / 0 | checking sign extension with top bit set on half word (unsigned)|
| 4i | lw | 0x08 | -- / 10 | 0000 / 0x80FF7F01 / 0 | checking that byte_en = 0000 during load |
| 5a | sw | 0x02 | 0x87654321 / 10 | 0000 / -- / 1 | checking misaligned check on store word |
| 5b | lw | 0x00 | -- / 10 | 0000 / 0x40302010 / 0 | checking that misaligned doesn't write |
| 5c | lw | 0x02 | -- / 10 | 0000 / -- / 1 | checking misaligned check on load word |
| 5d | sh | 0x01 | 0x22446688 / 01 | 0000 / -- / 1 | checking misaligned check on store half word |
| 5e | lw | 0x00 | -- / 10 | 0000 / 0x40302010 / 0 | checking that misaligned doesn't write |
| 5f | lh | 0x01 | -- / 01 | 0000 / -- / 1 | checking misaligned check on load half word |
| 5g | lw | 0x01 | -- / 10 | 0000 / -- / 1 | checking misaligned check on load word |
| 5h | lh | 0x03 | -- / 01 | 0000 / -- / 1 | checking misaligned check on load half word |


## Next PC (rtl/common/next_pc.sv)

| Step | reset | branch | taken | jal | jalr | imm | alu_result | Expected PC after edge | Expected pc_4 |
|--|--|--|--|--|--|--|--|--|--|
| 1a | 0 | 0 | 0 | 0 | 1 | 0x20 | 0x20 | 0x40 | 0x44 |
| 1b | 1 | 1 | 0 | 0 | 0 | x | x | 0x0 | 0x4 |
| 1c | 0 | 0 | 0 | 0 | 0 | x | x | 0x4 | 0x8 |
| 1d | 1 | 1 | 0 | 0 | 0 | x | x | 0x0 | 0x4 |
| 2a | 0 | 1 | 1 | 0 | 0 | 0x40 | x40 | 0x40 | 0x44 |
| 2b | 0 | 1 | 0 | 0 | 0 | 0x10 | 0x10 | 0x44 | 0x48 |
| 2c | 1 | 0 | 0 | 0 | x | x | x | 0x0 | 0x4 |
| 3a | 0 | 0 | 0 | 1 | 0 | 0x8 | 0x8 | 0x8 | 0xC |
| 3b | 1 | 0 | 0 | 0 | x | x | x | 0x0 | 0x4 |
| 3c | 0 | 0 | 0 | 0 | 1 | 0x40 | 0x40 | 0x80 | 0x84 |
| 3d | 1 | 0 | 0 | 0 | 0 | x | x | 0x0 | 0x4 |
| 4a | 0 | 0 | 1 | 0 | 0 | x | x | 0x4 | 0x8 |
| 4b | 0 | 0 | 0 | 0 | 0 | x | x | 0x8 | 0xC |
| 4c | 0 | 1 | 1 | 0 | 0 | 0xFFFFFFF8 | 0x0 | 0x0 | 0x4 |
| 4d | 1 | 0 | 0 | 0 | 0 | x | x | 0x0 | 0x4 | 
| 4e | 1 | 0 | 0 | 0 | 0 | x | x | 0x0 | 0x4 |

**4d/4e**
- hold reset for multiple cycles
