# RV32I Processors: Single-Cycle and 5-Stage Pipelined, RTL to GDSII

Two RISC-V RV32I cores written in Verilog: a single-cycle core and a 5-stage pipelined core. Both are verified against the official `riscv-tests` suite and taken through a full physical-design flow to a routed, DRC-clean GDSII layout on the **Nangate45** (45 nm) open PDK using **OpenROAD-flow-scripts (ORFS)**. A clock sweep of both cores shows how much pipelining actually helps.

![Final layout](docs/images/final_all.webp)

## Highlights

| | |
|---|---|
| **ISA** | RV32I base integer: 37 instructions plus `fence`, `ecall` and `ebreak` |
| **Microarchitecture** | Single cycle (CPI = 1), Harvard memory interface |
| **Verification** | **46 / 46 tests pass**: 41 official `rv32ui` tests, 5 hand-written tests and a compiled C program |
| **Technology** | Nangate45 (FreePDK45), ORFS / OpenROAD / Yosys |
| **Clock target** | 3.0 ns (333 MHz). **Met**, with +0.133 ns worst setup slack after routing |
| **Sign-off** | 0 setup and hold violations, 0 DRC, 0 antenna, 0 slew/cap/fanout violations |
| **Area** | 14,160 µm² of standard cells on a 189.6 × 189.6 µm die (40.6 % utilization) |
| **Power** | 6.18 mW total (default switching activity) |
| **Pipelined core** | 46 / 46 tests pass. Closes at **1.7 ns (588 MHz)**, against 2.4 ns (417 MHz) for the single-cycle core |
| **Pipelining result** | **1.20× faster** on a compiled C program, for 1.29× the area and 1.70× the energy ([details](#does-pipelining-help)) |

---

## Repository layout

```
rtl/                   Synthesizable core: the design taken through PD
  RV32I.v              top level: datapath, memory interface, load/store alignment
  ControlUnit.v        main decoder
  ALU.v                ALU with less/zero flags
  BranchUnit.v         next-PC selection for branches and jumps
  ImmGen.v             immediate generator (I, U, S, B, J formats)
  RegFile.v            32 x 32 register file, 2 read / 1 write, x0 hard-wired to 0
  PCreg.v              program counter with synchronous reset and halt
sim/                   Simulation-only models (not synthesized)
  soc_top.v            wraps the core with the two memories
  InstrMem.v           1024-word instruction ROM ($readmemh)
  DataMem.v            1024-word data RAM with byte write strobes
tb/tb_top.v            self-checking top-level testbench
tests/
  env/                 linker script, C startup, test macros
  own/                 hand-written tests: alu, branch, jump, loadstore, programs.c
run_tests.sh           builds every test with GCC and runs it in Icarus Verilog
unit_tb/               unit testbenches for the ALU and the control unit
single_cycle_unified/  first version, with the memories inside the core (see below)
pd/
  orfs/                ORFS design config: config.mk and constraint.sdc
  reports/             timing, area, power, CTS, routing and DRC reports
  results/             final GDS, netlist and SDC, plus the post-synthesis netlist
  logs/                per-stage tool logs and JSON metrics
Pipelined/              5-stage pipelined core
  RTL/                 p_RV32I.v (top), p_HazardUnit.v, p_ControlUnit.v and the datapath blocks
  Sim/                 SoC wrapper and simulation memories
  tb/tb_top.v          testbench for the pipelined core
  pd/                  ORFS config, reports, results and logs (1.7 ns run)
docs/images/           layout screenshots produced by ORFS (pipelined/ for the pipelined core)
docs/clock_sweep.csv   clock-sweep results for both cores
```

---

## Architecture

The core is a classic single-cycle datapath. Each instruction is fetched, decoded, executed and written back in one clock cycle.

![Single-cycle RV32I datapath](docs/images/datapath.png)

*Single-cycle RV32I datapath. Figure: "Circuit diagram of a single-cycle CPU", from [Lab 11: RV32I Single Cycle CPU](https://nju-projectn.github.io/dlco-lecture-note/en/exp/11.html), NJU Digital Logic and Computer Organization lab notes, © 2022 Wei Wang, Haijun Wu, Lu Chen. Used under [CC BY-NC-SA 3.0](http://creativecommons.org/licenses/by-nc-sa/3.0/cn/).*

The module and signal names in this design follow the figure: `PCAsrc`/`PCBsrc`, `ALUAsrc`/`ALUBsrc`, `ExtOp`, `MemOp`, `MemtoReg` and so on. The figure shows the memories inside the CPU, as in `single_cycle_unified/`. In the PD version (`rtl/`), the instruction and data memories sit outside the core, and the core handles load/store byte alignment itself (see [Two versions](#two-versions)).

- **Decode.** `ControlUnit` generates `ExtOp`, `RegWr`, `ALUAsrc`, `ALUBsrc`, `ALUctr`, `Branch`, `MemtoReg`, `MemWr`, `MemOp` and `Halt` from `opcode`, `funct3` and `funct7`.
- **ALU.** A 4-bit `ALUctr` encodes `{funct7[5], funct3}` directly for R- and I-type operations. `1111` passes B through, for `lui`. Branch comparisons reuse the subtract, `slt` and `sltu` operations. The `zero` and `less` flags drive the `BranchUnit`.
- **Next PC.** A single adder computes `(PC or rs1) + (4 or imm)`, so branches, `jal` and `jalr` share one adder. Bit 0 is cleared, as `jalr` requires.
- **Loads and stores.** The core produces byte write strobes (`dmem_wstrb`) and replicates the write data across byte lanes for `sb` and `sh`. On loads it selects the byte or halfword and sign- or zero-extends it. The memories only need to handle aligned 32-bit words.
- **Halt.** `ecall` and `ebreak` assert `Halt`, which freezes the PC. The testbench uses it to end a test.

### Two versions

1. **`single_cycle_unified/`** was the first implementation. The instruction and data memories were instantiated inside the core, and load/store alignment was done in the data memory.
2. **`rtl/`** is the version split for physical design. Behavioural `$readmemh` memories can't be synthesized into a real chip, so they moved out to `sim/`. The core now exposes a clean memory interface:

   | Port | Dir | Width | Meaning |
   |---|---|---|---|
   | `imem_addr` | out | 32 | instruction address (PC) |
   | `imem_rdata` | in | 32 | instruction word |
   | `dmem_addr` | out | 32 | data address |
   | `dmem_wdata` | out | 32 | store data, already lane-replicated |
   | `dmem_wstrb` | out | 4 | byte write enables |
   | `dmem_we` | out | 1 | write enable |
   | `dmem_rdata` | in | 32 | raw 32-bit read word |

   The alignment logic moved from the memory into the core. Any word-addressed SRAM with byte enables can now be attached.

---

## Verification

### Running the tests

Requirements: `iverilog`, `gcc-riscv64-unknown-elf` and optionally `gtkwave`.

```bash
sudo apt install iverilog gtkwave gcc-riscv64-unknown-elf
git clone https://github.com/riscv-software-src/riscv-tests.git
./run_tests.sh              # everything
./run_tests.sh own          # only tests/own
./run_tests.sh official     # only riscv-tests rv32ui
./run_tests.sh add jalr     # chosen tests

# the same tests on the pipelined core
RTL_DIR=Pipelined/RTL SIM_DIR=Pipelined/Sim TB=Pipelined/tb/tb_top.v ./run_tests.sh
```

The script compiles each test with GCC (`-march=rv32i`), converts `.text` and `.data` to hex, and simulates `rtl/` + `sim/` + `tb/` in Icarus Verilog. Each test ends with `ecall`. The testbench then checks register `gp` (x3): `1` means pass, and `2N+1` means sub-test N failed. On failure it prints all registers.

To view waveforms for one test:

```bash
./run_tests.sh add
vvp build/add.sim +vcd && gtkwave tb_top.vcd
```

### Results

```
PASS     alu       170 cycles        PASS     lb        215 cycles
PASS     branch     85 cycles        PASS     lbu       215 cycles
PASS     jump       64 cycles        PASS     ld_st     925 cycles
PASS     loadstore 160 cycles        PASS     lh        231 cycles
PASS     programs 16553 cycles       PASS     lhu       240 cycles
PASS     addi      204 cycles        PASS     lui        27 cycles
PASS     add       427 cycles        PASS     lw        245 cycles
PASS     andi      160 cycles        PASS     ori       167 cycles
PASS     and       447 cycles        PASS     or        450 cycles
PASS     auipc      20 cycles        PASS     sb        416 cycles
PASS     beq       253 cycles        PASS     sh        469 cycles
PASS     bge       271 cycles        PASS     simple      3 cycles
PASS     bgeu      296 cycles        PASS     slli      203 cycles
PASS     blt       253 cycles        PASS     sll       455 cycles
PASS     bltu      278 cycles        PASS     slti      199 cycles
PASS     bne       253 cycles        PASS     sltiu     199 cycles
PASS     fence      63 cycles        PASS     slt       421 cycles
PASS     jalr       77 cycles        PASS     sltu      421 cycles
PASS     jal        17 cycles        PASS     srai      218 cycles
                                     PASS     sra       474 cycles
                                     PASS     srli      212 cycles
                                     PASS     srl       468 cycles
                                     PASS     st_ld     445 cycles
                                     PASS     sub       419 cycles
                                     PASS     sw        476 cycles
                                     PASS     xori      169 cycles
                                     PASS     xor       449 cycles
----------------------------------------
Passed: 46   Failed: 0
```

The hand-written tests cover ALU edge cases, all six branches (taken and not taken, signed and unsigned, forwards and backwards), `jal`/`jalr`/`lui`/`auipc` link values, and loads and stores of every width at every byte position. `programs.c` is a GCC-compiled C program covering recursive Fibonacci, bubble sort, in-place string reversal and shift-and-add multiplication. It exercises the stack, calls and returns, and byte accesses.


Memory map used by the tests:

| Address | Memory | Contents |
|---|---|---|
| `0x00000000` | instruction memory | `.text` |
| `0x00010000` | data memory | `.data`, `.rodata`, `.bss`. The C stack grows down from `0x00011000`. |


## Physical design (RTL to GDSII)

### Flow

The `rtl/` core was implemented with [OpenROAD-flow-scripts](https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts) on the Nangate45 platform:

```
Yosys synthesis -> Floorplan (tapcells, PDN) -> I/O placement -> Global placement
  -> Timing repair (resizing, buffering) -> Detailed placement -> Clock tree synthesis
  -> Global routing -> Detailed routing -> Fill -> GDSII (KLayout)
```

| Tool | Version |
|---|---|
| ORFS | `10d4ff741` |
| OpenROAD | `7cfb2105c9` |
| Yosys | 0.67+ (`b88b73a99`) |

### Reproducing the run

```bash
# inside an ORFS checkout, with the tools built and env.sh sourced
mkdir -p flow/designs/src/RV32I flow/designs/nangate45/RV32I
cp <this-repo>/rtl/*.v           flow/designs/src/RV32I/
cp <this-repo>/pd/orfs/*         flow/designs/nangate45/RV32I/
cd flow
make DESIGN_CONFIG=./designs/nangate45/RV32I/config.mk
make DESIGN_CONFIG=./designs/nangate45/RV32I/config.mk gui_final   # view the layout
```

### Constraints

[`pd/orfs/constraint.sdc`](pd/orfs/constraint.sdc):

- `core_clock` on port `clk`, period **3.0 ns**
- A virtual clock for I/O, with input and output delays of 20 % of the period (0.6 ns) on every non-clock port
- 0.1 ns estimated clock latency before CTS

[`pd/orfs/config.mk`](pd/orfs/config.mk): core utilization 40 %, aspect ratio 1, place-density lower-bound add-on 0.20.

### Results

| Metric | Value |
|---|---|
| Clock period | 3.0 ns (333 MHz) |
| Worst setup slack (post-route) | **+0.133 ns** |
| Worst hold slack (post-route) | **+0.082 ns** |
| WNS / TNS | 0 / 0 |
| Register-to-register minimum period (OpenSTA) | 2.32 ns |
| Clock skew | 0.017 ns |
| Standard cell area | 14,160 µm² |
| Die size | 189.6 × 189.6 µm (35,939 µm²) |
| Core utilization | 40.6 % |
| Logic instances (excluding fill) | 7,984 |
| Flip-flops | 1,055 |
| Clock buffers and inverters | 235 + 51 |
| Timing-repair buffers | 507 |
| Total routed wirelength | 134,232 µm |
| DRC violations after routing | 0 (1,793 → 565 → 437 → 9 → 0 over 5 iterations) |
| Antenna violations | 0 |
| Total power | 6.18 mW |

**Power breakdown**

| Group | Internal | Switching | Leakage | Total | Share |
|---|---|---|---|---|---|
| Sequential | 2.53 mW | 0.07 mW | 0.08 mW | 2.68 mW | 43.4 % |
| Combinational | 0.77 mW | 0.97 mW | 0.19 mW | 1.93 mW | 31.2 % |
| Clock | 0.73 mW | 0.83 mW | 0.01 mW | 1.57 mW | 25.4 % |

**Stage-by-stage**

| Stage | Instances | Std-cell area (µm²) | Worst setup slack (ns) | Worst hold slack (ns) | Power (mW) |
|---|---|---|---|---|---|
| Floorplan | 7,552 | 14,073.5 | 0.018 | 0.105 | 4.34 |
| Global place | 7,681 | 13,815.5 | 0.074 | 0.080 | 4.59 |
| Placement repair | 7,696 | 13,838.9 | 0.075 | 0.080 | 4.60 |
| CTS | 7,982 | 14,157.3 | 0.161 | 0.082 | 6.17 |
| Global route | 7,984 | 14,160.2 | 0.099 | 0.083 | 6.29 |
| **Final** | **7,984** | **14,160.2** | **0.133** | **0.082** | **6.18** |



### Layout views

| Placement | Routing |
|---|---|
| ![placement](docs/images/final_placement.webp) | ![routing](docs/images/final_routing.webp) |
| **Clock tree** | **Routing congestion** |
| ![clocks](docs/images/final_clocks.webp) | ![congestion](docs/images/final_congestion.webp) |
| **Critical path** | **IR drop** |
| ![worst path](docs/images/final_worst_path.webp) | ![IR drop](docs/images/final_ir_drop.webp) |

### Output files

| File | Description |
|---|---|
| `pd/results/6_final.gds` | final GDSII layout |
| `pd/results/6_final.v` | final post-route gate-level netlist |
| `pd/results/6_final.sdc` | final constraints |
| `pd/results/1_2_yosys.v` | post-synthesis netlist |
| `pd/reports/6_finish.rpt` | final timing, power and design-rule report |
| `pd/reports/synth_stat.txt` | synthesis cell and area breakdown |
| `pd/logs/*.json` | per-stage metrics |


---

## 5-stage pipelined core

`Pipelined/RTL/` is a classic 5-stage pipeline (IF, ID, EX, MEM, WB), following the design in Harris & Harris. It has the same memory interface as the single-cycle core.

- **Forwarding.** `p_HazardUnit` forwards results from MEM and WB to both ALU operands in EX.
- **Load-use stall.** An instruction that needs a load result still in EX waits one cycle.
- **Branches and jumps** are resolved in EX. A taken branch, `jal` or `jalr` flushes the two instructions behind it, a 2-cycle penalty.
- **Register file** writes on the falling clock edge, so WB and ID can use the same register in one cycle.
- **Halt.** `ecall`/`ebreak` stops fetch and lets older instructions finish before `Halt` rises.

All 46 tests pass. Stalls and flushes cost extra cycles:

| Program | Single-cycle cycles | Pipelined cycles | Ratio (pipelined CPI) |
|---|---|---|---|
| `programs.c` | 16,553 | 19,457 | 1.175 |
| All 46 tests | 28,882 | 33,254 | 1.151 |

### Physical design

Same platform, flow and constraint style as the single-cycle core. The run in `Pipelined/pd/` uses its fastest closing clock, 1.7 ns.

```bash
# inside an ORFS checkout (copy the core only, not Pipelined/Sim)
mkdir -p flow/designs/src/RV32I_pipelined flow/designs/nangate45/RV32I_pipelined
cp <this-repo>/Pipelined/RTL/*.v     flow/designs/src/RV32I_pipelined/
cp <this-repo>/Pipelined/pd/orfs/*   flow/designs/nangate45/RV32I_pipelined/
cd flow && make DESIGN_CONFIG=./designs/nangate45/RV32I_pipelined/config.mk
```

| Metric | Value |
|---|---|
| Clock period | **1.7 ns (588 MHz)** |
| Worst setup / hold slack (post-route) | +0.008 ns / +0.099 ns |
| WNS / TNS | 0 / 0 |
| DRC, antenna, slew, cap, fanout violations | 0 |
| Standard cell area | 19,971 µm² |
| Die size | 213.7 × 213.7 µm (45.0 % utilization) |
| Flip-flops | 1,558 |
| Clock skew | 0.050 ns |
| Total power | 16.53 mW (sequential 6.57, combinational 2.81, clock 7.15) |

![Pipelined layout](docs/images/pipelined/final_all.webp)

---

## Does pipelining help?

Pipelining raises the clock frequency but adds stall and flush cycles. The fair measure is execution time, **cycles × clock period**, with each core at its **fastest clean clock**.

### Clock sweep

Both cores were run through the full flow at several clock periods, with nothing else changed. Full results are in [`docs/clock_sweep.csv`](docs/clock_sweep.csv).

| Period (ns) | Single-cycle setup slack (ns) | Pipelined setup slack (ns) |
|---|---|---|
| 3.0 | +0.133 | +0.601 |
| 2.7 | +0.080 | |
| 2.4 | **+0.019** ✔ fastest | |
| 2.1 | −0.187 ✘ | |
| 2.0 | | +0.028 |
| 1.8 | −0.425 ✘ | |
| 1.7 | | **+0.008** ✔ fastest |
| 1.55 | | −0.139 ✘ |
| 1.4 | | −0.309 ✘ |

The first single-cycle 2.4 ns run had two small max-capacitance violations, about 5 % over the limit, which appeared only after detailed routing. Rerunning with `CAP_MARGIN=20` cleared them with no loss of slack, and the comparison uses that clean run. The pipelined 1.7 ns run had no violations.

### Result

| | Single-cycle @ 2.4 ns | Pipelined @ 1.7 ns | Pipelined vs single-cycle |
|---|---|---|---|
| Clock frequency | 417 MHz | 588 MHz | **1.41× higher** |
| Cycles for `programs.c` | 16,553 | 19,457 | 1.175× more |
| Execution time, `programs.c` | 39.7 µs | 33.1 µs | **1.20× faster** |
| Execution time, all 46 tests | 69.3 µs | 56.5 µs | **1.23× faster** |
| Standard cell area | 15,469 µm² | 19,971 µm² | 1.29× larger |
| Power | 8.09 mW | 16.53 mW | 2.04× higher |
| Energy for `programs.c` | 321 nJ | 547 nJ | 1.70× higher |

**Pipelining makes the core about 20 % faster on real code**, at the cost of 29 % more area and 70 % more energy. Energy uses default switching activity, so it is an estimate.

The gain is 1.41× and not closer to 5× because the stages are unbalanced. The critical path is all in EX: forwarding compare, forwarding mux, ALU, branch decision, then the flush of the IF/ID and ID/EX registers. Each stage also pays a fixed flip-flop and clock-skew overhead, which is a bigger share of a 1.7 ns cycle. The extra ~500 pipeline flip-flops make the clock tree 43 % of total power.

---

## References

- D. Harris and S. Harris, *Digital Design and Computer Architecture: RISC-V Edition*
- [RISC-V Unprivileged ISA Specification](https://github.com/riscv/riscv-isa-manual)
- [riscv-tests](https://github.com/riscv-software-src/riscv-tests)
- [OpenROAD-flow-scripts](https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts)

## License

The code in this repository is released under the [MIT](LICENSE) license.

`docs/images/datapath.png` is not covered by the MIT license. It is from the NJU Digital Logic and Computer Organization lab notes and is licensed under [CC BY-NC-SA 3.0 CN](http://creativecommons.org/licenses/by-nc-sa/3.0/cn/). See the credit under the figure.
