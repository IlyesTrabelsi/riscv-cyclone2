-- pc_reg.vhd : program counter and next-PC logic for the RV32I core
-- Owner: May. VHDL-93, ieee.numeric_std only.
-- Same conventions as regfile.vhd: rising edge, synchronous active-high rst,
-- and the single-step enable "en" (1 = PC may advance).
--
-- pc_next is purely combinational and is what the PC loads on the next
-- rising edge. It is exported so that the M4K instruction ROM can be
-- addressed by pc_next (ROM and PC then update on the same edge).

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity pc_reg is
    port (
        clk         : in  std_logic;                      -- system clock, rising edge
        rst         : in  std_logic;                      -- synchronous reset, active high
        en          : in  std_logic := '1';               -- single-step enable: 1 = PC advances
        branch      : in  std_logic;                      -- from main_decoder
        take_branch : in  std_logic;                      -- from branch_unit
        jal         : in  std_logic;                      -- from main_decoder
        jalr        : in  std_logic;                      -- from main_decoder
        imm         : in  std_logic_vector(31 downto 0);  -- from imm_gen (B, J or I)
        rs1_data    : in  std_logic_vector(31 downto 0);  -- from regfile (JALR base)
        pc          : out std_logic_vector(31 downto 0);  -- address of current instruction
        pc_next     : out std_logic_vector(31 downto 0);  -- value loaded at next rising edge
        pc_plus4    : out std_logic_vector(31 downto 0)   -- PC+4, written to rd by JAL/JALR
    );
end entity pc_reg;

architecture rtl of pc_reg is
    signal pc_r       : unsigned(31 downto 0) := (others => '0');
    signal pc_plus4_s : unsigned(31 downto 0);
    signal pc_next_s  : unsigned(31 downto 0);
begin

    pc_plus4_s <= pc_r + 4;

    -- Next-PC selection (priority: reset, hold, JALR, JAL/branch, sequential)
    process (rst, en, jalr, jal, branch, take_branch, pc_r, pc_plus4_s, imm, rs1_data)
        variable target : unsigned(31 downto 0);
    begin
        if rst = '1' then
            pc_next_s <= (others => '0');          -- ROM must see address 0 during reset
        elsif en = '0' then
            pc_next_s <= pc_r;                     -- single-step: hold
        elsif jalr = '1' then
            target := unsigned(rs1_data) + unsigned(imm);
            target(0) := '0';                      -- JALR clears bit 0
            pc_next_s <= target;
        elsif jal = '1' or (branch = '1' and take_branch = '1') then
            pc_next_s <= pc_r + unsigned(imm);
        else
            pc_next_s <= pc_plus4_s;
        end if;
    end process;

    process (clk)
    begin
        if rising_edge(clk) then
            pc_r <= pc_next_s;                     -- = 0 when rst, = pc_r when en = 0
        end if;
    end process;

    pc       <= std_logic_vector(pc_r);
    pc_next  <= std_logic_vector(pc_next_s);
    pc_plus4 <= std_logic_vector(pc_plus4_s);

end architecture rtl;
