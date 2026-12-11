# Offline QR Field Triage Kit Receipts (`2026-12-11`)

This folder holds the self-contained, offline-verifiable artifacts for the two reference field-triage recipes in `programs/triage/`:

1. **`ecg_anomaly_ssm.ores` (`184 B`)**: 64-sample fixed-point biosignal recurrence (`GDN_STATE_STEP`, `STEPS 8`, `REQ_SMEM 32768`, `REQ_REGS 24`).
2. **`hazard_plume_pde.ores` (`186 B`)**: 8x8 2D diffusion stencil (`STENCIL_2D`, `STEPS 8`, `REQ_SMEM 16384`, `REQ_REGS 24`).
3. **`bad_triage_dram_spill.ores` (negative control)**: places `OP DRAM_LOAD` inside `BEGIN_RESIDENT_LOOP .. END_RESIDENT_LOOP`; rejected before execution with `exit 71`.

> **Honest Scope Notice:** Open-source reference compute demonstration only. Not an FDA-cleared diagnostic medical device and not an announced partnership with any relief agency or satellite provider. Physical GPU execution of generated GPU outputs (`sm121`, `intel-xe2`, `amd-mi300x`) in this bundle is `NOT_RUN` (static verifier gates only).

## Verified 5-Way Seeded & 4-Way Live-I/O Bit-Exact Parity

| Recipe | Recipe Size | `ORESSD01` Seed | `.wasm` Size | QR SVG (Ver 8, 49x49) | 5-Way Seeded `COMPUTE_OUT_HASH` (Mac / Grace / x64 / RV64 / Wasm) | 4-Way Live-I/O `COMPUTE_OUT_HASH` (Mac / Grace / x64 / Wasm `resir_run_mem(8)`) |
|---|---:|---:|---:|---:|---:|---:|
| `ecg_anomaly_ssm` | 184 B | 2,141 B | 566 B | 8,711 B | `13965638252629275136` | `803650099181101709` (`ecg_arrhythmia_fixture.bin`, 0 diffs / 512 B) |
| `hazard_plume_pde` | 186 B | 2,143 B | 652 B | 8,844 B | `119892975826172914` | `5516844628211092877` (`wildfire_hotspot_fixture.bin`, 0 diffs / 512 B) |

## Independent Oracle & Fail-Closed Negative Controls

- **Independent QR Scanner Round-Trip (`zbarimg 0.23.95` on `rsvg-convert` 600x600 PNGs):**
  - `ecg-qr.svg` -> decoded payload matches `programs/triage/ecg_anomaly_ssm.ores` (`184/184` bytes exact).
  - `plume-qr.svg` -> decoded payload matches `programs/triage/hazard_plume_pde.ores` (`186/186` bytes exact).
- **Independent WebAssembly Validation:** `wasm-validate` PASS on both `ecg.wasm` (`566 B`) and `plume.wasm` (`652 B`), plus `wasmtime --invoke resir_run` bit-exact match.
- **Fail-Closed Negative Controls:**
  - `bad_triage_dram_spill.ores` -> `resir_cc check-contract` exits `71` (`ERR_SWAP_IN_LOOP`).
  - 1-byte flipped `ecg.seed` -> `resir_tool seed-verify` exits `74`.
  - 1-byte export-name flipped `ecg.wasm` -> `resir_cc audit-wasm` exits `81`.
  - Script-injected `ecg-qr.svg` -> `resir_qr verify` exits `74`.
- **Host Verification Gates:** `MAC_RESIR_GATE PASS` (Apple Silicon macOS) and `SPARK_RESIR_GATE PASS` (DGX Spark Grace ARM64 + QEMU x86-64 + QEMU RV64GC).

## Re-Verify Checksums Offline

```sh
cd receipts/triage-qr-20261211
shasum -a 256 -c SHA256SUMS.txt
```
