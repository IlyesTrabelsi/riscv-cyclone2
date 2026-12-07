-- dmem.vhd : 4 KB data RAM at 0x1000_0000 - 0x1000_0FFF
-- Owner: Houssem. See docs/ports_houssem.md.
-- VHDL-93, ieee.std_logic_1164 + ieee.numeric_std only.
-- Team convention: the data RAM is the only block clocked on the falling edge.
-- Reads are combinational, so a store in cycle N is visible to a load in N+1.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity dmem is
    port (
        clk   : in  std_logic;                     -- system clock, falling edge
        rst   : in  std_logic;                     -- synchronous reset, active high
        en    : in  std_logic := '1';              -- single-step enable: 1 = writes allowed
        we    : in  std_logic;                     -- write enable from bus_decoder
        addr  : in  std_logic_vector(31 downto 0); -- byte address (mem_addr via bus)
        wdata : in  std_logic_vector(31 downto 0); -- store data (mem_wdata via bus)
        rdata : out std_logic_vector(31 downto 0)  -- load data (to bus_decoder)
    );
end entity dmem;

architecture rtl of dmem is

    constant RAM_WORDS : natural := 1024;                     -- 4 KB = 1024 words
    constant RAM_BASE  : std_logic_vector(31 downto 12) := x"10000";
    type ram_t is array (0 to RAM_WORDS - 1) of std_logic_vector(31 downto 0);
    signal ram : ram_t := (others => (others => '0'));

    function index_of(a : std_logic_vector(31 downto 0)) return natural is
    begin
        return to_integer(unsigned(a(11 downto 2)));
    end function;

begin

    rdata <= (others => '0') when addr(31 downto 12) /= RAM_BASE
             else ram(index_of(addr));

    process (clk)
    begin
        if falling_edge(clk) then
            if rst = '1' then
                ram <= (others => (others => '0'));
            elsif we = '1' and en = '1' and addr(31 downto 12) = RAM_BASE then
                ram(index_of(addr)) <= wdata;
            end if;
        end if;
    end process;

end architecture rtl;
