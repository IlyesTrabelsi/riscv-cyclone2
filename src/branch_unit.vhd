library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity branch_unit is
  port (
    rs1_val     : in  std_logic_vector(31 downto 0);
    rs2_val     : in  std_logic_vector(31 downto 0);
    funct3      : in  std_logic_vector(2 downto 0);
    branch      : in  std_logic;   -- '1' si l'instruction est un branchement
    take_branch : out std_logic
  );
end entity;

architecture rtl of branch_unit is
begin
  process (rs1_val, rs2_val, funct3, branch)
    variable cond : std_logic;
  begin
    cond := '0';
    case funct3 is
      when "000" =>  -- BEQ
        if rs1_val = rs2_val then cond := '1'; end if;
      when "001" =>  -- BNE
        if rs1_val /= rs2_val then cond := '1'; end if;
      when "100" =>  -- BLT
        if signed(rs1_val) < signed(rs2_val) then cond := '1'; end if;
      when "101" =>  -- BGE
        if signed(rs1_val) >= signed(rs2_val) then cond := '1'; end if;
      when "110" =>  -- BLTU
        if unsigned(rs1_val) < unsigned(rs2_val) then cond := '1'; end if;
      when "111" =>  -- BGEU
        if unsigned(rs1_val) >= unsigned(rs2_val) then cond := '1'; end if;
      when others =>
        cond := '0';
    end case;
    take_branch <= cond and branch;
  end process;
end architecture;
