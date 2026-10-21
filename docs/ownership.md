# File ownership

The owner is responsible for a file: they keep it correct, keep its port table up to date, and answer questions about it. Anyone may fix a small obvious mistake (typo, wrong width) if the commit message says what changed and the owner is told. Changes to behavior or ports go through the owner.

| Block | Files | Owner |
|---|---|---|
| Program counter and next-PC logic | pc_reg.vhd | May |
| Immediate unit | imm_gen.vhd | May |
| ALU | alu.vhd | Amani |
| Branch unit | branch_unit.vhd | Amani |
| Debug view | debounce.vhd, seg7_decoder.vhd, debug_unit.vhd | Amani |
| Control unit | main_decoder.vhd, alu_decoder.vhd | Ilyes |
| Core assembly | cpu_core.vhd | Ilyes |
| Register file | regfile.vhd | Houssem |
| Instruction ROM | imem.vhd | Houssem |
| Data RAM | dmem.vhd | Houssem |
| Bus decoder | bus_decoder.vhd | Wassim |
| Board I/O registers | io_regs.vhd | Wassim |
| Top level, clock, reset, pins | top.vhd, Quartus project files | Wassim |
| Package, testbenches, test programs, scripts, docs | riscv_pkg.vhd, tb/, sw/, docs/ | Walid |

## Review partners

Amani and May, Ilyes and Walid, Houssem and Wassim.
