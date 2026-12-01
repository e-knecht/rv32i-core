# Datapath Notes


## Trace: add x3, x1, x2

**1. Getting the instruction.**
The PC holds the address of the current instruction in the instruction memory. The instruction memory reads the 32-bit instruction at that address so it can be decoded.

**2. Getting the operands.**
rs1 is bits 19–15 and rs2 is bits 24–20 of the instruction. These go to the register file, which holds the 32 registers. It has two read ports, so both values are read at the same time. Reads are combinational.

**3. Doing the math.**
The ALU performs the operation. A decoder (part of the control unit) uses the opcode, funct3, and instruction bit 30 to produce ALUControl. ALUControl is the select line for the mux inside the ALU, which chooses which operation's result comes out.

**4. Saving the result.**
The result goes to the destination register, rd, which is bits 11–7. The register file's write port also needs a RegWrite signal: 1 = write rd on the clock edge, 0 = don't write. Instructions like sw and beq set RegWrite = 0 (their bits 11–7 are immediate bits, not rd).

**5. Moving to the next instruction.**
A separate adder computes PC + 4, since each instruction is 4 bytes. The PC is a register, and it changes on the rising clock edge at the end of the cycle, at the same time the register file writes rd.


## Adding: addi x5, x6, 7

**1. Second operand.**
Operand A is still rs1 from the register file. Operand B is the immediate, which needs a new path to the ALU.

**2. Immediate generator.**
The immediate generator builds the 32-bit immediate from the instruction bits. It unscrambles the immediate based on the format and sign-extends it. The control unit tells it the format with a signal called ImmSel.

**3. Choosing the ALU's second input.**
A 2-to-1 mux in front of the ALU's B input chooses between the rs2 value and the immediate. Its select line is ALUSrc (0 = register, 1 = immediate), set by the control unit based on the opcode. For addi: ALUSrc = 1, ALUControl = add, RegWrite = 1.

**Pattern:** every time the datapath has to choose between paths, add a mux and a control signal. The control unit decides; the mux just follows its select line.


## Adding: lw x5, 8(x2)

**1. Address calculation.**
The ALU computes the address as rs1 + imm, the same operation as addi (ALUSrc = 1, ALUControl = add). No new hardware is needed; only what happens to the result afterward changes.

**2. Data memory.**
The data memory is separate from the instruction memory. It has one address input (the ALU result), a read data output, a write data input (used by stores), and a write enable called MemWrite. For lw, MemWrite = 0, because loads read memory without changing it.

**3. Writing the loaded value.**
The value written into rd is the data memory's read data, not the ALU result (which is the address). A 2-to-1 mux in front of the register file's write data chooses between the ALU result and the memory data. Its select line is ResultSrc (0 = ALU result, 1 = memory data).

RegWrite and ResultSrc are separate jobs: RegWrite decides *whether* the register file writes, and ResultSrc decides *what* gets written.

**Control for lw:** ImmSel = I, ALUSrc = 1, ALUControl = add, MemWrite = 0, ResultSrc = memory, RegWrite = 1.

*Note: lb/lbu/lh/lhu need extra logic after the memory (byte/halfword selection and sign/zero extension). Deferred to Milestone 5.*

*Note: subi doesn't exist because in an I-type instruction, bit 30, which would be part of funct7 in R-type instructions, is part of the data in the immediate. Instead you use negative immediates for subtraction*


## Adding: sw x6, 8(x2)

**1. Address calculation.**
Same as lw: the ALU computes rs1 + imm (ALUSrc = 1, ALUControl = add).

**2. Store data path.**
The data to store is the value of rs2 (x6), which comes out of the register file's second read port, rd2. rd2 is wired directly to the data memory's write data input, as well as to the ALUSrc mux (one wire can feed several places, called fan-out). No mux is needed, because the store data only ever comes from one place. The memory only stores it when MemWrite = 1, which the control unit sets for stores only. For every other instruction, the value is present at the input but ignored.

**3. Control signals.**
ImmSel = S-type, so the immediate generator rebuilds the offset from its two split pieces (bits 31–25 and 11–7). ALUSrc = 1 (immediate), ALUControl = add, MemWrite = 1, RegWrite = 0.

**4. ResultSrc is a don't-care (X).**
Since RegWrite = 0, nothing is written to the register file, so whatever ResultSrc selects is thrown away. Don't-cares give synthesis freedom to simplify the control logic.

