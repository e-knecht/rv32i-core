# RV32I Core — Project Notes

## Setup
- Target part: xc7a35tcpg236-1
- Verilator 5.020, riscv64-unknown-elf-gcc 13.2.0
- Vivado version: (fill in at Milestone 7)

## Milestone Log
- M1 — ISA review: complete. See [isa-notes.md](isa-notes.md)
- M2 — Single-cycle datapath and control table: complete. See [datapath.md](datapath.md)
- M3 — ALU SystemVerilog with testbench: complete. See [alu.sv](alu.sv) and [alu_tb.sv](alu_tb.sv)
- M3 - Register File SystemVerilog with testbench: complete. See [regfile.sv](regfile.sv) and [regfile_tb.sv](regfile_tb.sv)
- M4 - Immediate Generator SystemVerilog with testbench: complete. See [imm_gen.sv](imm_gen.sv) and [imm_gen_tb.sv](imm_gen_tb.sv)
- M4 - Control Unit SystemVerilog with testbench: complete. See [control.sv](control.sv) and [control_tb.sv](control_tb.sv)

## Key Design Decisions
- FENCE = NOP; ECALL/EBREAK halt the simulation; unknown opcodes raise Illegal and stop with an error
- Test pass/fail convention: x3 (gp) = 1 on pass, checked when the core halts
- Dedicated branch comparator (eq, lt, ltu) instead of reusing the ALU — see datapath.md
- lui/auipc routed through the ALU via an ALUSrcA mux (rs1 / PC / 0) — see datapath.md
- ALUControl will be decided by {instr[30], instr[14:12]}
- 6 of 16 ALUControl codes are unused. Output 0 when chosen.
- In single cycle, reads are immediate (combinational) and writes happen at clock edges. This changes in a pipeline. (nop?)
- x0 does a read check, not write check. Allows for less complexity (no startup set value) and no physical x0 register, just a comparator
- Created a separate LSU module to be middle-man between read/write and data memory. This allows me to do the byte handling in a separate module that can sit in front of a real block RAM unchanged.
- LSU uses ResultSrc to check for a load so that it only raises misaligned access on loads that need it

## Measured Results
(fill in at Milestones 6, 7, 13, 14)

## Create runable code
- riscv64-unknown-elf-as -march=rv32i -mabi=ilp32 <filename>.S -o <filename>.o
- riscv64-unknown-elf-objdump -d -M no-aliases,numeric <filename>.o
- copy hex values of instructions to .hex file
