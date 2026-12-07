-- regfile.vhd : 32 x 32-bit register file for the RV32I core
-- Owner: Houssem. See docs/ports_houssem.md.
-- VHDL-93, ieee.std_logic_1164 + ieee.numeric_std only.
-- Writes happen on the rising edge of clk (synchronous, active-high rst).
-- Register x0 is hardwired to zero: reads return zero and writes are ignored.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity regfile is
    port (
        clk       : in  std_logic;                     -- system clock, rising edge
        rst       : in  std_logic;                     -- synchronous reset, active high
        en        : in  std_logic := '1';              -- single-step enable: 1 = writes allowed
        reg_write : in  std_logic;                     -- from main_decoder
        rs1_addr  : in  std_logic_vector(4 downto 0);  -- instr[19:15]
        rs2_addr  : in  std_logic_vector(4 downto 0);  -- instr[24:20]
        rd_addr   : in  std_logic_vector(4 downto 0);  -- instr[11:7]
        wdata     : in  std_logic_vector(31 downto 0); -- result written to rd
        rs1_data  : out std_logic_vector(31 downto 0);
        rs2_data  : out std_logic_vector(31 downto 0)
    );
end entity regfile;

architecture rtl of regfile is

    type reg_array_t is array (0 to 31) of std_logic_vector(31 downto 0);
    signal regs : reg_array_t := (others => (others => '0'));

begin

    -- Combinational reads; x0 is hardwired to zero.
    rs1_data <= (others => '0') when rs1_addr = "00000"
                else regs(to_integer(unsigned(rs1_addr)));
    rs2_data <= (others => '0') when rs2_addr = "00000"
                else regs(to_integer(unsigned(rs2_addr)));

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                regs <= (others => (others => '0'));
            elsif reg_write = '1' and en = '1' and rd_addr /= "00000" then
                regs(to_integer(unsigned(rd_addr))) <= wdata;
            end if;
        end if;
    end process;

end architecture rtl;
