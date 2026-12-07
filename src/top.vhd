-- top.vhd : SoC top level for the DE1 board (Cyclone II EP2C20F484C7)
-- Owner: Wassim. See docs/ports_wassim.md.
-- VHDL-93, ieee.std_logic_1164 + ieee.numeric_std only.
--
-- Connects cpu_core, imem, dmem, bus_decoder and io_regs, and provides:
--   * core clock   : CLOCK_50 divided by 2**DIV_LOG2 (default /4 = 12.5 MHz)
--   * reset        : KEY0 (active low on the board) -> synchronous active-high rst
--   * run / step   : KEY2 toggles run mode <-> single-step mode,
--                    KEY1 executes one instruction while in step mode
--   * display view : KEY3 cycles the 7-segment view:
--                      0 = I/O segment register (what the program writes)
--                      1 = PC[15:0]   2 = instr[15:0]   3 = instr[31:16]
--   * LEDR[9:0]    = LED register bits [9:0]
--     LEDG[6:0]    = LED register bits [16:10]
--     LEDG[7]      = 1 when in single-step mode
--   * SW[9:0]      = readable by software at 0x2000_0004
--
-- The single clock domain is the divided core clock. The only logic on
-- CLOCK_50 is the divider counter.
--
-- ======================= PARTS THAT MAY NEED CHANGES =======================
-- [A] cpu_core instance: written against the DRAFT port table in
--     docs/ports_ilyes.md (clk, rst, en, instr, pc, mem_addr, mem_wdata,
--     mem_write, mem_rdata). Re-check after Ilyes commits cpu_core.vhd.
--     If the team drops "en", remove it here, in bus_decoder and in the dmem hookup.
-- [B] imem instance: Houssem's imem has an ASYNCHRONOUS read addressed by pc
--     (not pc_next as the original plan said). So addr => pc. If imem changes
--     to a synchronous M4K ROM, May's pc_reg must export pc_next and addr
--     must become pc_next.
-- [C] dmem instance: matches Houssem's current dmem.vhd (clk, rst, en, we,
--     addr, wdata, rdata).
-- [D] Button debounce and 7-segment view are LOCAL here so that top.vhd
--     compiles without Amani's files. When Amani commits debounce.vhd,
--     seg7_decoder.vhd and debug_unit.vhd, replace the local code
--     (process u_buttons, function hex_to_seg, process p_view) with her blocks.
-- [E] Reset during single-step: en is forced to 1 while rst = 1 so every block
--     can reset even when the CPU is held. Check that pc_reg and regfile
--     reset regardless of en (May, Houssem).
-- ===========================================================================

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity top is
    generic (
        INIT_FILE     : string  := "";   -- "" = PROGRAM constant in imem, else .mif path
        DIV_LOG2      : natural := 2;    -- core clock = CLOCK_50 / 2**DIV_LOG2 (>= 1)
        DEBOUNCE_BITS : natural := 18    -- debounce time = 2**bits core cycles (~21 ms at 12.5 MHz)
    );
    port (
        CLOCK_50 : in  std_logic;
        KEY      : in  std_logic_vector(3 downto 0);   -- active low
        SW       : in  std_logic_vector(9 downto 0);
        LEDR     : out std_logic_vector(9 downto 0);
        LEDG     : out std_logic_vector(7 downto 0);
        HEX0     : out std_logic_vector(6 downto 0);   -- active low, bit0 = segment a
        HEX1     : out std_logic_vector(6 downto 0);
        HEX2     : out std_logic_vector(6 downto 0);
        HEX3     : out std_logic_vector(6 downto 0)
    );
end entity top;

