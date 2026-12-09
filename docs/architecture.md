# Architecture Overview (`v0.1`)

## Design Layers
1. **RO-PUF (`ring_oscillator.v`, `ro_puf_core.v`, `ro_puf_top.v`):** Generates raw response bits by comparing oscillator pulse counts over a configurable window (`WINDOW_CYCLES`). Inverter stages use `(* keep_hierarchy *)` to resist synthesis optimization.
2. **Stabilizer (`puf_stabilizer.v`):** Uses repetition/majority voting and helper data to tolerate bit noise between enrollment and reconstruction.
3. **Key Vault (`rot_vault.v`):** Manages `ENROLL` and `RECONSTRUCT` flows, enforces sticky `LOCK` (masking key output until reset), and supports `ZEROIZE` to clear internal key state.
4. **APB Bus Wrapper (`rot_apb_wrapper.v`):** Exposes 32-bit memory-mapped registers (`CTRL`, `STATUS`, `HELPER_IN`, `HELPER_OUT`, `KEY_OUT`) for RISC-V firmware access.

## Key Assumptions & Limitations (`v0.1`)
- Behavioral/gate-level simulation in Icarus Verilog does not model real-silicon process/voltage/temperature (PVT) variation or physical placement skew.
- 4-bit key width and basic stabilizer are prototyping constructs prior to scaling to wider keys and stronger error correction.

