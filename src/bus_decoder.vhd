-- bus_decoder.vhd : memory-mapped bus decoder (purely combinational)
-- Owner: Wassim. See docs/ports_wassim.md.
-- VHDL-93, ieee.std_logic_1164 only.
--
-- Routes the CPU data port (mem_addr / mem_write / mem_rdata) to the data RAM
-- and to the board I/O registers.
--
-- Memory map (frozen, see docs/team_plan.md):
--   0x0000_0000  4 KB  Instruction ROM  (fetch only, not reachable from here)
--   0x1000_0000  4 KB  Data RAM
--   0x2000_0000  4 KB  Board I/O (LEDs +0x0, switches +0x4, 7-segment +0x8)
--
-- The write data bus (mem_wdata) is NOT routed through this block: top.vhd
-- fans it out directly to dmem and io_regs. Only the write ENABLES are decoded.
--
-- [MAY CHANGE after Walid posts riscv_pkg.vhd with map constants]:
--   DMEM_BASE / IO_BASE below are local copies. If the package gets
--   MEM_xxx_BASE constants, switch to those.
-- [MAY CHANGE after Ilyes confirms cpu_core ports]:
--   "en" (single-step) is still a proposal in docs/ports_ilyes.md.

library ieee;
use ieee.std_logic_1164.all;

entity bus_decoder is
    port (
        mem_addr   : in  std_logic_vector(31 downto 0); -- from cpu_core (ALU result)
        mem_write  : in  std_logic;                     -- from cpu_core, 1 = store
        en         : in  std_logic;                     -- single-step enable, 0 = block writes
        dmem_we    : out std_logic;                     -- to dmem.we
        io_we      : out std_logic;                     -- to io_regs.we
        dmem_rdata : in  std_logic_vector(31 downto 0); -- from dmem.rdata
        io_rdata   : in  std_logic_vector(31 downto 0); -- from io_regs.rdata
        mem_rdata  : out std_logic_vector(31 downto 0)  -- to cpu_core (load data)
    );
end entity bus_decoder;

architecture rtl of bus_decoder is
    constant DMEM_BASE : std_logic_vector(31 downto 12) := x"10000";
    constant IO_BASE   : std_logic_vector(31 downto 12) := x"20000";

    signal sel_dmem : std_logic;
    signal sel_io   : std_logic;
begin

    sel_dmem <= '1' when mem_addr(31 downto 12) = DMEM_BASE else '0';
    sel_io   <= '1' when mem_addr(31 downto 12) = IO_BASE   else '0';

    -- Writes only happen when the CPU is allowed to advance (en = 1).
    dmem_we <= mem_write and en and sel_dmem;
    io_we   <= mem_write and en and sel_io;

    -- Read mux. Unmapped addresses (including the ROM window: loads from the
    -- ROM are not supported) read as zero.
    mem_rdata <= io_rdata   when sel_io   = '1' else
                 dmem_rdata when sel_dmem = '1' else
                 (others => '0');

end architecture rtl;
