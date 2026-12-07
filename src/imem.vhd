-- imem.vhd : 4 KB instruction ROM at 0x0000_0000 - 0x0000_0FFF
-- Owner: Houssem. See docs/ports_houssem.md.
-- VHDL-93. Arithmetic uses ieee.numeric_std; the optional program loader uses
-- std.textio from the standard library only (no ieee.std_logic_textio).

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity imem is
    generic (
        init_file : string := ""   -- optional text file: one 32-bit hex word per line
    );
    port (
        addr  : in  std_logic_vector(31 downto 0);  -- byte address from pc
        instr : out std_logic_vector(31 downto 0)   -- instruction word
    );
end entity imem;

architecture rtl of imem is

    constant ROM_WORDS : natural := 1024;                     -- 4 KB = 1024 words
    constant ROM_BASE  : std_logic_vector(31 downto 12) := x"00000";
    type rom_t is array (0 to ROM_WORDS - 1) of std_logic_vector(31 downto 0);
    signal rom : rom_t := (others => (others => '0'));

    function nibble(c : character) return std_logic_vector is
    begin
        case c is
            when '0'    => return "0000";
            when '1'    => return "0001";
            when '2'    => return "0010";
            when '3'    => return "0011";
            when '4'    => return "0100";
            when '5'    => return "0101";
            when '6'    => return "0110";
            when '7'    => return "0111";
            when '8'    => return "1000";
            when '9'    => return "1001";
            when 'a'|'A' => return "1010";
            when 'b'|'B' => return "1011";
            when 'c'|'C' => return "1100";
            when 'd'|'D' => return "1101";
            when 'e'|'E' => return "1110";
            when 'f'|'F' => return "1111";
            when others  => return "0000";
        end case;
    end function;

begin

    -- Simulation-only loader. One 32-bit hex word per line; blank lines and
    -- lines starting with '--' are ignored; missing words stay at zero.
    -- Synthesis strips this (the ROM is then the all-zero default), so a real
    -- program can later be supplied as a MIF without changing the interface.
    load_rom : process
        -- synthesis translate_off
        file f : text;
        variable l : line;
        variable found : boolean;
        variable i : integer;
        variable word : std_logic_vector(31 downto 0);
        -- synthesis translate_on
    begin
        -- synthesis translate_off
        if init_file /= "" then
            file_open(f, init_file, read_mode);
            for w in 0 to ROM_WORDS - 1 loop
                found := false;
                while not endfile(f) loop
                    readline(f, l);
                    i := l.all'low;
                    while i <= l.all'high and
                          (l.all(i) = ' ' or l.all(i) = character'val(9) or
                           l.all(i) = character'val(13)) loop
                        i := i + 1;
                    end loop;
                    if i <= l.all'high and l.all(i) /= '-' then
                        found := true;   -- data line, not blank/comment
                        exit;
                    end if;
                end loop;
                exit when not found;

                word := (others => '0');
                if i + 7 <= l.all'high then
                    for b in 0 to 7 loop
                        word(31 - 4*b downto 28 - 4*b) := nibble(l.all(i + b));
                    end loop;
                end if;
                rom(w) <= word;
            end loop;
            file_close(f);
        end if;
        -- synthesis translate_on
        wait;
    end process;

    instr <= (others => '0') when addr(31 downto 12) /= ROM_BASE
             else rom(to_integer(unsigned(addr(11 downto 2))));

end architecture rtl;
