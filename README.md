# RISC-V Cyclone II Processor Project

A single-cycle RISC-V (RV32I) processor written in VHDL and run on a Cyclone II FPGA card. Group project for the VHDL course, built by a team of six in 12 weeks with Quartus II 13.0 and ModelSim-Altera.

## The processor

- Single-cycle design: every instruction completes in one clock cycle.
- RV32I without byte and halfword memory access (LB, LH, LBU, LHU, SB, SH) and without the system instructions (FENCE, ECALL, EBREAK). That is 31 instructions.
- Separate instruction ROM and data RAM, with memory-mapped I/O. Loads and stores go through a bus decoder.
- Demo features: single-step debug view of the PC and current instruction on the 7-segment displays, plus LEDs and switches.

Proposed memory map (frozen at the end of week 1):

| Region | Start address | Size |
|---|---|---|
| Instruction ROM | 0x0000_0000 | 4 KB |
| Data RAM | 0x1000_0000 | 4 KB |
| Board I/O | 0x2000_0000 | 4 KB |

## Team

| Person | Role |
|---|---|
| Amani | Execution (ALU, branch unit) and debug view |
| May | Program counter and immediate unit |
| Ilyes | Control unit and core assembly |
| Houssem | Register file and memories |
| Wassim | Bus, I/O and top level |
| Walid | Verification and software |

The full block-by-block list is in [docs/ownership.md](docs/ownership.md). The complete plan is in [docs/team_plan.md](docs/team_plan.md).

## Repository structure

- `src/`: processor VHDL source files
- `tb/`: testbenches
- `sw/`: RISC-V test programs
- `quartus/`: Quartus project and FPGA configuration
- `docs/`: architecture and design documentation

## Team conventions

1. **Clock:** one clock, `clk`, on the rising edge. The data RAM is the only exception and operates on the falling edge.
2. **Reset:** one synchronous, active-high reset, `rst`.
3. **Data buses:** all data buses are `std_logic_vector(31 downto 0)`, with the most significant bit on the left.
4. **Signal and file naming:** use the same signal name at both ends of a connection (for example, `pc_next`). The file name must match the VHDL entity name.
5. **VHDL standard and libraries:** VHDL-93 and `ieee.numeric_std` only.

## Working rules

- Only edit the files you own. Tell the owner about mistakes in other files, or fix them only if tiny and say what you changed in the commit message.
- Write your port tables (name, direction, width, meaning) in `docs/ports_<yourname>.md` before coding.
- A block is done when its testbench passes and its review partner has read it.
- Commit only source files (`.vhd`, `.qpf`, `.qsf`, `.sdc`, `.mif`, scripts), never generated Quartus folders.
