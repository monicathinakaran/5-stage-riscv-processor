# 5-Stage Pipelined RISC-V Processor Core (RV32I ISA)

A synthesizeable, industry-standard 32-bit RISC-V processor core implemented in SystemVerilog. This project features a classic 5-stage synchronous pipeline (`IF`, `ID`, `EX`, `MEM`, `WB`) equipped with custom hardware hazard resolution units, zero-stall data forwarding bypass logic, and an automated self-checking verification testbench.

---

## Architecture & Pipeline Overview

The processor implements the complete **RV32I Base Integer Instruction Set**, featuring a 32-bit wide datapath and 32 general-purpose registers (`x0` through `x31`, with `x0` hardwired to zero). To maximize instruction throughput toward an Instructions Per Cycle (IPC) approaching 1.0, execution is partitioned into five synchronous stages isolated by pipeline registers:

```
[Instruction Memory] ---> [ IF ] ---> | IF/ID | ---> [ ID ] ---> | ID/EX | ---> [ EX ] ---> | EX/MEM | ---> [ MEM ] ---> | MEM/WB | ---> [ WB ]
                                                       ^                     |              ^                       |              ^
                                                       |                     +-- Forward A -+-----------------------+              |
                                                       |                     +-- Forward B -+--------------------------------------+
                                                       |                                                                           |
                                                       +----------------------------- Register File Write-Back --------------------+
```

1. **Instruction Fetch (IF):** The Program Counter (PC) interfaces with dedicated Instruction Memory. A multiplexer selects the next PC between sequential execution (`PC + 4`) and a branch/jump target address calculated in the execution stage.
2. **Instruction Decode (ID):** The 32-bit instruction is decoded into discrete control signals. The Register File performs simultaneous dual-operand reads while the Immediate Generator sign-extends immediate values across all RV32I formats (`R`, `I`, `S`, `B`, `U`, `J`).
3. **Execute (EX):** A 32-bit Arithmetic Logic Unit (ALU) performs arithmetic, logical, and shift operations. Dedicated branch evaluation logic compares operands to resolve conditional branches (`beq`, `bne`, `blt`, `bge`, `bltu`, `bgeu`) and jumps (`jal`, `jalr`).
4. **Memory Access (MEM):** Interfaces with synchronous Data Memory to execute byte-aligned load (`lw`, `lh`, `lb`, `lhu`, `lbu`) and store (`sw`, `sh`, `sb`) operations with automated sign-extension and formatting.
5. **Write-Back (WB):** Routes either the ALU computation result, Data Memory read output, or jump return address (`PC + 4`) back into the destination register (`rd`) of the Register File.

---

## Hardware Hazard Resolution & Bypassing

To prevent data corruption and execution races caused by instruction overlapping, dedicated hardware interlocks resolve hazards dynamically without software intervention:

* **Data Forwarding (Bypassing) Unit (`forwarding_unit.sv`):** Resolves Read-After-Write (RAW) data dependencies with **zero stall cycles**. When an instruction in the `EX` stage requires an operand currently being computed by a preceding instruction in the `MEM` or `WB` stage, 3-to-1 multiplexers intercept and route the ALU output from the `EX/MEM` or `MEM/WB` pipeline registers directly to the ALU inputs.
* **Load-Use Hazard Detection Unit (`hazard_detection_unit.sv`):** When a memory load instruction (`lw`) is immediately followed by a dependent instruction reading the target register, data cannot be forwarded in time. The hazard unit detects this condition in the `ID` stage, freezes the Program Counter (`stall_pc`) and `IF/ID` register, and injects a 1-cycle pipeline bubble (`NOP`) into the `ID/EX` register.
* **Control Hazard Resolution:** Implements static branch prediction (assume branch not taken). When a conditional branch or unconditional jump evaluates as taken in the `EX` stage, the control unit asserts synchronous flush signals (`flush_if_id`, `flush_id_ex`) that clear the pipeline registers to `NOP` instructions, incurring a 2-cycle control penalty.

---

## Repository Hierarchy

The repository is structured following standard semiconductor Digital ASIC design workflows:

