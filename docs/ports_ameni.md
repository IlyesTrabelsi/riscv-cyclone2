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

| Port | Direction | Width | Description |
|---|---|---|---|
| hex | IN | 4 bits | Binary input value (0 to F) |
| seg | OUT | 7 bits | Controls the seven-segment display (active-low) |
