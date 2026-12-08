-- imem.vhd : 4 KB instruction ROM at 0x0000_0000 - 0x0000_0FFF
-- Owner: Houssem. See docs/ports_houssem.md.
-- VHDL-93. Arithmetic uses ieee.numeric_std; the file loader uses std.textio
-- from the standard library (simulation only, stripped for synthesis).
--
-- Two ways to provide the program:
--   1. init_file = ""      -> use the constant PROGRAM declared below (in code,
--                             works in simulation and synthesis).
--   2. init_file = "x.mif" -> Quartus initializes the ROM from that MIF using
--                             the ram_init_file attribute; GHDL parses the
--                             very same MIF with the process below.
-- The read is asynchronous, so Quartus builds the ROM in logic elements rather
-- than M4K blocks (M4K requires a registered read). See docs/ports_houssem.md.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity imem is
    generic (
        init_file : string := ""   -- "" = constant PROGRAM, otherwise a .mif path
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

    -- Mode 1: edit the instruction words here when init_file is empty.
    -- Demo program: reads SW at 0x2000_0004, ORs it with a counter, writes the
    -- result to the LED register at 0x2000_0000 and the counter to the
    -- 7-segment register at 0x2000_0008, then loops forever. This makes the
    -- LEDs and HEX0..HEX3 show activity on the DE1 board.
    constant PROGRAM : rom_t := (
        0 => x"200000b7",  -- lui  x1, 0x20000   x1 = I/O base 0x2000_0000
        1 => x"00000113",  -- addi x2, x0, 0     counter = 0
        2 => x"0040a183",  -- lw   x3, 4(x1)     x3 = SW[9:0]
        3 => x"0021e1b3",  -- or   x3, x3, x2    LEDs = switches | counter
        4 => x"0030a023",  -- sw   x3, 0(x1)     write LED register
        5 => x"00110113",  -- addi x2, x2, 1     counter++
        6 => x"0020a423",  -- sw   x2, 8(x1)     write SEGMENT register
        7 => x"fe0006e3",  -- beq  x0, x0, -20   loop back to word 2
        others => x"00000000"
    );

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

    function is_hex(c : character) return boolean is
    begin
        return (c >= '0' and c <= '9') or
               (c >= 'a' and c <= 'f') or
               (c >= 'A' and c <= 'F');
    end function;

    function hex_val(c : character) return natural is
    begin
        return to_integer(unsigned(nibble(c)));
    end function;

begin

    -- Mode 1: program compiled into the source file.
    g_constant : if init_file = "" generate
        signal rom_c : rom_t := PROGRAM;
    begin
        instr <= (others => '0') when addr(31 downto 12) /= ROM_BASE
                 else rom_c(to_integer(unsigned(addr(11 downto 2))));
    end generate;

    -- Mode 2: program initialized from a MIF file.
    g_mif : if init_file /= "" generate
        -- No default initializer on purpose: Quartus 13 otherwise generates
        -- its own all-zero MIF and ignores the ram_init_file attribute.
        signal rom_f : rom_t;
        attribute ram_init_file : string;
        attribute ram_init_file of rom_f : signal is init_file;
    begin
        -- Simulation-only reader for the same MIF Quartus reads at synthesis.
        -- Accepts HEX address/data radix, 'addr : data;' lines, blank lines and
        -- '--' comments. One word per line (no MIF ranges).
        -- synthesis translate_off
        load_mif : process
            file f : text;
            variable l : line;
            variable colon_pos : integer;
            variable i : integer;
            variable addr_val : natural;
            variable word : std_logic_vector(31 downto 0);
        begin
            rom_f <= (others => (others => '0'));
            wait for 0 ns;  -- let the zero initialization take effect

            file_open(f, init_file, read_mode);
            while not endfile(f) loop
                readline(f, l);

                -- Ignore blank lines and lines starting with '--'.
                i := l.all'low;
                while i <= l.all'high and
                      (l.all(i) = ' ' or l.all(i) = character'val(9) or
                       l.all(i) = character'val(13)) loop
                    i := i + 1;
                end loop;

                if i <= l.all'high and l.all(i) /= '-' then
                    -- Find the colon that separates address from data.
                    colon_pos := 0;
                    for j in l.all'low to l.all'high loop
                        if l.all(j) = ':' then
                            colon_pos := j;
                            exit;
                        end if;
                    end loop;

                    if colon_pos > 0 then
                        addr_val := 0;
                        for j in l.all'low to colon_pos - 1 loop
                            if is_hex(l.all(j)) then
                                addr_val := addr_val * 16 + hex_val(l.all(j));
                            end if;
                        end loop;

                        word := (others => '0');
                        for j in colon_pos + 1 to l.all'high loop
                            -- Stop at the MIF statement terminator or a
                            -- trailing '--' comment (e.g. "addi" contains a,d).
                            exit when l.all(j) = ';' or l.all(j) = '-';
                            if is_hex(l.all(j)) then
                                word := word(27 downto 0) & nibble(l.all(j));
                            end if;
                        end loop;

                        if addr_val < ROM_WORDS then
                            rom_f(addr_val) <= word;
                        end if;
                    end if;
                end if;
            end loop;
            file_close(f);
            wait;
        end process;
        -- synthesis translate_on

        instr <= (others => '0') when addr(31 downto 12) /= ROM_BASE
                 else rom_f(to_integer(unsigned(addr(11 downto 2))));
    end generate;

end architecture rtl;
