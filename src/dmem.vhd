-- dmem.vhd : 4 KB data RAM at 0x1000_0000 - 0x1000_0FFF
-- Owner: Houssem. See docs/ports_houssem.md.
-- VHDL-93, ieee.std_logic_1164 + ieee.numeric_std only.
-- Both the read (into ram_q) and the write happen on the FALLING edge of clk.
-- There is deliberately no reset on the array: resets and asynchronous reads
-- prevent Quartus from inferring M4K blocks. The rst port is kept for the
-- common interface and is ignored; RAM content is zero at power up.
--
-- Quartus 13 / Cyclone II verification: this style infers 32 RAM segments
-- (8 M4K blocks) and 7 logic cells.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity dmem is
    port (
        clk   : in  std_logic;                     -- system clock, falling edge
        rst   : in  std_logic;                     -- kept for interface, not used
        en    : in  std_logic := '1';              -- single-step enable: 1 = writes allowed
        we    : in  std_logic;                     -- write enable from bus_decoder
        addr  : in  std_logic_vector(31 downto 0); -- byte address (mem_addr via bus)
        wdata : in  std_logic_vector(31 downto 0); -- store data (mem_wdata via bus)
        rdata : out std_logic_vector(31 downto 0)  -- registered load data
    );
end entity dmem;

architecture rtl of dmem is

    constant RAM_WORDS : natural := 1024;                     -- 4 KB = 1024 words
    constant RAM_BASE  : std_logic_vector(31 downto 12) := x"10000";
    type ram_t is array (0 to RAM_WORDS - 1) of std_logic_vector(31 downto 0);
    signal ram : ram_t := (others => (others => '0'));
    signal ram_q : std_logic_vector(31 downto 0) := (others => '0');

    function index_of(a : std_logic_vector(31 downto 0)) return natural is
    begin
        return to_integer(unsigned(a(11 downto 2)));
    end function;

begin

    -- Registered read output: valid in the second half of the cycle, after the
    -- falling edge, and held until the next falling edge. The address-window
    -- selection is outside the clocked process so the RAM read stays a plain
    -- synchronous read, which is what Quartus needs to infer M4K blocks.
    rdata <= ram_q when addr(31 downto 12) = RAM_BASE
             else (others => '0');

    process (clk)
    begin
        if falling_edge(clk) then
            -- Read-before-write: a store does not change the value captured
            -- on the same edge, which is what M4K inference expects.
            ram_q <= ram(index_of(addr));
            if we = '1' and en = '1' and addr(31 downto 12) = RAM_BASE then
                ram(index_of(addr)) <= wdata;
            end if;
        end if;
    end process;

end architecture rtl;
