# Port tables: Houssem (register file and memories)

All blocks follow the team conventions in `docs/team_plan.md`: VHDL-93,
`ieee.std_logic_1164` + `ieee.numeric_std` only, 32-bit data buses, one
synchronous active-high `rst`. The data RAM is the only block clocked on the
**falling** edge; the register file is clocked on the rising edge.

Answers to the open questions in `docs/ports_ilyes.md` are at the bottom.

## regfile.vhd (done, rising-edge write)

| Name | Direction | Width | Meaning |
|---|---|---|---|
| clk | in | 1 | System clock, rising edge |
| rst | in | 1 | Synchronous reset, active high: clears all 32 registers |
| en | in | 1 | Single-step enable, 1 = writes allowed (default `'1'`, so an unconnected port behaves normally) |
| reg_write | in | 1 | From `main_decoder`: 1 = write `rd` |
| rs1_addr | in | 5 | `instr[19:15]`, read port 1 address |
| rs2_addr | in | 5 | `instr[24:20]`, read port 2 address |
| rd_addr | in | 5 | `instr[11:7]`, write address |
| wdata | in | 32 | Data written to `rd` (connect the result mux output) |
| rs1_data | out | 32 | Read port 1 data, combinational |
| rs2_data | out | 32 | Read port 2 data, combinational |

Register `x0` is hardwired to zero: reads always return zero and writes to it are
ignored. Reads are combinational, so the two source operands are available in the
same cycle. All registers are pre-initialized to zero and cleared by `rst`.

## imem.vhd (done, asynchronous ROM read)

| Name | Direction | Width | Meaning |
|---|---|---|---|
| addr | in | 32 | Byte address from `pc` |
| instr | out | 32 | Instruction word, combinational |

Generic `init_file : string := ""`: optional text file with one 32-bit hexadecimal
word per line (blank lines and `--` comments are ignored). Missing words stay at
zero, i.e. `x"00000000"`, which the control unit treats as a NOP. The ROM covers
`0x0000_0000`–`0x0000_0FFF` (`addr[11:2]` selects one of 1024 words); addresses
outside that region read as zero. With `init_file = ""` the ROM is all zeros,
which is what Quartus infers at synthesis time (the file reader is inside
`synthesis translate_off` comments). For Quartus, program contents can later be
supplied as a MIF or by replacing the `rom` constant — the interface does not
change.

## dmem.vhd (done, falling-edge write)

| Name | Direction | Width | Meaning |
|---|---|---|---|
| clk | in | 1 | System clock, **falling** edge |
| rst | in | 1 | Synchronous reset, active high, applied on the falling edge |
| en | in | 1 | Single-step enable, 1 = writes allowed (default `'1'`) |
| we | in | 1 | Write enable from `bus_decoder` |
| addr | in | 32 | Byte address (`mem_addr` from the core, via the bus) |
| wdata | in | 32 | Store data (`mem_wdata` via the bus) |
| rdata | out | 32 | Load data (to `bus_decoder` → core `mem_rdata`) |

The RAM covers `0x1000_0000`–`0x1000_0FFF` (`addr[11:2]` selects one of 1024
words). Reads are combinational; writes and reset happen on the falling edge so
a store issued during cycle N is visible to a load in cycle N+1. Addresses outside
the RAM region are ignored (no write, `rdata` = zero), as a safety net for the
bus decoder.

Mapping to the `cpu_core` draft signals: `mem_addr -> addr`,
`mem_wdata -> wdata`, `mem_write -> we` (gated by the bus decoder),
`rdata -> mem_rdata` (selected by the bus decoder).

## Answers to Ilyes's open questions

- **Where do imem and dmem connect?** `imem` is outside `cpu_core`: `pc` drives
  `imem.addr` and `imem.instr` drives `cpu_core.instr` (no `clk`/`rst` needed).
  `dmem` sits behind `bus_decoder`: the core's `mem_*` ports go to the bus
  decoder, which asserts `dmem.we` only for the RAM region and selects
  `dmem.rdata` vs. `io_regs` for `mem_rdata`.
- **Is `en` the single-step signal?** Yes, if the team adopts it: `en = '0'`
  blocks register-file and data-RAM writes (and must block I/O writes in
  `io_regs`). Reset is not gated by `en`, so the state can always be cleared.
  The port has a default of `'1'`, so blocks still work if `en` is left open.
