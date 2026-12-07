-- tb_dmem.vhd : self-checking testbench for dmem.vhd
-- VHDL-93, no external packages needed. Writes are checked on the falling edge.

library ieee;
use ieee.std_logic_1164.all;

entity tb_dmem is
end entity tb_dmem;

architecture sim of tb_dmem is

    signal clk   : std_logic := '0';
    signal rst   : std_logic := '0';
    signal en    : std_logic := '1';
    signal we    : std_logic := '0';
    signal addr  : std_logic_vector(31 downto 0) := (others => '0');
    signal wdata : std_logic_vector(31 downto 0) := (others => '0');
    signal rdata : std_logic_vector(31 downto 0);
    signal done  : boolean := false;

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

    dut : entity work.dmem
        port map (
            clk   => clk,
            rst   => rst,
            en    => en,
            we    => we,
            addr  => addr,
            wdata => wdata,
            rdata => rdata
        );

    clk_gen : process
    begin
        while not done loop
            clk <= '0';
            wait for 5 ns;
            clk <= '1';
            wait for 5 ns;
        end loop;
        wait;
    end process;

    stim : process

        procedure chk(a        : std_logic_vector(31 downto 0);
                      expected : std_logic_vector(31 downto 0);
                      msg      : string) is
        begin
            we <= '0';
            addr <= a;
            wait for 1 ns;
            assert rdata = expected
                report "FAIL: " & msg & " at 0x" & to_hex(a) & ": got 0x" &
                       to_hex(rdata) & ", expected 0x" & to_hex(expected)
                severity failure;
        end procedure;

        procedure wr(a : std_logic_vector(31 downto 0);
                     d : std_logic_vector(31 downto 0)) is
        begin
            addr <= a;
            wdata <= d;
            we <= '1';
            wait until falling_edge(clk);
            wait for 1 ns;
            we <= '0';
        end procedure;

    begin
        -- Reset on the falling edge.
        rst <= '1';
        wait until falling_edge(clk);
        wait for 1 ns;
        rst <= '0';
        chk(x"10000000", x"00000000", "word 0 after reset");

        -- Store and load two words; check they do not alias.
        wr(x"10000000", x"CAFEBABE");
        chk(x"10000000", x"CAFEBABE", "write word 0");
        wr(x"10000004", x"00001234");
        chk(x"10000004", x"00001234", "write word 1");
        chk(x"10000000", x"CAFEBABE", "word 0 preserved");
        chk(x"10000001", x"CAFEBABE", "byte offset inside word 0");

        -- we = 0 and en = 0 must both block writes.
        addr <= x"10000008";
        wdata <= x"FFFFFFFF";
        we <= '0';
        wait until falling_edge(clk);
        wait for 1 ns;
        chk(x"10000008", x"00000000", "we = 0 blocks write");

        en <= '0';
        wr(x"1000000C", x"FFFFFFFF");
        en <= '1';
        chk(x"1000000C", x"00000000", "en = 0 blocks write");

        -- Addresses outside the 4 KB RAM window are ignored.
        wr(x"20000000", x"FFFFFFFF");
        chk(x"10000000", x"CAFEBABE", "out-of-range write ignored");
        chk(x"20000000", x"00000000", "out-of-range read");

        -- First and last RAM word.
        wr(x"10000FFC", x"ABCD1234");
        chk(x"10000FFC", x"ABCD1234", "last RAM word");
        wr(x"10001000", x"FFFFFFFF");
        chk(x"10000FFC", x"ABCD1234", "write past RAM ignored");

        -- Reset clears the RAM.
        rst <= '1';
        wait until falling_edge(clk);
        wait for 1 ns;
        rst <= '0';
        chk(x"10000000", x"00000000", "reset clears word 0");
        chk(x"10000FFC", x"00000000", "reset clears last word");

        report "tb_dmem: PASS" severity note;
        done <= true;
        wait;
    end process;

end architecture sim;
