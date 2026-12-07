-- io_regs.vhd : board I/O registers at 0x2000_0000 (bus window decoded outside)
-- Owner: Wassim. See docs/ports_wassim.md.
-- VHDL-93, ieee.std_logic_1164 + ieee.numeric_std only.
--
-- Register map (word offsets inside the I/O window):
--   +0x0  LED      R/W  bits [9:0]  -> red LEDs LEDR[9:0]
--                       bits [16:10]-> green LEDs LEDG[6:0]
--                       (LEDG[7] is driven by top.vhd as step-mode indicator)
--   +0x4  SWITCH   R    bits [9:0]  = SW[9:0] (synchronised), upper bits 0
--                       writes are ignored
--   +0x8  SEGMENT  R/W  bits [15:0] = four hex digits shown on HEX3..HEX0
--                       (HEX0 = bits [3:0])
-- Any other offset reads as zero and ignores writes.
--
-- Timing: single clock, RISING edge, synchronous active-high reset.
-- The write enable "we" already includes the single-step enable (done in
-- bus_decoder), so a store happens exactly once per executed instruction.
-- Reads are combinational (no wait state).
--
-- [MAY CHANGE after Walid's test programs are written]: the register layout
-- (e.g. wider LED field, 32-bit segment value) is easy to change if the
-- software side needs it.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity io_regs is
    port (
        clk      : in  std_logic;                      -- system clock, rising edge
        rst      : in  std_logic;                      -- synchronous, active high
        we       : in  std_logic;                      -- from bus_decoder.io_we
        addr     : in  std_logic_vector(31 downto 0);  -- byte address (mem_addr)
        wdata    : in  std_logic_vector(31 downto 0);  -- store data (mem_wdata)
        rdata    : out std_logic_vector(31 downto 0);  -- load data
        sw       : in  std_logic_vector(9 downto 0);   -- board switches (asynchronous)
        led_out  : out std_logic_vector(16 downto 0);  -- LED register
        seg_out  : out std_logic_vector(15 downto 0)   -- 7-segment register
    );
end entity io_regs;

architecture rtl of io_regs is
    signal led_reg : std_logic_vector(16 downto 0) := (others => '0');
    signal seg_reg : std_logic_vector(15 downto 0) := (others => '0');
    signal sw_s1   : std_logic_vector(9 downto 0)  := (others => '0');
    signal sw_s2   : std_logic_vector(9 downto 0)  := (others => '0');
begin

    process (clk)
    begin
        if rising_edge(clk) then
            sw_s1 <= sw;       -- two-flop synchroniser for the switches
            sw_s2 <= sw_s1;
            if rst = '1' then
                led_reg <= (others => '0');
                seg_reg <= (others => '0');
            elsif we = '1' then
                case addr(3 downto 2) is
                    when "00"   => led_reg <= wdata(16 downto 0);
                    when "10"   => seg_reg <= wdata(15 downto 0);
                    when others => null;   -- +0x4 (switches) is read-only
                end case;
            end if;
        end if;
    end process;

    process (addr, led_reg, sw_s2, seg_reg)
    begin
        rdata <= (others => '0');
        case addr(3 downto 2) is
            when "00"   => rdata(16 downto 0) <= led_reg;
            when "01"   => rdata(9 downto 0)  <= sw_s2;
            when "10"   => rdata(15 downto 0) <= seg_reg;
            when others => null;
        end case;
    end process;

    led_out <= led_reg;
    seg_out <= seg_reg;

end architecture rtl;
