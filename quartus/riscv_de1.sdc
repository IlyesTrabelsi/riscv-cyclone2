# riscv_de1.sdc : timing constraints (Owner: Wassim)
# [MAY CHANGE] The register name below must match the clock divider bit in
# top.vhd. With the default DIV_LOG2 = 2 the core clock is div_cnt[1], and
# -divide_by must be 2**DIV_LOG2. If Quartus renames the register, fix the
# name from the TimeQuest "Clocks" report. Target: the core must close timing
# at 12.5 MHz (plan: 10 to 25 MHz). If the falling-edge dmem path fails,
# increase DIV_LOG2 in top.vhd.

create_clock -name CLOCK_50 -period 20.000 [get_ports CLOCK_50]
create_generated_clock -name core_clk -source [get_ports CLOCK_50] -divide_by 4 [get_registers {top:*|div_cnt[1]}]
derive_clock_uncertainty

# buttons, switches and board outputs are asynchronous to the core clock
set_false_path -from [get_ports {KEY[*] SW[*]}]
set_false_path -to   [get_ports {LEDR[*] LEDG[*] HEX0[*] HEX1[*] HEX2[*] HEX3[*]}]
