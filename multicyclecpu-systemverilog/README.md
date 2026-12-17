# Multicycle RISC-V CPU in SystemVerilog

All 12 RTL entities are in sv/. The regression tests use the [original VHDL project](../multicyclecpu/) alongside this directory. To use Vivado, create a separate project for xc7z010clg400-1, add only sv/*.sv as design sources, select multi_cycle_riscv and add tests/determinant_tb.sv as a simulation source. The archived XPR still targets VHDL.

## Run from the multicyclecpu-systemverilog directory

Quick determinant check with Icarus Verilog 12.0

```sh
iverilog -g2012 -s determinant_tb -o determinant.vvp sv/*.sv tests/determinant_tb.sv
vvp determinant.vvp
```

Full comparison also needs Python 3.10+ and GHDL with VHDL-2008 support. Tested with Python 3.12 and GHDL 5.0.1. The optional structural check uses Yosys 0.52.

```sh
sh tests/run.sh
yosys -s tests/check.ys
```

Generated benches, vectors and traces go under build/. tests/check.py can also be run with one module name from mux_3to1 through multi_cycle_datapath. The first mux has hand-written benches. Run python3 tests/cpu.py for CPU comparisons alone.

## Results and translation notes

26,070 input samples passed for the first 11 modules. GHDL supplies reference values and Icarus runs the same stimuli. The CPU passed seven additional runs with 1,434 matched clock/reset samples.

| Module | Role and VHDL → SV detail | Compared |
|---|---|---:|
| mux_2to1 | Address select. Continuous assign drives a wire. Exact equality to 1'b0 sends X/Z to in1. | 152 |
| mux_3to1 | Operand/result select. always_comb uses blocking = and a default zero for unmatched selectors. | 96 |
| tri_state_buffer | Output enable. The literal 'z fills the bus with high impedance unless enable is exactly one. | 28 |
| register_32 | Enabled storage. always_ff at posedge uses nonblocking <= and starts unknown. | 96 |
| pc | Enabled PC. A declaration initializer supplies zero at power-up. No reset port. | 96 |
| combined_mem | Byte RAM. A parameter replaces the generic. Braces concatenate bytes and nonblocking writes take effect together. | 12,468 |
| alu | Arithmetic and flags. $signed casts operands. A 33-bit unsigned subtraction continuously supplies borrow, even during other operations. | 3,033 |
| register_file | Two asynchronous reads, one rising-edge write. Unpacked arrays hold packed words. Both initialized arrays use initial plus clocked always to avoid multiple writers to always_ff. | 321 |
| extension_unit | I/S/B/U/J fields. [31:7] retains instruction indexing. Replication copies the sign bit. | 1,431 |
| multi_cycle_controller | A typed enum holds ten states. always_ff handles clock/reset and always_comb computes controls and next state directly from the original opcodes. | 6,579 |
| multi_cycle_datapath | Structural wiring. .port(signal) replaces PORT MAP and #(...) overrides the memory parameter. Unused VHDL nets are omitted. | 1,770 |
| multi_cycle_riscv | Connects controller and datapath with wire nets. The result port exposes the result bus, with no dedicated determinant port. | 7 runs |

Blocking assignments compute combinational outputs immediately. Nonblocking assignments preserve simultaneous register updates. Complete defaults prevent latches. No always_latch is needed.

## CPU comparisons

Both original VHDL benches ran unchanged with the original RTL. The test harness also makes temporary copies with passive views of the state enum, all 32 registers and every RAM byte because GHDL omits those types from VCD. It checks the common signals against the unmodified runs and replays the recorded clock/reset times in SV. Comparisons include control signals, PC, IR, operand registers, ALU flags, memory addresses and data, result, FSM state and both arrays. Other images use temporary program selection overrides only.

| Run | First HALT | Observed result |
|---|---:|---|
| PROGRAM_0 | 82 ns | x7…x10 = 4, −4, 0, −7 |
| PROGRAM_1 | 70 ns | x7 = 12, x9 = 7 |
| PROGRAM_2 | 138 ns | x7…x10 = 42, 11, 9, 10 |
| PROGRAM_3 | 198 ns | Word at byte 256 and x9 both equal 10 |
| PROGRAM_4, original main bench | 258 ns | Edge 65, x15 = 5, x16 = 1. HALT holds through edge 101. |
| PROGRAM_4, original halt_tb | 254 ns | Reset at 31 ns interrupts the pending x7 write. x7 = 0, x13 = 0, x15 = 8, x16 = 1. |
| PROGRAM_4, extra late reset | 258 ns | Reset at 301 ns exits HALT into RESET_INIT. PC does not reset to zero. |

The original halt_tb resets before HALT. Its second pulse ends at 33 ns, so the next rising edge loads the next instruction. The extra test moves that pulse to 301–303 ns and confirms the controller exits HALT. Runs end by 406 ns.

## Scope

These are settled RTL samples with binary clocks. VHDL U maps to SV X. Weak logic levels and delta-cycle glitches are outside the comparison. Memory tests scan every valid four-byte starting address before and after writes for all five images and fallback selection 99. Addresses 1021–1023 overrun the VHDL array for word accesses and remain outside the tested domain. No wraparound was added.

GHDL warns when converting unknown addresses to zero. Simulation-only guards mirror that behavior. Icarus includes all bits in the ALU sensitivity set. Yosys reported zero structural problems and warned about translate_off directives and limited tri-state support. Vivado synthesis, timing closure and board behavior are unverified.

## Source map

Under ../multicyclecpu/, multicyclecpu.xpr specifies Vivado 2024.1, VHDL, xc7z010clg400-1 and design top multi_cycle_riscv. No XDC is listed. Relative to multicyclecpu.srcs/ the source sets are

- sources_1/imports/Downloads/lab3_part2_resources/ holds the core, controller, datapath, memory, PC, register and 3-way mux.
- sources_1/imports/Downloads/lab3_final.xpr/lab3_real/lab3_real.srcs/sources_1/ holds extension_unit in new/ and the other four leaves in imports/lab3_part1_resources/.
- sim_1/imports/lab3_part2_resources/multi_cycle_riscv_tb.vhdl is the selected simulation top (101 clocks). sim_1/new/halt_tb.vhd clocks continuously and pulses reset again at 31 ns. Both supply stimuli without assertions. Use a time limit for halt_tb. The addi waveform configuration has no corresponding bench source.
- Ignore cache, simulation products, waveform databases, logs, journals and archive summaries for verification.

## Conversion order and wiring

1. mux_2to1 → mux_3to1 → tri_state_buffer → register_32 → pc (program_counter.vhdl) → combined_mem (combined_memory.vhdl)
2. alu → register_file → extension_unit
3. multi_cycle_controller
4. multi_cycle_datapath instantiates all nine leaves in steps 1 and 2.
5. multi_cycle_riscv joins the independent controller and datapath. Both benches instantiate this top.

The arrows give a study order among independent leaves. The address mux selects PC or the result bus for a shared 1 KiB little-endian memory with asynchronous reads and rising-edge writes. The datapath saves the old PC, instruction, operands, ALU result and memory data. The ALU handles PC increments, branch targets, arithmetic and address generation. The result mux feeds PC, register writeback and the enabled output buffer. Only zero feeds branch control. The ALU also exposes negative and borrow.

The ten-state FSM has asynchronous active-high reset to RESET_INIT. PC and IR writes occur in RESET_INIT and MEM_WB/ALU_WB/MEM_W. Arithmetic writes in DECODE, stores in MEM_ADR and loads in MEM_READ. Taken branches write PC in BRANCH before ALU_WB. HALT loops with writes disabled until reset. Reset only reaches the controller. Preserve initialized PC and register file (x4=4, x5=5, x6=0xffffffff, others zero), protected x0 and uninitialized register_32.

Decode uses only the seven-bit opcode, ignoring funct3 and funct7_bit5. Hex opcodes are LW 03, SW 23, ADD 33, ADDI 13, BEQ 63 and custom SUB 5B, BNE 2B, HALT 0B. Unknown opcodes label as NOP but stay in DECODE. Extra ALU operations and U/J immediate formats don't add instructions.

combined_memory.vhdl contains PROGRAM_0 through PROGRAM_4 (SUB, ADDI, BNE, mixed including store/load at 256, determinant). The datapath explicitly selects 4 for both benches. Assembly appears as comments alongside bytes. The main run verified x15 = 2×4 − 3×1 = 5 and x16 = 1.