architecture rtl of top is

    -- clock and reset
    signal div_cnt : unsigned(DIV_LOG2 - 1 downto 0) := (others => '0');
    signal clk     : std_logic;
    signal rst_ff  : std_logic_vector(1 downto 0) := "11";   -- power-on reset
    signal rst     : std_logic;

    -- buttons: index 0 = KEY1 (step), 1 = KEY2 (mode), 2 = KEY3 (view)
    constant CNT_MAX : unsigned(DEBOUNCE_BITS - 1 downto 0) := (others => '1');
    type cnt_arr_t is array (0 to 2) of unsigned(DEBOUNCE_BITS - 1 downto 0);
    signal db_cnt     : cnt_arr_t := (others => (others => '0'));
    signal key_s1     : std_logic_vector(2 downto 0) := (others => '0');
    signal key_s2     : std_logic_vector(2 downto 0) := (others => '0');
    signal key_stable : std_logic_vector(2 downto 0) := (others => '0');
    signal key_prev   : std_logic_vector(2 downto 0) := (others => '0');
    signal step_req, mode_req, view_req : std_logic;

    -- run / step control
    signal run_mode   : std_logic := '1';
    signal step_pulse : std_logic := '0';
    signal en         : std_logic;
    signal view_sel   : std_logic_vector(1 downto 0) := "00";

    -- core and bus signals
    signal instr      : std_logic_vector(31 downto 0);
    signal pc         : std_logic_vector(31 downto 0);
    signal mem_addr   : std_logic_vector(31 downto 0);
    signal mem_wdata  : std_logic_vector(31 downto 0);
    signal mem_write  : std_logic;
    signal mem_rdata  : std_logic_vector(31 downto 0);
    signal dmem_we    : std_logic;
    signal dmem_rdata : std_logic_vector(31 downto 0);
    signal io_we      : std_logic;
    signal io_rdata   : std_logic_vector(31 downto 0);
    signal led_reg    : std_logic_vector(16 downto 0);
    signal seg_value  : std_logic_vector(15 downto 0);
    signal disp_value : std_logic_vector(15 downto 0);

    -- 4-bit value -> 7 segments, ACTIVE LOW, bit 0 = a ... bit 6 = g
    function hex_to_seg(n : std_logic_vector(3 downto 0)) return std_logic_vector is
        variable s : std_logic_vector(6 downto 0);   -- active high, g f e d c b a
    begin
        case n is
            when "0000" => s := "0111111";
            when "0001" => s := "0000110";
            when "0010" => s := "1011011";
            when "0011" => s := "1001111";
            when "0100" => s := "1100110";
            when "0101" => s := "1101101";
            when "0110" => s := "1111101";
            when "0111" => s := "0000111";
            when "1000" => s := "1111111";
            when "1001" => s := "1101111";
            when "1010" => s := "1110111";
            when "1011" => s := "1111100";
            when "1100" => s := "0111001";
            when "1101" => s := "1011110";
            when "1110" => s := "1111001";
            when others => s := "1110001";
        end case;
        return not s;
    end function;

