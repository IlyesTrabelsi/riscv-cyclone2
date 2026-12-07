-- main_decoder.vhd : turns the opcode into control signals (see control_table.md)
-- Owner: Ilyes. Purely combinational, VHDL-93.

library ieee;
use ieee.std_logic_1164.all;
use work.riscv_pkg.all;

entity main_decoder is
    port (
        opcode     : in  std_logic_vector(6 downto 0);  -- instruction bits [6:0]
        reg_write  : out std_logic;                     -- 1 = write rd
        alu_src_a  : out std_logic;                     -- 0 = rs1, 1 = PC
        alu_src_b  : out std_logic;                     -- 0 = rs2, 1 = immediate
        mem_write  : out std_logic;                     -- 1 = store
        result_src : out std_logic_vector(1 downto 0);  -- 00 ALU, 01 MEM, 10 PC+4, 11 IMM
        branch     : out std_logic;
        jal        : out std_logic;
        jalr       : out std_logic;
        imm_sel    : out std_logic_vector(2 downto 0);  -- 000 I, 001 S, 010 B, 011 U, 100 J
        alu_class  : out std_logic_vector(1 downto 0)   -- 00 ADD, 01 R-type, 10 I-type
    );
end entity main_decoder;

architecture rtl of main_decoder is
begin

    process (opcode)
    begin
        -- Defaults: do nothing (NOP). Each instruction only changes what it needs.
        reg_write  <= '0';
        alu_src_a  <= '0';
        alu_src_b  <= '0';
        mem_write  <= '0';
        result_src <= "00";
        branch     <= '0';
        jal        <= '0';
        jalr       <= '0';
        imm_sel    <= "000";
        alu_class  <= "00";

        case opcode is
            when OP_RTYPE =>
                reg_write <= '1';
                alu_class <= "01";

            when OP_ITYPE =>
                reg_write <= '1';
                alu_src_b <= '1';
                alu_class <= "10";

            when OP_LOAD =>
                reg_write  <= '1';
                alu_src_b  <= '1';
                result_src <= "01";

            when OP_STORE =>
                alu_src_b <= '1';
                mem_write <= '1';
                imm_sel   <= "001";

            when OP_BRANCH =>
                branch  <= '1';
                imm_sel <= "010";

            when OP_JAL =>
                reg_write  <= '1';
                result_src <= "10";
                jal        <= '1';
                imm_sel    <= "100";

            when OP_JALR =>
                reg_write  <= '1';
                alu_src_b  <= '1';
                result_src <= "10";
                jalr       <= '1';

            when OP_LUI =>
                reg_write  <= '1';
                result_src <= "11";
                imm_sel    <= "011";

            when OP_AUIPC =>
                reg_write <= '1';
                alu_src_a <= '1';
                alu_src_b <= '1';
                imm_sel   <= "011";

            when others =>
                null;  -- unknown opcode: keep the NOP defaults
        end case;
    end process;

end architecture rtl;