```text
├── ver/                         # Synthesizable SystemVerilog RTL design files
│   ├── rv32i_pipelined_core.sv  # Top-level pipelined processor wrapper
│   ├── if_id_reg.sv             # IF/ID synchronous pipeline register
│   ├── id_ex_reg.sv             # ID/EX synchronous pipeline register
│   ├── ex_mem_reg.sv            # EX/MEM synchronous pipeline register
│   ├── mem_wb_reg.sv            # MEM/WB synchronous pipeline register
│   ├── forwarding_unit.sv       # RAW data forwarding bypass unit
│   ├── hazard_detection_unit.sv # Load-Use interlock and branch flush unit
│   ├── alu.sv / alu_core.sv     # Arithmetic Logic Unit and operation decoding
│   ├── branch.sv / jump.sv      # Control flow evaluation modules
│   ├── load.sv / store.sv       # Memory read/write alignment controllers
│   ├── idu.sv / ifu.sv          # Instruction Decode and Fetch Units
│   └── regfile.sv / mem.sv      # 32x32 Register File and Memory models
├── sim_submodules/              # Verification suite and assembly workloads
│   ├── tb_rv32i_pipelined.sv    # Self-checking SystemVerilog testbench
│   ├── fibonacci_test.hex       # Compiled machine-code verification workload
│   └── sim_build/               # Transient build artifacts and VCD waveforms
└── .gitignore                   # Hardware simulation exclusion rules
```

---

## Getting Started & Simulation Instructions

This project is verified using the open-source IEEE 1800-2012 SystemVerilog toolchain (**Icarus Verilog** and **GTKWave**). It runs natively on Linux, macOS, and Windows Subsystem for Linux (WSL2).

### Prerequisites
Install the simulation and waveform visualization tools via your terminal:
```bash
# Ubuntu / Debian / WSL2
sudo apt update && sudo apt install iverilog gtkwave -y

# macOS (via Homebrew)
brew install icarus-verilog gtkwave
```

### Compiling & Running the Self-Checking Testbench
Navigate to the verification directory, compile the RTL architecture using dynamic library searching, and execute the simulation binary:

```bash
# 1. Enter the verification directory
cd sim_submodules

# 2. Create the artifact build folder
mkdir -p sim_build

# 3. Compile the 5-stage core and verification testbench
iverilog -g2012 -I ../ver -y ../ver -Y .sv \
    -DSUBMODULE_DISABLE_WAVES \
    -DSUBMODULE_DISABLE_WAVES_ALU_CORE \
    -o sim_build/sim_core \
    ../ver/rv32i_pipelined_core.sv tb_rv32i_pipelined.sv

# 4. Execute the simulation binary
vvp sim_build/sim_core
```

Upon successful execution, the automated assertion engine will validate the final register states and output the following confirmation:

```text
VCD info: dumpfile sim_build/pipelined_core.vcd opened for output.

=================================================
   [PASSED] PIPELINE FUNCTIONAL SUCCESS
   Core Instruction Trace Terminated Normally
   Final Computed Value in x3 (rd):         10
=================================================
```

### Waveform Analysis
To analyze pipeline stage transitions, forwarding multiplexer selections, and stall/flush signal timing, open the generated Value Change Dump (`.vcd`) file in GTKWave:

```bash
gtkwave sim_build/pipelined_core.vcd &
```

---

## Verification Workload: Fibonacci Sequence Trace

The primary verification workload (`fibonacci_test.hex`) is a compiled RISC-V assembly program designed to stress-test the core's hazard handling. It calculates the Fibonacci sequence in a tight loop, intentionally triggering Read-After-Write (RAW) data dependencies and branch evaluations on every iteration:

```assembly
# Initialization
addi x1, x0, 0      # x1 = 0 (F_0)
addi x2, x0, 1      # x2 = 1 (F_1)
addi x10, x0, 10    # x10 = 10 (Loop termination threshold)

loop:
addi x3, x1, 0      # x3 = x1  (RAW Dependency -> Forwarding tested)
add  x3, x1, x2     # x3 = x1 + x2 (Compute next Fibonacci number)
addi x1, x2, 0      # x1 = x2  (Shift window)
addi x2, x3, 0      # x2 = x3  (Shift window)
blt  x1, x10, loop  # If x1 < 10, branch to loop (Control Hazard -> Flush tested)
nop                 # Pipeline drain bubble
nop
```
At cycle 1,500, the testbench asserts that register `x3` correctly holds the decimal value `10` (`0x0000000a`), proving zero-stall forwarding and seamless control flow recovery.
