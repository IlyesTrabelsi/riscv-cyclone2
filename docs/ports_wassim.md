# Port tables: Wassim (bus, I/O and top level)

Board: Terasic DE1, Cyclone II EP2C20F484C7, 50 MHz oscillator.
Items marked **[MAY CHANGE]** depend on a teammate's file that is not committed yet.

## bus_decoder (combinational)
| Name | Direction | Width | Meaning |
|---|---|---|---|
| mem_addr | in | 32 | Address from cpu_core (ALU result) |
| mem_write | in | 1 | 1 = store, from cpu_core |
| en | in | 1 | Single-step enable. 0 = writes blocked. **[MAY CHANGE]** (Ilyes' `en` is a proposal) |
| dmem_we | out | 1 | `mem_write and en and (addr in 0x1000_0xxx)` to dmem |
| io_we | out | 1 | `mem_write and en and (addr in 0x2000_0xxx)` to io_regs |
| dmem_rdata | in | 32 | From dmem |
| io_rdata | in | 32 | From io_regs |
| mem_rdata | out | 32 | Load data to cpu_core. I/O window = io_rdata, RAM window = dmem_rdata, anything else = 0 |

`mem_wdata` is not routed through the decoder; top fans it out to dmem and io_regs.

## io_regs (rising edge, synchronous active-high reset)
| Name | Direction | Width | Meaning |
|---|---|---|---|
| clk | in | 1 | Core clock |
| rst | in | 1 | Synchronous reset, clears LED and segment registers |
| we | in | 1 | From bus_decoder.io_we |
| addr | in | 32 | Byte address; bits [3:2] select the register |
| wdata | in | 32 | Store data |
| rdata | out | 32 | Load data (combinational) |
| sw | in | 10 | Board switches (synchronised inside) |
| led_out | out | 17 | LED register |
| seg_out | out | 16 | 7-segment register |

Register map (base 0x2000_0000):
| Offset | Name | Access | Bits |
|---|---|---|---|
| +0x0 | LED | R/W | [9:0] LEDR[9:0], [16:10] LEDG[6:0] |
| +0x4 | SWITCH | R | [9:0] SW[9:0] (writes ignored) |
| +0x8 | SEGMENT | R/W | [15:0] four hex digits, HEX0 = bits [3:0] |

## top (board pins)
| Name | Direction | Width | Meaning |
|---|---|---|---|
| CLOCK_50 | in | 1 | 50 MHz oscillator |
| KEY | in | 4 | Active low. KEY0 reset, KEY1 step, KEY2 run/step toggle, KEY3 display view |
| SW | in | 10 | Readable at 0x2000_0004 |
| LEDR | out | 10 | LED register [9:0] |
| LEDG | out | 8 | [6:0] LED register [16:10]; [7] = step mode on |
| HEX0..HEX3 | out | 7 each | Active low, bit 0 = segment a |

Generics: `INIT_FILE` (imem program, "" = built-in), `DIV_LOG2` (core clock = 50 MHz / 2^n, default 2 = 12.5 MHz), `DEBOUNCE_BITS`.

7-segment view (KEY3 cycles): 0 = SEGMENT register, 1 = PC[15:0], 2 = instr[15:0], 3 = instr[31:16].

## Connections assumed in top.vhd
| Instance | Connection | Status |
|---|---|---|
| cpu_core | clk, rst, en, instr, pc, mem_addr, mem_wdata, mem_write, mem_rdata | **[MAY CHANGE]** draft port table of Ilyes |
| imem | addr = pc, instr = instr | **[MAY CHANGE]** imem is asynchronous and uses pc, not pc_next as the plan said |
| dmem | clk, rst, en, we = dmem_we, addr = mem_addr, wdata = mem_wdata, rdata | matches Houssem's file |
| debug view | local code in top.vhd | **[MAY CHANGE]** replace with Amani's debug_unit |

## Single-step timing
`en` comes from registers on the rising edge. In step mode a KEY1 press makes `en` high for exactly one core cycle,
so the CPU advances once, the dmem falling-edge write happens once, and the io_regs rising-edge write happens once.
`en` is forced to 1 while `rst` = 1 so all blocks can reset in step mode.
