-- tb_imem.vhd : self-checking testbench for imem.vhd
-- Pass the MIF program file with -ginit_file=<path> when running
-- (see run_houssem.sh). Without it imem uses its built-in constant PROGRAM.

library ieee;
use ieee.std_logic_1164.all;

entity tb_imem is
    generic (
        init_file : string := ""   -- set on the ghdl command line
    );
end entity tb_imem;

architecture sim of tb_imem is

    signal addr   : std_logic_vector(31 downto 0) := (others => '0');
    signal instr  : std_logic_vector(31 downto 0);
    signal done   : boolean := false;

    function hex_digit(n : std_logic_vector(3 downto 0)) return character is
    begin
        case n is
            when "0000" => return '0';
            when "0001" => return '1';
            when "0010" => return '2';
            when "0011" => return '3';
            when "0100" => return '4';
            when "0101" => return '5';
            when "0110" => return '6';
            when "0111" => return '7';
            when "1000" => return '8';
            when "1001" => return '9';
            when "1010" => return 'a';
            when "1011" => return 'b';
            when "1100" => return 'c';
            when "1101" => return 'd';
            when "1110" => return 'e';
            when "1111" => return 'f';
            when others => return '?';
        end case;
    end function;

    function to_hex(v : std_logic_vector(31 downto 0)) return string is
        variable s : string(1 to 8);
    begin
        for i in 0 to 7 loop
            s(8 - i) := hex_digit(v(4*i + 3 downto 4*i));
        end loop;
        return s;
    end function;

begin

    dut : entity work.imem
        generic map (init_file => init_file)
        port map (addr => addr, instr => instr);

    stim : process

        procedure chk(a        : std_logic_vector(31 downto 0);
                      expected : std_logic_vector(31 downto 0);
                      msg      : string) is
        begin
            addr <= a;
            wait for 1 ns;
            assert instr = expected
                report "FAIL: " & msg & " at 0x" & to_hex(a) & ": got 0x" &
                       to_hex(instr) & ", expected 0x" & to_hex(expected)
                severity failure;
        end procedure;

    begin
        chk(x"00000000", x"00500093", "word 0 (addi x1,x0,5)");
        chk(x"00000004", x"00108093", "word 1 (addi x1,x1,1)");
        chk(x"00000008", x"00208193", "word 2 (addi x3,x1,2)");
        chk(x"0000000C", x"00000013", "word 3 (nop)");
        chk(x"00000010", x"12345237", "word 4 (lui x4,0x12345)");

        -- Unwritten words are zero (NOP), byte offsets inside a word are ignored.
        chk(x"00000014", x"00000000", "word 5 (default)");
        chk(x"00000001", x"00500093", "byte offset within word 0");
        chk(x"00000FFC", x"00000000", "last ROM word");

        -- Outside the ROM region the read is zero.
        chk(x"00001000", x"00000000", "just past ROM");
        chk(x"10000000", x"00000000", "data RAM region is not the ROM");

        report "tb_imem: PASS" severity note;
        done <= true;
        wait;
    end process;

end architecture sim;
