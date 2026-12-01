# RV32I Processor Core

A (currently) single-cycle RV32I processor core written in SystemVerilog and verified with the official RV32I compliance tests and personal testbenches

## Status

Single cycle core along with all necessary modules: Branch Comparator, ALU, Immediate Generator, Register File, Control Unit, Data Memory, Load-Store Unit, Instruction Memory, and Next-PC logic. Each module was tested with a self-checking testbench, including fault injection. The full core also has run a self-checking program. Planning to 5-stage pipeline the core.

## Repository Layout

- `rtl/common/` — modules shared by both cores (ALU, register file, control unit, ...)
- `rtl/single/` — single-cycle core top module
- `tb/` — self-checking testbenches for each module and single-cycle core
- `sw/` — assembly and hex code files
- `docs/` — datapath notes, instruction set notes, thought process and test planning
- `third_party` - Official RISC-V tests
- `scripts` - script to run the official compliance tests
- `Makefile` — can run testbenches, run lint on modules and convert .S files to .hex files

## Building and Running

**Requirements:** Verilator (5.x), riscv64-unknown-elf-gcc (13.2.0), GNU Make, Standard Linux Utilities
Developed and tested on Ubuntu 24.04 under WSL

**Run a module's unit test:** `make test-<module>`  (e.g. `make test-alu`)

**Lint a module:** `make lint-<module>`

**Run a program on the core:**
1. Write a self-checking RISC-V assembly program in `sw/` (sets x3 = 1 on pass, then `ecall`)
2. Build its hex image: `make sw/<name>.hex`
3. Run the core: `make test-core_single` (currently runs `sw/smoke.hex`)

**Run compliance tests on the core:**
1. Run 'chmod +x scripts/run_compliance.sh' to make the script an executable
2. Run './scripts/run_compliance.sh' to run the script

## Design

Each instruction completes in a single clock cycle. The PC addresses the instruction memory, the control unit decodes the instruction into the datapath's control signals, and the register file, immediate generator, and ALU compute the result combinationally. Loads and stores go through the load/store unit to a separate data memory. On the rising clock edge, the register file, data memory, and PC all update together.
- FENCE = NOP, ECALL/EBREAK halts simulation, unknown opcodes are marked illegal and stop with an error. Stops core from running after an invalid instruction.
- Register x3 = 1 means test passed. Allows for easy test validation.
- Dedicated branch comparator outside of ALU. Can move it to decode stage after pipelining which allows PC update to happen a cycle earlier.
- lui/auipc routed through ALU_A for ALU input. Write back mux kept at 2 bit select and all non-load results come from the ALU, which will simplify pipelining.
- ALU_Control is decided by {instr[30], instr[14:12]}. Easy decoding from instruction to ALU operation.
- 6/16 ALU_Control signals are unused. Outputs 0 when chosen so no latches are formed and there is predictable behavior if something goes wrong.
- x0 does a read-side check, not write-side. No need for physical register or startup values and all it costs is an extra comparator.
- Default-deny for illegal instructions. Allows for invalid instructions, or non-implemented instructions, to fail loudly rather than corrupt silently. An illegal instruction won't change any states.
- Separate LSU module to be middle-man between read/write and data memory. The data memory module can be easily replaced with block RAM on an FPGA.
- The LSU flags misaligned loads and stores (identifying loads with ResultSrc and stores with MemWrite). A misaligned store writes nothing, and the core stops with an error.
- See [docs/datapath.md](docs/datapath.md)

## Verification

Each module was tested using its own self-checking testbench (except for data memory and lsu who had a shared testbench). Each test case was made to either check basic functionality or check an edge case. After a passing test, fault injection was performed, and failing tests were predicted. On tests that had don't-cares, a mask was used so test-bench only checked for values that mattered to that specific instruction. A self-checking program and the RISC-V official compliance tests were used to check the final single-cycle core.