**Control for sw:** ImmSel = S, ALUSrc = 1, ALUControl = add, MemWrite = 1, ResultSrc = X, RegWrite = 0.

**Principle:** let values flow on fixed wires to everywhere they might be needed, and use enable signals (RegWrite, MemWrite) to decide what actually gets saved.


## Adding: beq x1, x2, offset (and the other branches)

**1. Comparison — design decision: dedicated branch comparator.**
A separate branch comparator takes rd1 and rd2 and outputs eq, lt (signed), and ltu (unsigned) in parallel. funct3 selects which condition to use and whether to invert it (bne = !eq, bge = !lt, bgeu = !ltu). ALUControl is a don't-care for branches.
*Why:* the branch decision isn't tied to the ALU. This simplifies control and keeps the option open to resolve branches earlier in the pipeline (in decode instead of execute), which reduces the branch penalty.

**2. Target address.**
The ALU can't compute the target, since it does one job per cycle and the target isn't an ALU result. A separate branch target adder computes PC + imm.

**3. Choosing the next PC.**
A 2-to-1 mux selects the next PC: PC + 4 or PC + imm. Its select line is PCSrc:
PCSrc = Branch AND (condition true)
Branch comes from the control unit (it's a branch instruction); the condition comes from the comparator. For non-branches, Branch = 0, so PCSrc = 0 no matter what the comparator outputs.

**Control for branches:** ImmSel = B, ALUSrc = 0, ALUControl = X, MemWrite = 0, ResultSrc = X, RegWrite = 0, Branch = 1.


## Adding: jal and jalr

**1. Write-back: the return address.**
Both write PC + 4 into rd. This is a third possible write-back value, so the write-back mux becomes 3-to-1 (ALU result, memory data, PC + 4), and ResultSrc becomes 2 bits.

**2. jal's target: PC + imm.**
jal reuses the branch target adder (ImmSel = J). The ALU's input A is always rs1, so it can't compute PC + imm; it's unused during jal (ALUSrc = X, ALUControl = X). jal doesn't use the comparator at all.

**3. jalr's target: (rs1 + imm) with bit 0 cleared.**
The ALU computes rs1 + imm (ImmSel = I, ALUSrc = 1, ALUControl = add). Bit 0 must be cleared *after* the addition, since rs1 itself could be odd. This takes no gates: wire ALU result bits 31:1 to the PC mux and tie bit 0 to constant 0 (`{alu_result[31:1], 1'b0}`). A constant 0 is a normal connection to logic low, not a short circuit; the ALU's bit 0 still drives everything else it connects to.

**4. Choosing the next PC.**
The next PC now has three sources, so the PC mux is 3-to-1 and PCSrc is 2 bits:

| PCSrc | Next PC | Used by |
|---|---|---|
| 00 | PC + 4 | all other instructions, branches not taken |
| 01 | PC + imm (branch target adder) | taken branches, jal |
| 10 | {ALU result[31:1], 0} | jalr |

PCSrc[0] = (Branch AND cond) OR Jal
PCSrc[1] = Jalr

11 can't happen: when Jalr = 1, Branch and Jal are both 0.

*Why separate Jal and Jalr signals:* a single Jump signal carries only one piece of information, but jal and jalr need different next-PC values, so they need separate signals.

**Control for jal:** ImmSel = J, ALUSrc = X, ALUControl = X, MemWrite = 0, ResultSrc = PC + 4, RegWrite = 1, Branch = 0, Jal = 1, Jalr = 0.
**Control for jalr:** ImmSel = I, ALUSrc = 1, ALUControl = add, MemWrite = 0, ResultSrc = PC + 4, RegWrite = 1, Branch = 0, Jal = 0, Jalr = 1.

## Notes for Pipelining (Milestones 8–14)

**Control hazards from branches and jumps (Milestone 11).**
In the single-cycle core, the next PC is chosen in the same cycle the branch or jump is evaluated, so there's no problem. In a pipeline, the next instruction is fetched *before* the branch/jump has been decoded and evaluated. By the time the hardware knows a branch is taken (or a jump is happening), it has already fetched one or more wrong instructions behind it. Those must be thrown away (flushed), and each flushed instruction is a wasted cycle that raises CPI.

This is why the dedicated branch comparator (Option B) matters: since the branch decision isn't tied to the ALU in the execute stage, the comparator could be moved earlier (into decode). The earlier the decision, the fewer wrong instructions get fetched and flushed. jal is similar: its target (PC + imm) doesn't depend on any register, so it can be known as soon as the instruction is decoded.

**Data Memory Design**
Block RAM on FPGA's usually only support clocked reads which a single cycle core can't use. Instead, a combinational read memory gets built from regular logic instead.


## Adding: lui and auipc

**Design decision: route both through the ALU.**
A new mux in front of ALU input A selects rs1, PC, or 0 (select line: ALUSrcA). This lets the ALU compute both results, so they come out as the ALU result like every other non-load instruction.

| ALUSrcA | ALU input A | Used by |
|---|---|---|
| 00 | rs1 | everything that uses rs1 |
| 01 | PC | auipc |
| 10 | 0 | lui |

**auipc: rd = PC + immU.** ALUSrcA = PC, ALUSrc = immediate (ImmSel = U), ALUControl = add.
**lui: rd = immU.** ALUSrcA = 0, ALUSrc = immediate (ImmSel = U), ALUControl = add, so the ALU computes 0 + immU.

*Why:* every non-load result comes out of the ALU, so no new write-back path is needed and the write-back mux stays 3-to-1. This also simplifies pipelining: forwarding only has to take results from one place (after the ALU), and the pipeline registers don't have to carry extra values to the write-back stage. (Same idea as Y86's SEQ, where irmovq computes valE = 0 + valC.)
*Cost:* the ALUSrcA mux adds a small delay to every instruction that uses the ALU.

