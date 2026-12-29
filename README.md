# TFG Engine Control Unit

A digital design project developed for **CMP213 – Digital Design** at **Hacettepe University**.

This project focuses on designing a synchronous engine controller using Verilog HDL. The controller manages engine startup, operating modes, cylinder firing sequences, and turbocharger stages based on input signals and engine load.

The main objective was to translate a set of hardware requirements into a working digital system while applying concepts such as finite-state machines, sequential logic, counters, and RTL design.

## Project Overview

The controller operates through four main states:

| State | Encoding | Description |
|---|---|---|
| OFF | `00` | Engine is stopped |
| CRANK | `01` | Engine startup sequence |
| RUN | `10` | Normal engine operation |
| TRIP | `11` | Overheat protection state |

The engine requires three valid crank ticks before entering RUN mode. During normal operation, the controller manages the cylinder firing sequence and adjusts the turbocharger stage according to consecutive engine load samples.

A synchronous reset returns the system to its initial state, while an overheat condition forces the controller into a latched TRIP state.

## Main Components

### 1. Finite-State Machine

The engine controller is built around a four-state finite-state machine (FSM).

State transitions depend on the ignition signal, reset, overheat detection, and startup progress. Priority handling is particularly important because multiple input conditions can occur simultaneously.

### 2. Startup Counter

The startup mechanism uses a counter to track valid crank ticks.

- Each active crank tick increments the counter.
- Inactive ticks do not affect the count.
- After three valid ticks, the controller transitions from CRANK to RUN.

The counter is cleared when the engine leaves its startup sequence.

### 3. Cylinder Firing Sequence

Once the engine reaches RUN mode, a six-sector sequence controls the firing outputs of three cylinders.

| Sector | `fire` | Operation |
|---|---|---|
| 0 | `001` | Cylinder 1 |
| 1 | `000` | No firing |
| 2 | `010` | Cylinder 2 |
| 3 | `000` | No firing |
| 4 | `100` | Cylinder 3 |
| 5 | `000` | No firing |

The sector advances only when `crank_tick` is active. After the sixth sector, the sequence returns to sector 0.

### 4. Turbocharger Control

The turbocharger system has three operating stages:

| Stage | `boost` | `turbo_en` |
|---|---|---|
| BYPASS | `00` | `00` |
| SINGLE | `01` | `01` |
| TWIN | `10` | `11` |

Stage transitions are controlled by consecutive load samples:

| Transition | Condition |
|---|---|
| BYPASS → SINGLE | 2 consecutive nonzero load samples |
| SINGLE → TWIN | 3 consecutive samples with load `11` |
| SINGLE → BYPASS | 2 consecutive samples with load `00` |
| TWIN → SINGLE | 2 consecutive samples with load `00` or `01` |

Load sampling occurs on every eligible rising clock edge in RUN mode, independently of the cylinder firing tick.

## Module Interface

The main module is named `tfg_controller`.

| Signal | Direction | Width | Description |
|---|---|---|---|
| `clk` | Input | 1 | System clock |
| `reset` | Input | 1 | Synchronous reset |
| `ignition` | Input | 1 | Ignition control |
| `crank_tick` | Input | 1 | Crank and firing tick |
| `load` | Input | 2 | Engine load input |
| `overheat` | Input | 1 | Overheat detection |
| `mode` | Output | 2 | Current engine state |
| `boost` | Output | 2 | Turbocharger stage |
| `turbo_en` | Output | 2 | Turbocharger enable signals |
| `fire` | Output | 3 | Cylinder firing outputs |

## Simulation

The design can be compiled and simulated using **Icarus Verilog**.

### Requirements

Before running the simulation, make sure you have:

- **Icarus Verilog** — for compiling and simulating the Verilog design.
- **GTKWave** (optional) — for viewing generated waveform files.
- The controller source file: `tfg_controller.v`.
- The testbench file: `tb_public.v` (if using the provided testbench).

### Compilation

Compile the design and testbench using:

```bash
iverilog -g2012 -s tb_public -o sim tb_public.v tfg_controller.v
```

### Run the Simulation

```bash
vvp sim
```

### Run Extended Examples

```bash
vvp sim +examples +wave
```

If a VCD waveform is generated, it can be inspected using GTKWave:

```bash
gtkwave tfg_public.vcd
```

## Project Information

- **Course:** CMP213 – Digital Design
- **University:** Hacettepe University
- **Project:** TFG Engine Controller
- **Hardware Description Language:** Verilog HDL
- **Simulation:** Icarus Verilog
- **Waveform Viewer:** GTKWave

---

*Developed as part of my digital design coursework at Hacettepe University.*
