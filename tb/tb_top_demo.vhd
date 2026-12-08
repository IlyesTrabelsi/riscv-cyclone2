-- tb_top_demo.vhd : end-to-end check that the demo program makes the DE1
-- outputs change. Run from a work library containing all src/*.vhd.
-- VHDL-93.

library ieee;
use ieee.std_logic_1164.all;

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
        variable prev_led  : std_logic_vector(9 downto 0);
        variable prev_hex0 : std_logic_vector(6 downto 0);
        variable led_changed, hex_changed : boolean := false;
    begin
        -- Let the power-on reset release and the first few instructions run.
        wait for 320 ns;
        prev_led  := ledr;
        prev_hex0 := hex0;

        -- One loop of the demo program is 6 core cycles = 480 ns here.
        for i in 1 to 16 loop
            wait for 480 ns;
            if ledr /= prev_led then
                led_changed := true;
            end if;
            if hex0 /= prev_hex0 then
                hex_changed := true;
            end if;
            prev_led  := ledr;
            prev_hex0 := hex0;
        end loop;

        assert led_changed
            report "FAIL: LEDR never changed (program did not write the LED register)"
            severity failure;
        assert hex_changed
            report "FAIL: HEX0 never changed (program did not write the SEGMENT register)"
            severity failure;
        assert ledr /= "0000000000"
            report "FAIL: LEDR stayed at zero"
            severity failure;

        report "tb_top_demo: PASS - LEDs and HEX show activity" severity note;
        done <= true;
        wait;
    end process;

end architecture sim;
