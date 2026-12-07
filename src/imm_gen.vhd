-- imm_gen.vhd : immediate generator for the RV32I core
-- Owner: May. Purely combinational, VHDL-93, ieee.numeric_std only.
-- imm_sel (from main_decoder): 000 I, 001 S, 010 B, 011 U, 100 J.
-- B and J immediates always have bit 0 = 0 (targets are 2-byte aligned).

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity imm_gen is
    port (
        instr   : in  std_logic_vector(31 downto 0);  -- full instruction word
        imm_sel : in  std_logic_vector(2 downto 0);   -- format select
        imm     : out std_logic_vector(31 downto 0)   -- sign-extended immediate
    );
end entity imm_gen;

architecture rtl of imm_gen is

    -- Sign-extend a std_logic_vector to 32 bits.
    function sext(v : std_logic_vector) return std_logic_vector is
    begin
        return std_logic_vector(resize(signed(v), 32));
    end function;

begin

    process (instr, imm_sel)
    begin
        case imm_sel is
            when "000" =>   -- I : instr[31:20]
                imm <= sext(instr(31 downto 20));

            when "001" =>   -- S : instr[31:25] & instr[11:7]
                imm <= sext(instr(31 downto 25) & instr(11 downto 7));

            when "010" =>   -- B : imm[12|10:5|4:1|11] = instr[31|30:25|11:8|7], bit 0 = 0
                imm <= sext(instr(31) & instr(7) & instr(30 downto 25) &
                            instr(11 downto 8) & '0');

            when "011" =>   -- U : instr[31:12] followed by 12 zeros
                imm <= instr(31 downto 12) & x"000";

            when "100" =>   -- J : imm[20|10:1|11|19:12] = instr[31|30:21|20|19:12], bit 0 = 0
                imm <= sext(instr(31) & instr(19 downto 12) & instr(20) &
                            instr(30 downto 21) & '0');

            when others =>  -- never produced by main_decoder: default to I
                imm <= sext(instr(31 downto 20));
        end case;
    end process;

end architecture rtl;
