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
