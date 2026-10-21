# RISC-V Cyclone II Processor Project

## Project goal

Implement a RISC-V processor in VHDL and run it on a Cyclone II FPGA.

## Team conventions

1. **Clock:** One clock, `clk`, on the rising edge. The data RAM is the only exception and operates on the falling edge.
2. **Reset:** One synchronous, active-high reset, `rst`.
3. **Data buses:** All data buses are `std_logic_vector(31 downto 0)`, with the most significant bit on the left.
4. **Signal and file naming:** Use the same signal name at both ends of a connection (for example, `pc_next`). The file name must match the VHDL entity name.
5. **VHDL standard and libraries:** Use VHDL-93 and `ieee.numeric_std` only.

## Repository structure

- `src/` — Processor VHDL source files
- `tb/` — Testbenches
- `sw/` — RISC-V test programs
- `quartus/` — Quartus project and FPGA configuration
- `docs/` — Architecture and design documentation
