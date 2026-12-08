-- cpu_core.vhd : connects all the blocks of the single-cycle RV32I processor
-- Owner: Ilyes. VHDL-93.

library ieee;
use ieee.std_logic_1164.all;

entity cpu_core is
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;
        en        : in  std_logic;                      -- single-step enable
        instr     : in  std_logic_vector(31 downto 0);  -- from imem
        pc        : out std_logic_vector(31 downto 0);  -- to imem and debug_unit
        mem_addr  : out std_logic_vector(31 downto 0);  -- to bus_decoder
        mem_wdata : out std_logic_vector(31 downto 0);  -- to dmem and io_regs
        mem_write : out std_logic;                      -- to bus_decoder
        mem_rdata : in  std_logic_vector(31 downto 0)   -- from bus_decoder
    );
end entity cpu_core;

architecture rtl of cpu_core is
    -- control signals
    signal reg_write, alu_src_a, alu_src_b : std_logic;
    signal branch, jal, jalr, take_branch  : std_logic;
    signal result_src, alu_class           : std_logic_vector(1 downto 0);
    signal imm_sel                         : std_logic_vector(2 downto 0);
    signal alu_ctrl                        : std_logic_vector(3 downto 0);
    -- data signals
    signal pc_i, pc_plus4, imm             : std_logic_vector(31 downto 0);
    signal rs1_data, rs2_data, wdata       : std_logic_vector(31 downto 0);
    signal alu_a, alu_b, alu_result        : std_logic_vector(31 downto 0);
begin

    u_main_decoder : entity work.main_decoder
        port map (
            opcode => instr(6 downto 0), reg_write => reg_write,
            alu_src_a => alu_src_a, alu_src_b => alu_src_b,
            mem_write => mem_write, result_src => result_src,
            branch => branch, jal => jal, jalr => jalr,
            imm_sel => imm_sel, alu_class => alu_class);

    u_alu_decoder : entity work.alu_decoder
        port map (
            alu_class => alu_class, funct3 => instr(14 downto 12),
            instr_30 => instr(30), alu_ctrl => alu_ctrl);

    u_regfile : entity work.regfile
        port map (
            clk => clk, rst => rst, en => en, reg_write => reg_write,
            rs1_addr => instr(19 downto 15),
            rs2_addr => instr(24 downto 20),
            rd_addr  => instr(11 downto 7),
            wdata => wdata, rs1_data => rs1_data, rs2_data => rs2_data);

    u_imm_gen : entity work.imm_gen
        port map (instr => instr, imm_sel => imm_sel, imm => imm);

    -- operand multiplexers
    alu_a <= pc_i when alu_src_a = '1' else rs1_data;
    alu_b <= imm  when alu_src_b = '1' else rs2_data;

    u_alu : entity work.alu
        port map (a => alu_a, b => alu_b, alu_ctrl => alu_ctrl, result => alu_result);

    u_branch_unit : entity work.branch_unit
        port map (
            rs1_val => rs1_data, rs2_val => rs2_data,
            funct3 => instr(14 downto 12),
            branch => branch, take_branch => take_branch);

    u_pc_reg : entity work.pc_reg
        port map (
            clk => clk, rst => rst, en => en,
            branch => branch, take_branch => take_branch,
            jal => jal, jalr => jalr,
            imm => imm, rs1_data => rs1_data,
            pc => pc_i, pc_next => open, pc_plus4 => pc_plus4);

    -- result multiplexer: what gets written into rd
    with result_src select
        wdata <= alu_result when "00",
                 mem_rdata  when "01",
                 pc_plus4   when "10",
                 imm        when others;

    -- outputs
    pc        <= pc_i;
    mem_addr  <= alu_result;
    mem_wdata <= rs2_data;

end architecture rtl;
