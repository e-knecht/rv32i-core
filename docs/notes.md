# RV32I Core — Project Notes

## Setup
- Target part: xc7a35tcpg236-1
- Verilator 5.020, riscv64-unknown-elf-gcc 13.2.0
- Vivado version: 

## Milestone Log
- M1 — ISA review: complete. See [isa-notes.md](isa-notes.md)
- M2 — Single-cycle datapath and control table: complete. See [datapath.md](datapath.md)
- M3 — Branch comparator (warm-up): complete. See [branch_cmp.sv](../rtl/common/branch_cmp.sv) and [branch_cmp_tb.sv](../tb/branch_cmp_tb.sv)
- M3 — ALU with testbench: complete. See [alu.sv](../rtl/common/alu.sv) and [alu_tb.sv](../tb/alu_tb.sv)
- M3 — Register file with testbench: complete. See [regfile.sv](../rtl/common/regfile.sv) and [regfile_tb.sv](../tb/regfile_tb.sv)
- M4 — Immediate generator with testbench: complete. See [imm_gen.sv](../rtl/common/imm_gen.sv) and [imm_gen_tb.sv](../tb/imm_gen_tb.sv)
- M4 — Control unit with testbench: complete. See [control.sv](../rtl/common/control.sv) and [control_tb.sv](../tb/control_tb.sv)
- M5 — Data memory and load/store unit with shared testbench: complete. See [dmem.sv](../rtl/common/dmem.sv), [lsu.sv](../rtl/common/lsu.sv), and [lsu_dmem_tb.sv](../tb/lsu_dmem_tb.sv)
- M5 — Branch condition logic (added to branch comparator): complete. See [branch_cmp.sv](../rtl/common/branch_cmp.sv)
- M5 — Next-PC logic with testbench: complete. See [next_pc.sv](../rtl/common/next_pc.sv) and [next_pc_tb.sv](../tb/next_pc_tb.sv)
- M5 — Instruction memory: complete. See [imem.sv](../rtl/common/imem.sv)
- M5 — Single-cycle core running a self-checking program: complete. See [core_single.sv](../rtl/single/core_single.sv), [core_single_tb.sv](../tb/core_single_tb.sv), and [smoke.S](../sw/smoke.S)
- M6 - 40/40 official RISC-V compliance tests pass.

## Key Design Decisions
- FENCE = NOP; ECALL/EBREAK halt the simulation; unknown opcodes raise Illegal and stop with an error
- Test pass/fail convention: x3 (gp) = 1 on pass, checked when the core halts
- Dedicated branch comparator (eq, lt, ltu) instead of reusing the ALU — see datapath.md
- lui/auipc routed through the ALU via an ALUSrcA mux (rs1 / PC / 0) — see datapath.md
- ALUControl will be decided by {instr[30], instr[14:12]}
- 6 of 16 ALUControl codes are unused. Output 0 when chosen.
- In single cycle, reads are immediate (combinational) and writes happen at clock edges. This changes in a pipeline. (nop?)
- x0 does a read check, not write check. Allows for less complexity (no startup set value) and no physical x0 register, just a comparator
- Default-deny instructions in control unit, then check if its valid
- Created a separate LSU module to be middle-man between read/write and data memory. This allows me to do the byte handling in a separate module that can sit in front of a real block RAM unchanged.
- LSU uses ResultSrc to check for a load so that it only raises misaligned access on loads that need it

## Measured Results
- 40/40 official RISC-V compliance tests passed
