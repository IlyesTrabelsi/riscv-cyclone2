# Port tables: Ameni (ALU and branch unit)

## alu (done, combinational)

| Name | Direction | Width | Meaning |
|---|---|---|---|
| a | in | 32 | First operand |
| b | in | 32 | Second operand |
| alu_ctrl | in | 4 | Selects the ALU operation |
| result | out | 32 | Result of the selected operation |


## branch_unit (done, combinational)

| Name | Direction | Width | Meaning |
|---|---|---|---|
| rs1_val | in | 32 | Value of the first source register |
| rs2_val | in | 32 | Value of the second source register |
| funct3 | in | 3 | Selects the branch condition |
| branch | in | 1 | Indicates whether the instruction is a branch |
| take_branch | out | 1 | Indicates whether the branch is taken |


## debounce (done, sequential)

| Name | Direction | Width | Meaning |
|---|---|---|---|
| clk | in | 1 | Clock signal |
| btn_in | in | 1 | Raw physical button signal |
| btn_out | out | 1 | Debounced button state |
| pulse | out | 1 | One-clock-cycle pulse when a button press is detected |


## Ports du module seg7_decoder

| Port | Direction | Width | Meaning |
|---|---|---|---|
| hex | IN | 4 | Binary input value (0 to F) |
| seg | OUT | 7  | Controls the seven-segment display (active-low) |


## debug_unit (done)

| Name | Direction | Width | Meaning |
|---|---|---|---|
| clk | in | 1 | FPGA clock |
| btn_step | in | 1 | Button for step-by-step execution |
| sw_run | in | 1 | Enables continuous processor execution |
| sw_sel | in | 1 | Selects the displayed value: PC (0) or instruction (1) |
| pc | in | 32 | Address of the current instruction |
| instr | in | 32 | Current instruction |
| en | out | 1 | Enables processor execution |
| hex_out | out | 56 | Controls the 8 seven-segment displays |
