-- tb_pc_reg.vhd : self-checking testbench for pc_reg
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_pc_reg is
end entity tb_pc_reg;

architecture sim of tb_pc_reg is
    signal clk, rst, en       : std_logic := '0';
    signal branch, take_branch : std_logic := '0';
    signal jal, jalr          : std_logic := '0';
    signal imm, rs1_data      : std_logic_vector(31 downto 0) := (others => '0');
    signal pc, pc_next, pc_plus4 : std_logic_vector(31 downto 0);
    signal errors : integer := 0;
begin

    dut : entity work.pc_reg
        port map (clk => clk, rst => rst, en => en, branch => branch,
                  take_branch => take_branch, jal => jal, jalr => jalr,
                  imm => imm, rs1_data => rs1_data,
                  pc => pc, pc_next => pc_next, pc_plus4 => pc_plus4);

    clk <= not clk after 5 ns;

    stim : process
        procedure expect(sig : std_logic_vector(31 downto 0); v : integer; name : string) is
        begin
            if unsigned(sig) /= to_unsigned(v, 32) then
                report "FAIL " & name & " : expected " & integer'image(v) &
                       " got " & integer'image(to_integer(unsigned(sig))) severity error;
                errors <= errors + 1;
            end if;
        end procedure;

        procedure step is   -- one clock period, then sample just after the rising edge
        begin
            wait until rising_edge(clk);
            wait for 1 ns;
        end procedure;

        procedure clear_ctrl is
        begin
            branch <= '0'; take_branch <= '0'; jal <= '0'; jalr <= '0';
        end procedure;
    begin
        -- Reset: pc_next must already be 0 while rst = '1' (ROM address)
        rst <= '1'; en <= '1';
        wait for 2 ns;
        expect(pc_next, 0, "pc_next during reset");
        step; step;
        expect(pc, 0, "pc after reset");
        rst <= '0';
        wait for 1 ns;
        expect(pc_next, 4, "pc_next after reset = 4");
        expect(pc_plus4, 4, "pc_plus4 = 4");

        -- Sequential: 0 -> 4 -> 8 -> 12
        step; expect(pc, 4,  "seq pc=4");
        step; expect(pc, 8,  "seq pc=8");
        step; expect(pc, 12, "seq pc=12");

        -- Branch NOT taken: stays sequential
        imm <= std_logic_vector(to_signed(64, 32));
        branch <= '1'; take_branch <= '0';
        wait for 1 ns; expect(pc_next, 16, "branch not taken -> pc+4");
        step; expect(pc, 16, "pc=16 after not-taken");

        -- Branch taken, forward +64: 16 -> 80
        take_branch <= '1';
        wait for 1 ns; expect(pc_next, 80, "branch taken pc_next");
        step; expect(pc, 80, "pc=80 after taken branch");

        -- Branch taken, backward -16: 80 -> 64
        imm <= std_logic_vector(to_signed(-16, 32));
        wait for 1 ns; expect(pc_next, 64, "branch back pc_next");
        step; expect(pc, 64, "pc=64 after backward branch");

        -- take_branch alone (branch = 0) must NOT jump
        branch <= '0'; take_branch <= '1';
        wait for 1 ns; expect(pc_next, 68, "take_branch without branch ignored");
        clear_ctrl;

        -- JAL +100: 64 -> 164, pc_plus4 still 68 (link value)
        imm <= std_logic_vector(to_signed(100, 32));
        jal <= '1';
        wait for 1 ns; expect(pc_next, 164, "jal pc_next");
        expect(pc_plus4, 68, "jal link = pc+4");
        step; expect(pc, 164, "pc=164 after jal");
        clear_ctrl;

        -- JALR: rs1 = 1001 (odd), imm = 4 -> 1005 -> bit0 cleared -> 1004
        rs1_data <= std_logic_vector(to_unsigned(1001, 32));
        imm      <= std_logic_vector(to_signed(4, 32));
        jalr <= '1';
        wait for 1 ns; expect(pc_next, 1004, "jalr bit0 cleared");
        step; expect(pc, 1004, "pc=1004 after jalr");
        clear_ctrl;

        -- Single-step hold: en = 0 freezes the PC and pc_next = pc
        en <= '0';
        wait for 1 ns; expect(pc_next, 1004, "hold pc_next = pc");
        step; step; expect(pc, 1004, "pc holds while en=0");
        en <= '1';
        step; expect(pc, 1008, "pc advances when en=1");

        -- Reset in the middle of a run
        rst <= '1';
        wait for 1 ns; expect(pc_next, 0, "mid-run reset pc_next");
        step; expect(pc, 0, "mid-run reset pc");
        rst <= '0';

        wait for 10 ns;
        if errors = 0 then
            report "tb_pc_reg: ALL TESTS PASSED" severity note;
        else
            report "tb_pc_reg: " & integer'image(errors) & " FAILURES" severity failure;
        end if;
        wait;
    end process;

end architecture sim;
