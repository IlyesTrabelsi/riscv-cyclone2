-- alu_decoder.vhd : picks the ALU operation (see control_table.md)
-- Owner: Ilyes. Purely combinational, VHDL-93.

library ieee;
use ieee.std_logic_1164.all;
use work.riscv_pkg.all;

entity alu_decoder is
    port (
        alu_class : in  std_logic_vector(1 downto 0);  -- 00 ADD, 01 R-type, 10 I-type
        funct3    : in  std_logic_vector(2 downto 0);  -- instruction bits [14:12]
        instr_30  : in  std_logic;                     -- instruction bit 30
        alu_ctrl  : out std_logic_vector(3 downto 0)   -- ALU_xxx code from riscv_pkg
    );
end entity alu_decoder;

architecture rtl of alu_decoder is
begin

    process (alu_class, funct3, instr_30)
    begin
        alu_ctrl <= ALU_ADD;  -- default, also used by class 00

        if alu_class = "01" or alu_class = "10" then
            case funct3 is
                when "000" =>
                    -- SUB exists only for R-type: in ADDI, bit 30 is part of the immediate
                    if alu_class = "01" and instr_30 = '1' then
                        alu_ctrl <= ALU_SUB;
                    end if;
                when "001" => alu_ctrl <= ALU_SLL;
                when "010" => alu_ctrl <= ALU_SLT;
                when "011" => alu_ctrl <= ALU_SLTU;
                when "100" => alu_ctrl <= ALU_XOR;
                when "101" =>
                    if instr_30 = '1' then
                        alu_ctrl <= ALU_SRA;
                    else
                        alu_ctrl <= ALU_SRL;
                    end if;
                when "110" => alu_ctrl <= ALU_OR;
                when "111" => alu_ctrl <= ALU_AND;
                when others => null;
            end case;
        end if;
    end process;

end architecture rtl;