**Write-back mux (final):**

| ResultSrc | Write-back value | Used by |
|---|---|---|
| 00 | ALU result | R-type, I-type ALU ops, lui, auipc |
| 01 | Data memory read data | loads |
| 10 | PC + 4 | jal, jalr |

**Control for lui:** ImmSel = U, ALUSrcA = 0, ALUSrc = 1, ALUControl = add, MemWrite = 0, ResultSrc = 00, RegWrite = 1, Branch = 0, Jal = 0, Jalr = 0.
**Control for auipc:** ImmSel = U, ALUSrcA = PC, ALUSrc = 1, ALUControl = add, MemWrite = 0, ResultSrc = 00, RegWrite = 1, Branch = 0, Jal = 0, Jalr = 0.

**Notes for FENCE/ECALL/EBREAK** 
FENCE guarantees memory operations happen in a certain order as seen by other cores or deivces. It matters in multi-core systems, or when caches or buffers can reorder memory accesses. Not super applicable in my single core with simple memory that completes each memory access in order.
ECALL (environment call) is how a program asks the operating system for something, like a system call. EBREAK hands control to a debugger. Both are supposed to trap: stop the current program and jump to a handler. A real trap needs special registers to record where and why it happened. Those are defined in the privileged spec, not in RV32I

## Control Signal Encodings

| Signal | Values |
|---|---|
| ImmSel | I, S, B, U, J (exact bit encoding decided in Milestone 4) |
| ALUSrcA | 00 = rs1, 01 = PC, 10 = 0 |
| ALUSrcB | 0 = rs2, 1 = immediate |
| ALUControl | add, or "funct" = decoded from funct3 (+ bit 30 where valid) |
| ResultSrc | 00 = ALU result, 01 = memory read data, 10 = PC + 4 |
| MemWrite, RegWrite, Branch, Jal, Jalr, Halt, Illegal | 0 or 1 |


## Control Table

| Instruction group | Opcode | ImmSel | ALUSrcA | ALUSrcB | ALUControl | MemWrite | ResultSrc | RegWrite | Branch | Jal | Jalr | Halt | Illegal | MemUnsigned | MemSize |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| R-type | 0110011 | X | 00 | 0 | funct | 0 | 00 | 1 | 0 | 0 | 0 | 0 | see below | X | XX |
| I-type ALU | 0010011 | I | 00 | 1 | funct (bit 30 only for shifts) | 0 | 00 | 1 | 0 | 0 | 0 | 0 | see below | X | XX |
| Loads | 0000011 | I | 00 | 1 | add | 0 | 01 | 1 | 0 | 0 | 0 | 0 | see below | funct3[2] | funct3[1:0] |
| Stores | 0100011 | S | 00 | 1 | add | 1 | XX | 0 | 0 | 0 | 0 | 0 | see below | X | funct3[1:0] |
| Branches | 1100011 | B | XX | X | X | 0 | XX | 0 | 1 | 0 | 0 | 0 | see below | X | XX |
| jal | 1101111 | J | XX | X | X | 0 | 10 | 1 | 0 | 1 | 0 | 0 | 0 | X | XX |
| jalr | 1100111 | I | 00 | 1 | add | 0 | 10 | 1 | 0 | 0 | 1 | 0 | see below | X | XX |
| lui | 0110111 | U | 10 | 1 | add | 0 | 00 | 1 | 0 | 0 | 0 | 0 | 0 | X | XX |
| auipc | 0010111 | U | 01 | 1 | add | 0 | 00 | 1 | 0 | 0 | 0 | 0 | 0 | X | XX |
| fence | 0001111 | X | XX | X | X | 0 | XX | 0 | 0 | 0 | 0 | 0 | see below | X | XX |
| ecall / ebreak | 1110011 | X | XX | X | X | 0 | XX | 0 | 0 | 0 | 0 | 1 if valid | see below | X | XX |
| any other opcode | — | X | XX | X | X | 0 | XX | 0 | 0 | 0 | 0 | 0 | 1 | X | XX |


