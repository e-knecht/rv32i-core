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
