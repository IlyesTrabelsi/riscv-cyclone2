library ieee;
use ieee.std_logic_1164.all;

entity debug_unit is
  port (
    clk      : in  std_logic;
    btn_step : in  std_logic;
    sw_run   : in  std_logic;
    sw_sel   : in  std_logic;
    pc       : in  std_logic_vector(31 downto 0);
    instr    : in  std_logic_vector(31 downto 0);
    enable   : out std_logic;
    hex_out  : out std_logic_vector(55 downto 0) --8 afficheur
  );
end entity;

architecture rtl of debug_unit is
  signal step_pulse : std_logic;
  signal shown      : std_logic_vector(31 downto 0);
begin
  u_deb : entity work.debounce
    generic map (CNT_MAX => 500000, ACTIVE_LOW => true)
    port map (clk => clk, btn_in => btn_step,
              btn_out => open, pulse => step_pulse);

  enable <= sw_run or step_pulse;
  shown  <= instr when sw_sel = '1' else pc;

  gen_digits : for i in 0 to 7 generate
    u_seg : entity work.seg7_decoder
      port map (hex => shown(4*i+3 downto 4*i),
                seg => hex_out(7*i+6 downto 7*i));
  end generate;
end architecture;
