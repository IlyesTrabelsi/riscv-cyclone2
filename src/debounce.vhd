library ieee;
use ieee.std_logic_1164.all;

entity debounce is
  generic (
    CNT_MAX    : natural := 500000;  -- 10 ms a 50 MHz
    ACTIVE_LOW : boolean := true -- bouton active a l état bas
  );
  port (
    clk     : in  std_logic;
    btn_in  : in  std_logic;
    btn_out : out std_logic;
    pulse   : out std_logic
  );
end entity;

architecture rtl of debounce is
  signal raw, sync0, sync1 : std_logic := '0';
  signal stable, prev      : std_logic := '0';
  signal cnt               : natural range 0 to CNT_MAX := 0;
begin
  raw <= not btn_in when ACTIVE_LOW else btn_in;

  process (clk)
  begin
    if rising_edge(clk) then
      sync0 <= raw;
      sync1 <= sync0;

      if sync1 /= stable then
        if cnt = CNT_MAX then
          stable <= sync1;
          cnt    <= 0;
        else
          cnt <= cnt + 1;
        end if;
      else
        cnt <= 0;
      end if;

      prev <= stable;
    end if;
  end process;

  btn_out <= stable;
  pulse   <= stable and not prev;
end architecture;
