# RISC-V IoT Root-of-Trust IP with RO-PUF (`rot-puf-ip`)

![Status](https://img.shields.io/badge/status-v0.1%20prototype-blue)
![Language](https://img.shields.io/badge/HDL-Verilog--2005-green)
![Sim](https://img.shields.io/badge/sim-Icarus%20Verilog-orange)
![Synth](https://img.shields.io/badge/synth-Yosys-purple)
![CI](https://github.com/Verma-Yatharth/rot-puf-ip/actions/workflows/ci.yml/badge.svg)

A modular, synthesizable **Hardware Root-of-Trust (RoT)** IP core designed for RISC-V IoT SoCs. Instead of storing root secrets in vulnerable non-volatile memory, it derives device-unique keys on the fly from a **Ring Oscillator Physically Unclonable Function (RO-PUF)**, stabilizes them with a lightweight **Fuzzy Extractor**, protects them inside a lockable/zeroizable **Key Vault**, and exposes control over an **AMBA APB** bus interface.

---

## Architecture

The IP is partitioned into four independent RTL layers:

```text
                       AMBA APB Bus (32-bit MMIO)
                                   │
                    ┌──────────────▼──────────────┐
                    │  Layer 4: rot_apb_wrapper   │  MMIO registers & bus decode
                    └──────────────┬──────────────┘
                                   │
                    ┌──────────────▼──────────────┐
                    │     Layer 3: rot_vault      │  FSM, sticky lock & zeroize
                    └──────┬───────────────┬──────┘
                           │               │
             ┌─────────────▼─────┐   ┌─────▼──────────────┐
             │ Layer 1: RO-PUF   │   │ Layer 2: Stabilizer│
             │ • ring_oscillator │   │ • Majority-vote ECC│
             │ • ro_puf_core     │   │ • Public helper    │
             │ • ro_puf_top      │   │   data generation  │
             └───────────────────┘   └────────────────────┘
```

### Key Features (`v0.1`)
* **Synthesis-Hardened Ring Oscillators:** Inverter stages wrapped with `(* keep_hierarchy *)` to prevent logic optimizers from collapsing delay loops.
* **Fuzzy Extractor / Stabilizer:** 3-bit repetition majority voter with public helper data mask for error-tolerant boot reconstruction without leaking secret bits.
* **Hardware Security Controls:** Sticky `LOCK` (blocks external key reads until hardware reset) and single-cycle `ZEROIZE` (wipes internal secret registers on tamper).
* **Standard Bus Interface:** Zero-wait-state 32-bit AMBA APB peripheral ready for RISC-V SoC integration.

---

## APB Register Map

| Offset | Register | Access | Bits | Description |
| :--- | :--- | :---: | :--- | :--- |
| `0x00` | `CTRL` | W | `[0]` START, `[1]` ENROLL, `[2]` LOCK, `[3]` ZEROIZE | Triggers vault lifecycle operations |
| `0x04` | `STATUS` | R | `[0]` DONE, `[1]` LOCKED | Vault completion and lock status flags |
| `0x08` | `HELPER_IN` | R/W | `[11:0]` | Helper data loaded by firmware during boot reconstruction |
| `0x0C` | `HELPER_OUT` | R | `[11:0]` | Public helper data generated during factory enrollment |
| `0x10` | `KEY_OUT` | R | `[3:0]` | Stabilized key output (forced to `0x0` once locked) |

---

## Repository Layout

```text
rot-puf-ip/
├── rtl/
│   ├── ring_oscillator.v   # Synthesis-hardened inverter loop
│   ├── ro_puf_core.v       # Dual pulse counters, timer & comparator FSM
│   ├── ro_puf_top.v        # Oscillator banks & challenge multiplexers
│   ├── puf_stabilizer.v    # Majority-vote fuzzy extractor & helper mask
│   ├── rot_vault.v         # Key generation controller, lock & zeroize
│   └── rot_apb_wrapper.v   # 32-bit AMBA APB register interface (Top)
├── tb/                     # Unit & full-system Verilog testbenches
├── docs/                   # Architecture notes
└── synth.ys                # Yosys synthesis & structural check script
```

---

## Quickstart

### Prerequisites
* [Icarus Verilog](https://steveicarus.github.io/iverilog/) (`iverilog`, `vvp`)
* [Yosys](https://yosyshq.net/yosys/) (`yosys`)

### 1. Run End-to-End APB Simulation
```bash
iverilog -Wall -o apb_sim \
  rtl/ring_oscillator.v \
  rtl/ro_puf_core.v \
  rtl/ro_puf_top.v \
  rtl/puf_stabilizer.v \
  rtl/rot_vault.v \
  rtl/rot_apb_wrapper.v \
  tb/tb_rot_apb_wrapper.v

vvp apb_sim
```

### 2. Run Logic Synthesis & Structural Checks
```bash
yosys -s synth.ys
```

---

