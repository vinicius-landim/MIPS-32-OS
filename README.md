# MIPS-32 Operating System on FPGA

This repository contains the complete implementation of a custom **Operating System (OS)** built for a **32-bit Single-Cycle MIPS Processor** synthesized on an **Altera DE2-115 (Cyclone IV E)** FPGA board. The project integrates three co-designed layers: the hardware processor and peripherals in SystemVerilog/Verilog, a custom **C- compiler** (Flex/Bison), and the operating system kernel written in C-.

> **Full Technical Documentation:** For in-depth design decisions, hardware/software diagrams, source code listings, and experimental validation on the FPGA board, see [`docs/report.pdf`](docs/report.pdf).

![MIPS-32 OS running on Altera DE2-115](docs/figs/FPGA.png)

## Project Description

Developed as an undergraduate Computer Engineering project at **ICT-UNIFESP** (São José dos Campos, Brazil), this system demonstrates how hardware, compiler, and operating system layers work together from the ground up. The platform builds upon and extends two standalone projects:
- [MIPS-32 Single-Cycle Processor](https://github.com/vinicius-landim/MIPS-32-Single-Cycle) — base 32-bit Harvard single-cycle CPU.
- [MIPS-32 C- Compiler](https://github.com/vinicius-landim/MIPS-32-CMinus-Compiler) — base compiler for the C- subset of C.

### Technical Specifications
- **Architecture:** MIPS-32 Single-Cycle (Harvard architecture, 32-bit fixed instruction width, 32 general-purpose registers).
- **Target Hardware:** Altera DE2-115 FPGA (`Cyclone IV E`).
- **Storage & Boot:** 512×32-bit BIOS ROM and emulated RAM-based Hard Disk (32 tracks × 1,024 sectors × 32-bit words).
- **Memory Layout:** 12-bit Instruction Memory (RAM) and 14-bit Data Memory (RAM) with hardware base-register relocation.
- **User Interface:** On-board switches (input), push button (confirmation), 7-segment displays (program output), and 16×2 character LCD (exclusive kernel interface).
- **Compiler & Language:** Custom C- compiler written in C with Flex and Bison, supporting `--os` and `--user` compilation modes.
- **Development Environment:** Intel Quartus Prime.
- **Design References:** Patterson & Hennessy (2005); Tanenbaum & Bos (2016); Louden & Silva (2004).

---

## System Architecture

The repository is organized around three tightly coupled layers:

- **Hardware (`processor/`):** A single-cycle MIPS-32 CPU extended with a system register bank, a single-cycle exception/mode-switching mechanism (kernel vs. user), a 32-bit hardware instruction timer, a BIOS ROM, a RAM-based hard disk with a dedicated controller, and a hardware-backed LCD controller storing 2×16 status/menu messages.
- **Compiler (`compiler/`):** Translates high-level C- code into MIPS-32 machine code (via AST, semantic analysis, quadruple intermediate representation, assembly generation, and binary encoding). Extended with shift operators (`<<`, `>>`), built-in hardware-control functions, and separate compilation modes for the kernel and user programs.
- **Operating System (`os/`):** A monolithic kernel written entirely in C- structured as an interactive shell loop. It coordinates boot handoff, process scheduling, memory partitioning, file management, and syscall-mediated I/O.

---

## Datapath

The single-cycle datapath executes each instruction—including transitions between kernel and user modes—within one clock cycle. It integrates the core MIPS-32 components (Program Counter, Register File, 32-bit ALU, Control Unit, Branch Logic Unit) with OS-specific hardware extensions:

- **BIOS Multiplexer:** On reset, `bios_mode` is asserted so the CPU fetches from the 512-word BIOS ROM until `BIOSEND` clears the flag and resets `PC` to `0`.
- **Instruction Memory Relocation:** Converted from ROM to RAM and split between the OS (`0–2047`) and the active user program (`2048–3071`). In user mode, instruction fetches are translated to `2048 + PC[9:0]`.
- **Data Memory Relocation:** Every ALU-computed memory address is offset by the hardware base register (`physical_addr = base + ALU_addr`), isolating each process in its own 1,024-word frame.
- **System Registers & Exception Logic:** Stores `EPC`, `KPC`, exception cause, `dm_base`, `quantum`, `bios_mode`, and execution mode (`kernel`/`user`). Prioritizes next-`PC` selection in the order `BIOSEND` > `RUNP` > exception return.
- **Hardware Timer:** Counts executed instructions exclusively in user mode (ignoring I/O stall cycles) and triggers a preemption exception when the configured `quantum` expires.
- **Emulated Hard Disk & LCD:** Interfaced via dedicated controller modules for track/sector addressing and kernel-exclusive status output.

![MIPS-32 OS Datapath Schematic](docs/figs/MIPS_32_Datapath_OS.png)

---

## Instruction Set Architecture (ISA)

The processor implements a 32-bit subset of the MIPS-32 ISA (R, I, and J formats) extended with 13 instructions dedicated to OS execution, storage, peripherals, and privilege control.

<table>
  <thead>
    <tr>
      <th align="left">Instruction</th>
      <th align="left">Operation</th>
      <th align="left">Explanation</th>
      <th align="center">Type</th>
    </tr>
  </thead>
  <tbody>
    <tr><td colspan="4"><b>Arithmetic</b></td></tr>
    <tr><td>ADD</td><td><code>rd = rs + rt</code></td><td>Addition</td><td align="center">R</td></tr>
    <tr><td>ADDI</td><td><code>rt = rs + immediate</code></td><td>Addition with immediate</td><td align="center">I</td></tr>
    <tr><td>SUB</td><td><code>rd = rs - rt</code></td><td>Subtraction</td><td align="center">R</td></tr>
    <tr><td>MUL</td><td><code>rd = rs * rt</code></td><td>Multiplication</td><td align="center">R</td></tr>
    <tr><td>DIV</td><td><code>rd = rs / rt</code></td><td>Division</td><td align="center">R</td></tr>
    <tr><td colspan="4"><b>Logic</b></td></tr>
    <tr><td>AND</td><td><code>rd = rs &amp; rt</code></td><td>Logical AND</td><td align="center">R</td></tr>
    <tr><td>ANDI</td><td><code>rt = rs &amp; immediate</code></td><td>AND with immediate</td><td align="center">I</td></tr>
    <tr><td>OR</td><td><code>rd = rs | rt</code></td><td>Logical OR</td><td align="center">R</td></tr>
    <tr><td>ORI</td><td><code>rt = rs | immediate</code></td><td>OR with immediate</td><td align="center">I</td></tr>
    <tr><td>XOR</td><td><code>rd = rs ⊕ rt</code></td><td>Logical XOR</td><td align="center">R</td></tr>
    <tr><td>XORI</td><td><code>rt = rs ⊕ immediate</code></td><td>XOR with immediate</td><td align="center">I</td></tr>
    <tr><td>NOR</td><td><code>rd = ~(rs | rt)</code></td><td>Logical NOR</td><td align="center">R</td></tr>
    <tr><td colspan="4"><b>Shift</b></td></tr>
    <tr><td>SLL</td><td><code>rd = rt &lt;&lt; shamt</code></td><td>Shift left logical</td><td align="center">R</td></tr>
    <tr><td>SRL</td><td><code>rd = rt &gt;&gt; shamt</code></td><td>Shift right logical</td><td align="center">R</td></tr>
    <tr><td colspan="4"><b>Data Transfer</b></td></tr>
    <tr><td>LW</td><td><code>rt = Mem[rs + offset]</code></td><td>Load word</td><td align="center">I</td></tr>
    <tr><td>SW</td><td><code>Mem[rs + offset] = rt</code></td><td>Store word</td><td align="center">I</td></tr>
    <tr><td>LUI</td><td><code>rt = immediate &lt;&lt; 16</code></td><td>Load upper immediate</td><td align="center">I</td></tr>
    <tr><td colspan="4"><b>Conditional Branch</b></td></tr>
    <tr><td>BEQ</td><td><code>if rs == rt: PC = PC + offset</code></td><td>Branch if equal</td><td align="center">I</td></tr>
    <tr><td>BNE</td><td><code>if rs != rt: PC = PC + offset</code></td><td>Branch if not equal</td><td align="center">I</td></tr>
    <tr><td>BLT</td><td><code>if rs &lt; rt: PC = PC + offset</code></td><td>Branch if less than</td><td align="center">I</td></tr>
    <tr><td>BGT</td><td><code>if rs &gt; rt: PC = PC + offset</code></td><td>Branch if greater than</td><td align="center">I</td></tr>
    <tr><td>BLE</td><td><code>if rs &lt;= rt: PC = PC + offset</code></td><td>Branch if less or equal</td><td align="center">I</td></tr>
    <tr><td>BGE</td><td><code>if rs &gt;= rt: PC = PC + offset</code></td><td>Branch if greater or equal</td><td align="center">I</td></tr>
    <tr><td colspan="4"><b>Unconditional Branch</b></td></tr>
    <tr><td>J</td><td><code>PC = address</code></td><td>Jump to address</td><td align="center">J</td></tr>
    <tr><td>JAL</td><td><code>$ra = PC; PC = address</code></td><td>Jump and link (subroutine call)</td><td align="center">J</td></tr>
    <tr><td>JR</td><td><code>PC = Reg[rs]</code></td><td>Jump register (return)</td><td align="center">R</td></tr>
    <tr><td colspan="4"><b>Control &amp; Direct I/O</b></td></tr>
    <tr><td>NOP</td><td><code>-</code></td><td>No operation</td><td align="center">J</td></tr>
    <tr><td>HALT</td><td><code>-</code></td><td>Stop processor execution</td><td align="center">J</td></tr>
    <tr><td>IN</td><td><code>rt = input (switches)</code></td><td>Read input from switches (kernel)</td><td align="center">I</td></tr>
    <tr><td>OUT</td><td><code>output = Reg[rs]</code></td><td>Display value on 7-segment display (kernel)</td><td align="center">I</td></tr>
    <tr><td colspan="4"><b>Hard Disk (OS Extension)</b></td></tr>
    <tr><td>HDR</td><td><code>rd = HD[rs][rt]</code></td><td>Read sector <code>rt</code> from track <code>rs</code></td><td align="center">R</td></tr>
    <tr><td>HDA</td><td><code>track = rs; sector = rt</code></td><td>Latch address for next disk write</td><td align="center">I</td></tr>
    <tr><td>HDW</td><td><code>HD[track][sector] = rs</code></td><td>Write word to latched disk address</td><td align="center">I</td></tr>
    <tr><td colspan="4"><b>Instruction Memory (OS Extension)</b></td></tr>
    <tr><td>SINST</td><td><code>IM[rs + offset] = rt</code></td><td>Write instruction word to physical Instruction Memory</td><td align="center">I</td></tr>
    <tr><td colspan="4"><b>Process &amp; System Control (OS Extension)</b></td></tr>
    <tr><td>RUNP</td><td><code>KPC = next PC; PC = EPC; mode = user</code></td><td>Transfer CPU control to user process</td><td align="center">I</td></tr>
    <tr><td>ENDP</td><td><code>cause = 1; mode = kernel; PC = KPC</code></td><td>Terminate process and return to OS</td><td align="center">I</td></tr>
    <tr><td>MTSR</td><td><code>SysReg[imm] = rs</code></td><td>Write to system register (EPC, base, quantum)</td><td align="center">I</td></tr>
    <tr><td>MFSR</td><td><code>rt = SysReg[imm]</code></td><td>Read system register (EPC, cause, KPC, base, quantum)</td><td align="center">I</td></tr>
    <tr><td colspan="4"><b>System Calls (OS Extension)</b></td></tr>
    <tr><td>SYSIN</td><td><code>EPC = next PC; cause = 4; mode = kernel; PC = KPC</code></td><td>Request switch input from OS (returned in <code>$1</code>)</td><td align="center">I</td></tr>
    <tr><td>SYSOUT</td><td><code>EPC = next PC; cause = 3; mode = kernel; PC = KPC</code></td><td>Request 7-segment output of <code>$1</code> via OS</td><td align="center">I</td></tr>
    <tr><td colspan="4"><b>LCD Display &amp; BIOS (OS Extension)</b></td></tr>
    <tr><td>OLCD</td><td><code>LCD = msg[rs], val = rt</code></td><td>Display predefined message and numeric value</td><td align="center">I</td></tr>
    <tr><td>OLCDW</td><td><code>LCD = msg[rs], val = rt (wait)</code></td><td>Display message and wait for button press</td><td align="center">I</td></tr>
    <tr><td>BIOSEND</td><td><code>bios_mode = 0; PC = 0</code></td><td>Exit BIOS and start OS from Instruction Memory</td><td align="center">I</td></tr>
  </tbody>
</table>

---

## Compiler Native Functions (C-)

To allow the entire operating system to be written in C-, the compiler recognizes predefined built-in functions that emit hardware instructions directly without function-call overhead.

| Function | Generated Instruction(s) | Purpose |
| :--- | :--- | :--- |
| `hd_read(track, sector)` | `HDR` | Reads a 32-bit word from the emulated hard disk |
| `hd_write(data, track, sector)` | `HDA` + `HDW` | Latches track/sector address and writes a word to disk |
| `save_inst(inst, addr)` | `SINST` | Writes an instruction word into physical Instruction Memory |
| `lcd_display(msg, val)` | `OLCD` | Displays a predefined message and decimal parameter on the LCD |
| `lcd_display_wait(msg, val)` | `OLCDW` | Displays a message on the LCD and waits for button confirmation |
| `setbase(base)` | `MTSR` (sel. `3`) | Sets the Data Memory relocation base register |
| `setquantum(quantum)` | `MTSR` (sel. `4`) | Configures the hardware timer quantum (`0` disables preemption) |
| `epc_write(addr)` | `MTSR` (sel. `0`) | Writes the process resume address into `EPC` |
| `epc_read()` | `MFSR` (sel. `0`) | Reads the saved resume address from `EPC` |
| `get_exception_id()` | `MFSR` (sel. `1`) | Reads the cause ID of the last exception/interrupt |
| `runp()` | `RUNP` | Saves `KPC`, resets timer, enters user mode, and jumps to `EPC` |
| `save_context()` | 31× `SW` | Saves registers `$1`–`$31` into the active frame (`1024 - i`) |
| `restore_context()` | 31× `LW` | Restores registers `$1`–`$31` from the active frame (`1024 - i`) |
| `mem_read(addr)` | `LW` | Reads from an absolute Data Memory address |
| `mem_write(val, addr)` | `SW` | Writes to an absolute Data Memory address |

### Compilation Modes
The compiler accepts a target flag to distinguish privileged and unprivileged binaries:
- **`--os`:** Compiles `input()`/`output()` directly to `IN`/`OUT` and appends `HALT` at the end of `main()`.
- **`--user`:** Compiles `input()`/`output()` to `SYSIN`/`SYSOUT` (passing data through register `$1` / `$io`) and appends `ENDP` at the end of `main()`.

In both modes, binaries are generated starting at logical address `0` with stack and frame pointers (`$sp`, `$fp`) initialized to `992`, reserving offsets `993–1023` for context saving. Shift operators (`<<`, `>>`) map to `SLL`/`SRL` with constant shift amounts in `0–31`.

---

## Operating System Features

- **Boot & Self-Test (BIOS):** Runs **startup diagnostics** and loads the OS from the emulated hard disk into Instruction Memory.
- **Process Management:** Supports **single-tasking** and **multitasking** modes with **preemptive Round-Robin scheduling** for up to 10 processes.
- **Memory Management:** Partitions memory between the kernel and user processes using **hardware base-register relocation**.
- **File System:** Manages up to 15 user programs on disk with **listing**, **renaming**, **logical deletion**, and **on-board creation** via switches.
- **I/O & System Calls:** Mediates all peripheral access through **`SYSIN` and `SYSOUT` traps**, keeping the LCD exclusive to the kernel.

## Repository Structure

```text
├── compiler/       # C- compiler source (Flex/Bison), binary, and generated artifacts
├── os/             # Operating system kernel source code in C- (os.c)
├── processor/      # SystemVerilog/Verilog modules for the MIPS-32 CPU, memory, and peripherals
├── docs/           # Full technical report (report.pdf), diagrams, and FPGA test figures
└── README.md       # Project documentation