### Illegal conditions

**Rule:** when Illegal = 1, MemWrite, RegWrite, Branch, Jal, Jalr, and Halt are all forced to 0.
- **R-type** (valid only if):
  - funct3 = 000 or 101: funct7 ∈ {0000000, 0100000}
  - any other funct3: funct7 = 0000000
- **I-type ALU:** (valid ony if):
  - funct3 = 001: funct7 = 0000000 (logic shift)
  - funct3 = 101: funct7 ∈ {0000000, 0100000} (arithmetic shift)
  - any other funct3: always valid (bits 31–25 are part of the immediate)
- **Loads:** funct3 ∈ {011, 110, 111}
- **Stores:** funct3 ∈ {011, 100, 101, 110, 111}
- **Branches:** funct3 ∈ {010, 011}
- **jalr:** funct3 ≠ 000
- **fence:** funct3 ≠ 000
- **ecall / ebreak:** funct3 ≠ 000, or funct12 ∉ {0, 1}


**Rules behind the table:**
- Signals that write state (MemWrite, RegWrite) or change control flow (Branch, Jal, Jalr) are never X. Only mux selects can be X, and only when nothing uses their output.
- ALUControl decodes funct3 only for R-type and I-type ALU. Every other row that uses the ALU forces add, because funct3 means something else there (access width, comparison type) or doesn't exist (lui/auipc).


**Edge case for Milestone 4:** opcode 1110011 is also used by CSR instructions (csrrw, etc.), which aren't in RV32I. Halt should be 1 only when funct3 = 000 and imm = 0 (ecall) or 1 (ebreak); any other instruction with that opcode should set Illegal = 1.


## ALUControl Table

| Operation | bit 30 | funct3 | ALUControl [3:0] |
|---|---|---|---|
| ADD | 0 | 000 | 0000 |
| SUB | 1 | 000 | 1000 |
| SLL | 0 | 001 | 0001 |
| SLT | 0 | 010 | 0010 |
| SLTU | 0 | 011 | 0011 |
| XOR | 0 | 100 | 0100 |
| SRL | 0 | 101 | 0101 |
| SRA | 1 | 101 | 1101 |
| OR | 0 | 110 | 0110 |
| AND | 0 | 111 | 0111 |

**Encoding:** ALUControl = {instr[30], funct3}, in the same order the bits appear in the instruction.
- R-type: ALUControl = {instr[30], funct3} directly.
- I-type ALU: bit 30 is used only for shifts (funct3 = 101); otherwise forced to 0.
- Loads, stores, jalr, lui, auipc: forced to ADD (0000).
- Unused codes: 1001–1100, 1110, 1111.


## Register File: x0 Design Decision

**Read-side zero:** each read port outputs 0 when its address is 0, regardless of storage. No physical x0 register is needed (or synthesis removes it).

*Why:* x0 is an architectural register (the ISA promises it always reads 0), not necessarily a physical one. A read-side check keeps that promise with two small comparators, instead of 32 flip-flops plus startup/reset logic to guarantee they hold 0. It also stays correct even if storage starts with random values, which matters in a real chip (ASIC), where registers power up undefined.

*Tradeoff vs. blocking writes to x0:* write-blocking needs only one comparator but requires x0's storage to be initialized to 0 at startup.

*For Later* Implement real traps: add CSRs and trap handling. That's the bigger job and outside the scope of my project AS OF NOW
