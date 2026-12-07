library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.riscv_pkg.all;

entity alu is
  port (
    a        : in  std_logic_vector(31 downto 0);
    b        : in  std_logic_vector(31 downto 0);
    alu_ctrl : in  std_logic_vector(3 downto 0);
    enable   : in  std_logic;
    result   : out std_logic_vector(31 downto 0)
  );
end entity;

architecture rtl of alu is
  signal res : std_logic_vector(31 downto 0);
begin
  process (a, b, alu_ctrl, enable)
    variable ua, ub : unsigned(31 downto 0);
    variable sa, sb : signed(31 downto 0);
    variable shamt  : natural range 0 to 31;
  begin
    res <= (others => '0');

    if enable = '1' then
      ua    := unsigned(a);
      ub    := unsigned(b);
      sa    := signed(a);
      sb    := signed(b);
      shamt := to_integer(unsigned(b(4 downto 0)));

      case alu_ctrl is
        when ALU_ADD  => res <= std_logic_vector(ua + ub);
        when ALU_SUB  => res <= std_logic_vector(ua - ub);
        when ALU_AND  => res <= a and b;
        when ALU_OR   => res <= a or b;
        when ALU_XOR  => res <= a xor b;
        when ALU_SLT  =>
          if sa < sb then res <= x"00000001"; else res <= x"00000000"; end if;
        when ALU_SLTU =>
          if ua < ub then res <= x"00000001"; else res <= x"00000000"; end if;
        when ALU_SLL  => res <= std_logic_vector(shift_left(ua, shamt));
        when ALU_SRL  => res <= std_logic_vector(shift_right(ua, shamt));
        when ALU_SRA  => res <= std_logic_vector(shift_right(sa, shamt));
        when others   => res <= (others => '0');
      end case;
    end if;
  end process;

  result <= res;
end architecture;

