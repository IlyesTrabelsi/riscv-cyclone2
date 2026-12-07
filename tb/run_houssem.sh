#!/usr/bin/env bash
# Analyse, elaborate and run Houssem's regfile / memory testbenches with GHDL.
# Draft script (docs/ownership.md puts scripts with Walid) kept here for convenience.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK=/tmp/opencode/ghdl_work_houssem
WAVES="$ROOT/tb/waves"     # GHW (native GHDL) + VCD dumps for GTKWave

rm -rf "$WORK"
mkdir -p "$WORK" "$WAVES"
cd "$WORK"

ghdl -a --std=93 "$ROOT"/src/riscv_pkg.vhd
ghdl -a --std=93 "$ROOT"/src/alu_decoder.vhd "$ROOT"/src/main_decoder.vhd
ghdl -a --std=93 "$ROOT"/src/regfile.vhd "$ROOT"/src/imem.vhd "$ROOT"/src/dmem.vhd
ghdl -a --std=93 "$ROOT"/tb/tb_regfile.vhd "$ROOT"/tb/tb_imem.vhd "$ROOT"/tb/tb_dmem.vhd

for t in tb_regfile tb_imem tb_dmem; do
    ghdl -e --std=93 "$t"
done

ghdl -r --std=93 tb_regfile --assert-level=error \
     --wave="$WAVES/tb_regfile.ghw" --vcd="$WAVES/tb_regfile.vcd"
ghdl -r --std=93 tb_imem    --assert-level=error \
     -ginit_file="$ROOT/tb/imem_program.mif" \
     --wave="$WAVES/tb_imem.ghw" --vcd="$WAVES/tb_imem.vcd"
ghdl -r --std=93 tb_dmem    --assert-level=error \
     --wave="$WAVES/tb_dmem.ghw" --vcd="$WAVES/tb_dmem.vcd"

echo "ALL HOUSSEM TESTBENCHES PASSED"
echo "Waveforms in $WAVES (open the .ghw files with GTKWave)"
