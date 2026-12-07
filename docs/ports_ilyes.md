# Port tables: Ilyes (control unit and core assembly)

## main_decoder (done, combinational)

| Name | Direction | Width | Meaning |
|---|---|---|---|
| opcode | in | 7 | instr[6:0] |
| reg_write | out | 1 | 1 = write rd |
| alu_src_a | out | 1 | 0 = rs1, 1 = PC |
| alu_src_b | out | 1 | 0 = rs2, 1 = immediate |
| mem_write | out | 1 | 1 = store |
| result_src | out | 2 | 00 ALU, 01 memory, 10 PC+4, 11 immediate |
| branch | out | 1 | Conditional branch |
| jal | out | 1 | Jump to PC+imm |
| jalr | out | 1 | Jump to ALU result, bit 0 cleared |
| imm_sel | out | 3 | 000 I, 001 S, 010 B, 011 U, 100 J |
| alu_class | out | 2 | 00 ADD, 01 R-type, 10 I-type ALU |

## alu_decoder (done, combinational)

| Name | Direction | Width | Meaning |
|---|---|---|---|
| alu_class | in | 2 | From main_decoder |
| funct3 | in | 3 | instr[14:12] |
| instr_30 | in | 1 | instr[30] |
| alu_ctrl | out | 4 | ALU_xxx code from riscv_pkg |

## cpu_core (DRAFT, to be confirmed by the team)

Assumes imem and dmem are outside cpu_core.

| Name | Direction | Width | Meaning |
|---|---|---|---|
| clk | in | 1 | System clock, rising edge |
| rst | in | 1 | Synchronous reset, active high |
| en | in | 1 | Proposed for single-step: 0 = CPU holds its state |
| instr | in | 32 | Instruction from imem |
| pc | out | 32 | Address to imem, also used by debug view |
| mem_addr | out | 32 | Address to bus_decoder (ALU result) |
| mem_wdata | out | 32 | Store data (rs2) |
| mem_write | out | 1 | 1 = store |
| mem_rdata | in | 32 | Load data from bus_decoder |

Open questions:
- Where do imem and dmem connect? (Houssem, Wassim)
- Is `en` how single-step works? If yes, pc_reg and regfile writes must respect it, and memory/I/O writes must be blocked while en = 0. (Amani, May, Houssem, Wassim)
