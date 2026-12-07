-- tb_imm_gen.vhd : self-checking testbench for imm_gen (focus on B and J)
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_imm_gen is
end entity tb_imm_gen;

architecture sim of tb_imm_gen is
    signal instr   : std_logic_vector(31 downto 0) := (others => '0');
    signal imm_sel : std_logic_vector(2 downto 0)  := "000";
    signal imm     : std_logic_vector(31 downto 0);
    signal errors  : integer := 0;
begin

    dut : entity work.imm_gen
        port map (instr => instr, imm_sel => imm_sel, imm => imm);

    stim : process
        procedure check(i : std_logic_vector(31 downto 0);
                        s : std_logic_vector(2 downto 0);
                        expected : integer;
                        name : string) is
        begin
            instr <= i; imm_sel <= s;
            wait for 10 ns;
            if signed(imm) /= to_signed(expected, 32) then
                report "FAIL " & name & " : expected " & integer'image(expected) &
                       " got " & integer'image(to_integer(signed(imm))) severity error;
                errors <= errors + 1;
            end if;
        end procedure;
    begin
        -- I  (opcode field irrelevant for imm_gen; vectors are real encodings)
        check(x"00500093", "000",      5, "addi x1,x0,5");
        check(x"FFF00093", "000",     -1, "addi x1,x0,-1");
        check(x"80000093", "000",  -2048, "addi x1,x0,-2048");
        check(x"7FF00093", "000",   2047, "addi x1,x0,2047");
        -- S
        check(x"0020A423", "001",      8, "sw x2,8(x1)");
        check(x"FE20AE23", "001",     -4, "sw x2,-4(x1)");
        -- B  (bit 0 is always 0; bits 11, 12 and 10:5 are the tricky ones)
        check(x"00208463", "010",      8, "beq x1,x2,+8");
        check(x"FE000EE3", "010",     -4, "beq x0,x0,-4");
        check(x"7E000FE3", "010",   4094, "beq x0,x0,+4094");
        check(x"80000063", "010",  -4096, "beq x0,x0,-4096");
        check(x"00000863", "010",     16, "beq x0,x0,+16");
        check(x"000000E3", "010",   2048, "beq x0,x0,+2048 (bit 11)");
        check(x"800000E3", "010",  -2048, "beq x0,x0,-2048");
        check(x"40000163", "010",   1026, "beq x0,x0,+1026");
        check(x"FE000FE3", "010",     -2, "beq x0,x0,-2");
        -- J
        check(x"008000EF", "100",      8, "jal x1,+8");
        check(x"FFDFF06F", "100",     -4, "jal x0,-4");
        check(x"7FFFF06F", "100", 1048574, "jal x0,+1048574");
        check(x"8000006F", "100", -1048576, "jal x0,-1048576");
        check(x"0010006F", "100",   2048, "jal x0,+2048 (bit 11)");
        check(x"801FF06F", "100",  -2048, "jal x0,-2048");
        check(x"0000106F", "100",   4096, "jal x0,+4096 (bit 12)");
        check(x"FFFFF06F", "100",     -2, "jal x0,-2");
        check(x"0008006F", "100", 524288, "jal x0,+524288 (bit 19)");
        -- U
        check(x"123450B7", "011", 16#12345000#, "lui x1,0x12345");
        check(x"FFFFF0B7", "011",  -4096, "lui x1,0xFFFFF");

        wait for 10 ns;
        if errors = 0 then
            report "tb_imm_gen: ALL TESTS PASSED" severity note;
        else
            report "tb_imm_gen: " & integer'image(errors) & " FAILURES" severity failure;
        end if;
        wait;
    end process;

end architecture sim;