begin

    ---------------------------------------------------------------------------
    -- Clock divider (the only logic on CLOCK_50)
    ---------------------------------------------------------------------------
    p_div : process (CLOCK_50)
    begin
        if rising_edge(CLOCK_50) then
            div_cnt <= div_cnt + 1;
        end if;
    end process;
    clk <= div_cnt(DIV_LOG2 - 1);

    ---------------------------------------------------------------------------
    -- Reset synchroniser (KEY0 is active low)
    ---------------------------------------------------------------------------
    p_rst : process (clk)
    begin
        if rising_edge(clk) then
            rst_ff <= rst_ff(0) & (not KEY(0));
        end if;
    end process;
    rst <= rst_ff(1);

    ---------------------------------------------------------------------------
    -- [D] Local button debounce (KEY1..KEY3) and edge detection
    ---------------------------------------------------------------------------
    u_buttons : process (clk)
    begin
        if rising_edge(clk) then
            key_s1   <= not KEY(3 downto 1);
            key_s2   <= key_s1;
            key_prev <= key_stable;
            for i in 0 to 2 loop
                if key_s2(i) = key_stable(i) then
                    db_cnt(i) <= (others => '0');
                elsif db_cnt(i) = CNT_MAX then
                    key_stable(i) <= key_s2(i);
                    db_cnt(i)     <= (others => '0');
                else
                    db_cnt(i) <= db_cnt(i) + 1;
                end if;
            end loop;
        end if;
    end process;

    step_req <= key_stable(0) and (not key_prev(0));
    mode_req <= key_stable(1) and (not key_prev(1));
    view_req <= key_stable(2) and (not key_prev(2));

    ---------------------------------------------------------------------------
    -- Run / single-step control
    -- step_pulse is high for exactly one core clock cycle, so the CPU, the
    -- falling-edge dmem write and the io_regs write happen once per press.
    ---------------------------------------------------------------------------
    p_ctrl : process (clk)
    begin
        if rising_edge(clk) then
            step_pulse <= step_req;
            if mode_req = '1' then
                run_mode <= not run_mode;
            end if;
            if view_req = '1' then
                view_sel <= std_logic_vector(unsigned(view_sel) + 1);
            end if;
        end if;
    end process;

    en <= run_mode or step_pulse or rst;   -- [E]

    ---------------------------------------------------------------------------
    -- CPU core                                                          [A]
    ---------------------------------------------------------------------------
    u_core : entity work.cpu_core
        port map (
            clk       => clk,
            rst       => rst,
            en        => en,
            instr     => instr,
            pc        => pc,
            mem_addr  => mem_addr,
            mem_wdata => mem_wdata,
            mem_write => mem_write,
            mem_rdata => mem_rdata
        );

    ---------------------------------------------------------------------------
    -- Instruction ROM                                                   [B]
    ---------------------------------------------------------------------------
    u_imem : entity work.imem
        generic map (init_file => INIT_FILE)
        port map (
            addr  => pc,
            instr => instr
        );

    ---------------------------------------------------------------------------
    -- Data RAM                                                          [C]
    ---------------------------------------------------------------------------
    u_dmem : entity work.dmem
        port map (
            clk   => clk,
            rst   => rst,
            en    => en,
            we    => dmem_we,
            addr  => mem_addr,
            wdata => mem_wdata,
            rdata => dmem_rdata
        );

    ---------------------------------------------------------------------------
    -- Bus decoder and I/O registers
    ---------------------------------------------------------------------------
    u_bus : entity work.bus_decoder
        port map (
            mem_addr   => mem_addr,
            mem_write  => mem_write,
            en         => en,
            dmem_we    => dmem_we,
            io_we      => io_we,
            dmem_rdata => dmem_rdata,
            io_rdata   => io_rdata,
            mem_rdata  => mem_rdata
        );

    u_io : entity work.io_regs
        port map (
            clk     => clk,
            rst     => rst,
            we      => io_we,
            addr    => mem_addr,
            wdata   => mem_wdata,
            rdata   => io_rdata,
            sw      => SW,
            led_out => led_reg,
            seg_out => seg_value
        );

    ---------------------------------------------------------------------------
    -- Board outputs
    ---------------------------------------------------------------------------
    LEDR <= led_reg(9 downto 0);
    LEDG <= (not run_mode) & led_reg(16 downto 10);

    -- [D] 7-segment view (replace with Amani's debug_unit when available)
    p_view : process (view_sel, seg_value, pc, instr)
    begin
        case view_sel is
            when "00"   => disp_value <= seg_value;
            when "01"   => disp_value <= pc(15 downto 0);
            when "10"   => disp_value <= instr(15 downto 0);
            when others => disp_value <= instr(31 downto 16);
        end case;
    end process;

    HEX0 <= hex_to_seg(disp_value(3 downto 0));
    HEX1 <= hex_to_seg(disp_value(7 downto 4));
    HEX2 <= hex_to_seg(disp_value(11 downto 8));
    HEX3 <= hex_to_seg(disp_value(15 downto 12));

end architecture rtl;
