# Port tables: Houssem (register file and memories)

All blocks follow the team conventions in `docs/team_plan.md`: VHDL-93,
`ieee.std_logic_1164` + `ieee.numeric_std` only, 32-bit data buses, one
synchronous active-high `rst`. The data RAM is the only block clocked on the
**falling** edge and has no `rst` port (see below); the register file is clocked
on the rising edge and still has `rst`.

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

Generic `init_file : string := ""` chooses how the program is supplied:

- **Empty (default):** the `PROGRAM` constant declared inside `imem.vhd` is used.
  Edit those 32-bit words directly in the source. This works in both simulation
  and synthesis.
- **Non-empty:** a Memory Initialization File (`.mif`) is used. Quartus 13 reads
  it at synthesis through `attribute ram_init_file of rom_f : signal is
  init_file;`; GHDL parses the *same* file at simulation start with `std.textio`.
  Required format: `DEPTH = 1024;`, `WIDTH = 32;`, `ADDRESS_RADIX = HEX;`,
  `DATA_RADIX = HEX;`, then one `NNN : WWWWWWWW;` line per word. Blank lines and
  `--` comments are allowed; unwritten words stay zero. Example:
  `tb/imem_program.mif`.

The ROM covers `0x0000_0000`–`0x0000_0FFF` (`addr[11:2]` selects one of 1024
words); addresses outside that region read as zero. Zero words decode as NOP.

Quartus 13 detail: the ROM signal must have **no default initializer**, otherwise
Quartus generates its own all-zero MIF and ignores `ram_init_file`. The GHDL file
reader is wrapped in `synthesis translate_off/on` comments so Quartus strips it.
Verified with `quartus_map` on EP2C35F672C6: both modes build the ROM correctly.

Because the read is asynchronous, Quartus 13 reports "uninferred RAM logic" and
builds the ROM from logic elements, not M4K blocks (Cyclone II M4K requires a
registered read). Keeping `imem` asynchronous was a team decision, so no `clk`
port was added. If an M4K ROM is wanted later, add a `clk` input and register
`instr` on the rising edge.

### Built-in demo program (default `PROGRAM` / `tb/imem_program.mif`)

The constant program now performs real I/O so the DE1 board shows activity:

| # | Instruction | Effect |
|---|---|---|
| 0 | `lui x1,0x20000` | `x1` = I/O base `0x2000_0000` |
| 1 | `addi x2,x0,0` | counter = 0 |
| 2 | `lw x3,4(x1)` | read `SW[9:0]` from `0x2000_0004` |
| 3 | `or x3,x3,x2` | combine switches with counter |
| 4 | `sw x3,0(x1)` | write LED register (`LEDR`/`LEDG`) |
| 5 | `addi x2,x2,1` | counter++ |
| 6 | `sw x2,8(x1)` | write SEGMENT register (`HEX3..HEX0`) |
| 7 | `beq x0,x0,-20` | jump back to #2, forever |

So with no switches moved, the LEDs count up and HEX0..HEX3 (view 0) show the
same counter; moving the switches ORs their bits into the LEDs. KEY3 still
cycles to PC/instruction views. The MIF version of the same program is
`tb/imem_program.mif`; it passes with `-ginit_file=...`.

Quartus 13 verification on EP2C20F484C7 with this program: 0 errors,
32 RAM segments (the RAM is no longer synthesized away), 1483 logic cells,
and no stuck-at-GND or unused-pin warnings.

## dmem.vhd (done, falling-edge registered read and write)

| Name | Direction | Width | Meaning |
|---|---|---|---|
| clk | in | 1 | System clock, **falling** edge |
| en | in | 1 | Single-step enable, 1 = writes allowed (default `'1'`) |
| we | in | 1 | Write enable from `bus_decoder` |
| addr | in | 32 | Byte address (`mem_addr` from the core, via the bus) |
| wdata | in | 32 | Store data (`mem_wdata` via the bus) |
| rdata | out | 32 | Registered load data (`ram_q`, to `bus_decoder` → `mem_rdata`) |

The RAM covers `0x1000_0000`–`0x1000_0FFF` (`addr[11:2]` selects one of 1024
words). On every falling edge `ram_q` captures `ram(index_of(addr))` and a store
writes `wdata` at the same edge. Read-before-write means a store does not change
the value captured on that edge. The registered `rdata` is valid in the second
half of the cycle, before the next rising edge where the core writes `rd`, so it
still fits the single-cycle timing. Addresses outside the RAM region are ignored
(no write) and `rdata` is zero, as a safety net for the bus decoder. The
address-window selection is outside the clocked process so the RAM read stays a
plain synchronous read.

There is **no reset port and no reset on the array**: contents are zero at power
up (or from a MIF if one is added later). This is required for block-RAM
inference. Quartus 13 / Cyclone II verification (`quartus_map`, EP2C35F672C6):
this version infers an `altsyncram` using **32 RAM segments (8 M4K blocks)**. The
previous asynchronous-read/reset version used about 55,700 logic cells and no
RAM blocks.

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
  `io_regs`). The register file reset is not gated by `en`, so registers can
  always be cleared; `dmem` has no reset port and powers up with zero contents.
  The port has a default of `'1'`, so blocks still work if `en` is left open.

## Viewing the testbenches as waveforms (GHDL + GTKWave)

`tb/run_houssem.sh` now dumps every signal of each testbench to
`tb/waves/<tb>.ghw` (GHDL's native format) and `tb/waves/<tb>.vcd` while the
simulations run. Install GTKWave (`sudo apt install gtkwave`) and open a file:

```sh
gtkwave tb/waves/tb_regfile.ghw
gtkwave tb/waves/tb_imem.ghw
gtkwave tb/waves/tb_dmem.ghw
```

In GTKWave, expand `tb_<name>` → `dut` in the left signal tree, select signals
(e.g. `clk`, `rst`, `we`, `addr`, `wdata`, `rdata`, or the `regs`/`ram`/`rom`
arrays) and double-click them to insert into the waveform pane. Use `Z` to zoom
in, `Shift+Z` to zoom out, and `F` to fit the whole simulation. Alternative: use
the `.vcd` files if your viewer does not read GHW.

For a one-off dump without the script (from a directory with the analysed work
library):

```sh
ghdl -r --std=93 tb_dmem --assert-level=error --wave=tb_dmem.ghw --vcd=tb_dmem.vcd
ghdl -r --std=93 tb_imem --assert-level=error -ginit_file=../tb/imem_program.mif \
    --wave=tb_imem.ghw
```

Useful extra GHDL options: `--stop-time=50ns` (limit the trace),
`--vcdgz=file.vcd.gz` (compressed VCD), and `--write-wave-opt=opt.txt` /
`--read-wave-opt=opt.txt` to save/select which signals get dumped.
