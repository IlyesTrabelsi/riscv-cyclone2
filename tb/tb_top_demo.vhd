-- tb_top_demo.vhd : end-to-end check of the count-to-0x10 demo program.
-- The HEX displays must show the content of register x2 counting 0000..0010,
-- then freeze; the LEDs must end up showing 0x10 as well.
-- Run from a work library containing all src/*.vhd. VHDL-93.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_top_demo is
end entity tb_top_demo;

architecture sim of tb_top_demo is

    signal c50  : std_logic := '0';
    signal key  : std_logic_vector(3 downto 0) := "1111";  -- no button pressed
    signal sw   : std_logic_vector(9 downto 0) := (others => '0');
    signal ledr : std_logic_vector(9 downto 0);
    signal ledg : std_logic_vector(7 downto 0);
    signal hex0 : std_logic_vector(6 downto 0);
    signal hex1 : std_logic_vector(6 downto 0);
    signal hex2 : std_logic_vector(6 downto 0);
    signal hex3 : std_logic_vector(6 downto 0);
    signal done : boolean := false;

    -- Active-low segment pattern -> hex digit (inverse of top.vhd hex_to_seg).
    function seg_digit(v : std_logic_vector(6 downto 0))
        return std_logic_vector is
    begin
        case v is
            when "1000000" => return "0000";  -- 0
            when "1111001" => return "0001";  -- 1
            when "0100100" => return "0010";  -- 2
            when "0110000" => return "0011";  -- 3
            when "0011001" => return "0100";  -- 4
            when "0010010" => return "0101";  -- 5
            when "0000010" => return "0110";  -- 6
            when "1111000" => return "0111";  -- 7
            when "0000000" => return "1000";  -- 8
            when "0010000" => return "1001";  -- 9
            when "0001000" => return "1010";  -- a
            when "0000011" => return "1011";  -- b
            when "1000110" => return "1100";  -- c
            when "0100001" => return "1101";  -- d
            when "0000110" => return "1110";  -- e
            when "0001110" => return "1111";  -- f
            when others    => return "----";
        end case;
    end function;

begin

    dut : entity work.top
        port map (
            CLOCK_50 => c50,
            KEY      => key,
            SW       => sw,
            LEDR     => ledr,
            LEDG     => ledg,
            HEX0     => hex0,
            HEX1     => hex1,
            HEX2     => hex2,
            HEX3     => hex3
        );

    clk_gen : process
    begin
        while not done loop
            c50 <= '0';
            wait for 10 ns;
            c50 <= '1';
            wait for 10 ns;
        end loop;
        wait;
    end process;

    stim : process
        variable shown    : std_logic_vector(15 downto 0);
        variable last     : std_logic_vector(15 downto 0) := (others => '0');
        variable count_ok : boolean := true;
    begin
        -- Let the power-on reset release (two core cycles).
        wait for 320 ns;

        -- Core clock is 80 ns in this testbench. Sample often enough to see
        -- every value that the program writes into the SEGMENT register.
        for i in 1 to 200 loop
            wait for 80 ns;
            shown := seg_digit(hex3) & seg_digit(hex2) &
                     seg_digit(hex1) & seg_digit(hex0);
            if shown /= last then
                if unsigned(shown) /= (unsigned(last) + 1) then
                    count_ok := false;
                end if;
                last := shown;
                exit when last = x"0010";
            end if;
        end loop;

        assert last = x"0010"
            report "FAIL: HEX never reached 0x0010"
            severity failure;
        assert count_ok
            report "FAIL: HEX did not count 0000, 0001, 0002, ..."
            severity failure;

        -- The program is now in its self-loop: the value must stay frozen.
        wait for 800 ns;
        shown := seg_digit(hex3) & seg_digit(hex2) &
                 seg_digit(hex1) & seg_digit(hex0);
        assert shown = x"0010"
            report "FAIL: counter did not freeze at 0x0010"
            severity failure;
        assert ledr = "0000010000"
            report "FAIL: LEDR does not show 0x0010"
            severity failure;

        report "tb_top_demo: PASS - x2 counted 0000..0010 on HEX and froze"
            severity note;
        done <= true;
        wait;
    end process;

end architecture sim;
