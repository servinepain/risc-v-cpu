#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
cd build
ghdl -a --std=08 ../../multicyclecpu/multicyclecpu.srcs/sources_1/imports/Downloads/lab3_final.xpr/lab3_real/lab3_real.srcs/sources_1/imports/lab3_part1_resources/mux_2to1.vhdl ../tests/reference.vhd
ghdl -e --std=08 reference
ghdl -r --std=08 reference --assert-level=error
iverilog -g2012 -Wall -s mux_2to1_tb -o mux.vvp ../sv/mux_2to1.sv ../tests/mux_2to1_tb.sv
vvp mux.vvp
cd ..
python3 tests/check.py mux_3to1 tri_state_buffer register_32 pc combined_mem alu register_file extension_unit multi_cycle_controller multi_cycle_datapath
python3 tests/cpu.py
iverilog -g2012 -s determinant_tb -o build/determinant sv/*.sv tests/determinant_tb.sv
vvp build/determinant
