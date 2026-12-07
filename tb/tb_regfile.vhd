-- tb_regfile.vhd : self-checking testbench for regfile.vhd
-- VHDL-93, no external packages needed.

library ieee;
use ieee.std_logic_1164.all;

entity tb_regfile is
end entity tb_regfile;

architecture sim of tb_regfile is

    signal clk       : std_logic := '0';
    signal rst       : std_logic := '0';
    signal en        : std_logic := '1';
    signal reg_write : std_logic := '0';
    signal rs1_addr  : std_logic_vector(4 downto 0) := (others => '0');
    signal rs2_addr  : std_logic_vector(4 downto 0) := (others => '0');
    signal rd_addr   : std_logic_vector(4 downto 0) := (others => '0');
    signal wdata     : std_logic_vector(31 downto 0) := (others => '0');
    signal rs1_data  : std_logic_vector(31 downto 0);
    signal rs2_data  : std_logic_vector(31 downto 0);
    signal done      : boolean := false;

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

    procedure check(actual   : std_logic_vector(31 downto 0);
                    expected : std_logic_vector(31 downto 0);
                    msg      : string) is
    begin
        assert actual = expected
            report "FAIL: " & msg & ": got 0x" & to_hex(actual) &
                   ", expected 0x" & to_hex(expected)
            severity failure;
    end procedure;

begin

    dut : entity work.regfile
        port map (
            clk       => clk,
            rst       => rst,
            en        => en,
            reg_write => reg_write,
            rs1_addr  => rs1_addr,
            rs2_addr  => rs2_addr,
            rd_addr   => rd_addr,
            wdata     => wdata,
            rs1_data  => rs1_data,
            rs2_data  => rs2_data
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
    begin
        -- Reset: everything reads as zero.
        rst <= '1';
        reg_write <= '0';
        wait until rising_edge(clk);
        wait for 1 ns;
        rst <= '0';
        rs1_addr <= "00001";
        rs2_addr <= "00010";
        wait for 1 ns;
        check(rs1_data, x"00000000", "x1 after reset");
        check(rs2_data, x"00000000", "x2 after reset");

        -- Write x5 and read it back.
        rd_addr <= "00101";
        wdata <= x"DEADBEEF";
        reg_write <= '1';
        wait until rising_edge(clk);
        wait for 1 ns;
        reg_write <= '0';
        rs1_addr <= "00101";
        wait for 1 ns;
        check(rs1_data, x"DEADBEEF", "write to x5");

        -- Writing x0 must not change it.
        rd_addr <= "00000";
        wdata <= x"FFFFFFFF";
        reg_write <= '1';
        wait until rising_edge(clk);
        wait for 1 ns;
        reg_write <= '0';
        rs1_addr <= "00000";
        wait for 1 ns;
        check(rs1_data, x"00000000", "x0 stays zero");

        -- Two independent read ports, and x5 is still intact.
        rd_addr <= "00001";
        wdata <= x"11111111";
        reg_write <= '1';
        wait until rising_edge(clk);
        wait for 1 ns;
        rd_addr <= "00010";
        wdata <= x"22222222";
        wait until rising_edge(clk);
        wait for 1 ns;
        reg_write <= '0';
        rs1_addr <= "00001";
        rs2_addr <= "00010";
        wait for 1 ns;
        check(rs1_data, x"11111111", "dual read x1");
        check(rs2_data, x"22222222", "dual read x2");
        rs1_addr <= "00101";
        wait for 1 ns;
        check(rs1_data, x"DEADBEEF", "x5 preserved");

        -- en = 0 blocks the write (single-step hold).
        en <= '0';
        rd_addr <= "00011";
        wdata <= x"33333333";
        reg_write <= '1';
        wait until rising_edge(clk);
        wait for 1 ns;
        reg_write <= '0';
        en <= '1';
        rs1_addr <= "00011";
        wait for 1 ns;
        check(rs1_data, x"00000000", "en = 0 blocks write");

        -- Reset clears a previously written register.
        rst <= '1';
        wait until rising_edge(clk);
        wait for 1 ns;
        rst <= '0';
        rs1_addr <= "00001";
        wait for 1 ns;
        check(rs1_data, x"00000000", "reset clears x1");

        report "tb_regfile: PASS" severity note;
        done <= true;
        wait;
    end process;

end architecture sim;
