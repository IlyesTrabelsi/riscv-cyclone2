# Control table (single-cycle RV32I)

Owner: Ilyes. Draft for group review.
x means "don't care". In VHDL, set every don't care to 0.

## Control signals (outputs of main_decoder)

| Signal | Width | Meaning |
|---|---|---|
| reg_write | 1 | 1 = write the result into register rd |
| alu_src_a | 1 | 0 = rs1, 1 = PC |
| alu_src_b | 1 | 0 = rs2, 1 = immediate |
| mem_write | 1 | 1 = store to data RAM / bus (SW) |
| result_src | 2 | Value written to rd: 00 = ALU result, 01 = memory read data, 10 = PC+4, 11 = immediate (LUI) |
| branch | 1 | Conditional branch: the PC block jumps to PC+imm if take_branch = 1 |
| jal | 1 | Unconditional jump to PC+imm |
| jalr | 1 | Unconditional jump to the ALU result (rs1+imm) with bit 0 cleared |
| imm_sel | 3 | Immediate format: 000 = I, 001 = S, 010 = B, 011 = U, 100 = J |
| alu_class | 2 | 00 = force ADD, 01 = R-type (use funct3 and bit 30), 10 = I-type ALU (use funct3) |

## Main decoder: opcode to signals

| Instruction group | Opcode | reg_write | alu_src_a | alu_src_b | mem_write | result_src | branch | jal | jalr | imm_sel | alu_class |
|---|---|---|---|---|---|---|---|---|---|---|---|
| R-type (ADD, SUB, AND, OR, XOR, SLT, SLTU, SLL, SRL, SRA) | 0110011 | 1 | rs1 | rs2 | 0 | ALU | 0 | 0 | 0 | x | 01 |
| I-type ALU (ADDI, SLTI, SLTIU, XORI, ORI, ANDI, SLLI, SRLI, SRAI) | 0010011 | 1 | rs1 | imm | 0 | ALU | 0 | 0 | 0 | I | 10 |
| LW | 0000011 | 1 | rs1 | imm | 0 | MEM | 0 | 0 | 0 | I | 00 |
| SW | 0100011 | 0 | rs1 | imm | 1 | x | 0 | 0 | 0 | S | 00 |
| Branches (BEQ, BNE, BLT, BGE, BLTU, BGEU) | 1100011 | 0 | x | x | 0 | x | 1 | 0 | 0 | B | 00 |
| JAL | 1101111 | 1 | x | x | 0 | PC4 | 0 | 1 | 0 | J | 00 |
| JALR | 1100111 | 1 | rs1 | imm | 0 | PC4 | 0 | 0 | 1 | I | 00 |
| LUI | 0110111 | 1 | x | x | 0 | IMM | 0 | 0 | 0 | U | 00 |
| AUIPC | 0010111 | 1 | PC | imm | 0 | ALU | 0 | 0 | 0 | U | 00 |
| Any other opcode | other | 0 | x | x | 0 | x | 0 | 0 | 0 | x | 00 |

An unknown opcode must do nothing (no register write, no store, no jump), so it acts as a NOP.

## ALU decoder: funct3 and bit 30 to ALU code

| funct3 | R-type (alu_class 01) | I-type ALU (alu_class 10) |
|---|---|---|
| 000 | ADD if instr[30] = 0, SUB if instr[30] = 1 | ADD (always) |
| 001 | SLL | SLL |
| 010 | SLT | SLT |
| 011 | SLTU | SLTU |
| 100 | XOR | XOR |
| 101 | SRL if instr[30] = 0, SRA if instr[30] = 1 | SRL if instr[30] = 0, SRA if instr[30] = 1 |
| 110 | OR | OR |
| 111 | AND | AND |

alu_class 00 always gives ALU_ADD. The ALU codes are the ones in riscv_pkg.vhd.
