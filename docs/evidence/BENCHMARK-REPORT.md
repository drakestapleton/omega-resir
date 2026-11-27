# Benchmark & Verification Report (`omega-resir`)

- **Semantic Identity (`SHA-256` of `programs/sovereign_brain.ores`):** `1813e3e522d7ff090862a259d72cd2c83c33495741e2817ef2697897ddc1615a`
- **Compiler Pin (macOS `a64macos` `omc`):** `68a590c37dfb1ec37a183f0032e02db1570db299266f574f65556edfc70feb9c`
- **Compiler Pin (Spark AArch64 Linux `omc`):** `85b84c6de85083e4d9d2368015c1ddcab3d863aada922be0e63d774dddf23134`
- **Quantities Computed Via:** Wolfram Engine (`WolframLanguageEvaluator`) directly from the 5-trial receipt logs under [receipts/](file:///Users/drakestapleton/workspace/omega-resir/receipts/).

---

## 1. Execution & Validation Summary Across All 8 Backends

All outputs below come from compiling one 20-line input ([programs/sovereign_brain.ores](file:///Users/drakestapleton/workspace/omega-resir/programs/sovereign_brain.ores)) with one pure seeded `OM-2` compiler ([resir_cc.om](file:///Users/drakestapleton/workspace/omega-resir/resir_cc.om)) driven by the external [chips.tsv](file:///Users/drakestapleton/workspace/omega-resir/chips.tsv) dictionary.

| Target Backend | Chip Profile Tested | Artifact Format & Size | 5-Trial Timing (min / median / max) | Throughput (median / peak) | Parity & Correctness | Evidence Badge |
|---|---|---|---|---|---|---|
| **DGX Spark Grace CPU** | `grace-x925` (scheduled across X925 + A725) | Static Linux ARM64 ELF (`0` dyn deps) | `1.637 ms` / `3.361 ms` / `3.417 ms` (`X925` min `1.637 ms`, `A725` `~3.38 ms`) | `6.09B` / **`12.51B`** bit-passes/s (`212.7B` gate-ops/s peak) | `10,000` fwd/rev (`0` err bits), `8/8` holographic, `40%` healed, `50%` abstained | `HOST-VERIFIED` |
| **Apple Silicon CPU** | `apple-m` | Signed Mach-O ARM64 | `3.022 ms` / `3.452 ms` / `4.863 ms` | `5.93B` / `6.78B` bit-passes/s | Bit-exact match with Spark Grace & x64 (`err_bits=0`, `8/8`) | `HOST-VERIFIED` |
| **Universal WebAssembly (Spark)** | `wasm-universal` (`Node v24.21`) | `13,903 B` `.wasm` (`2×` byte-exact) | `1.486 ms` / **`1.491 ms`** / `4.040 ms` | `5.16B` / `5.17B` bit-passes/s (`256b` lane kernel) | `rev_err=0`, `avalanche=131/256`, exact `hdist=[363,378,364,399,361,385,375,369]` | `HOST-VERIFIED` |
| **Universal WebAssembly (MacBook)** | `wasm-universal` (`Node v22.18`) | Same Spark-built `.wasm` (`13,903 B`) | `1.445 ms` / `1.660 ms` / `3.476 ms` | `4.63B` / `5.32B` bit-passes/s (`256b` lane kernel) | Identical results across macOS + Linux | `HOST-VERIFIED` |
| **Intel & AMD x86-64 ELF** | `intel-x64` (`x64-linux`) | Static Linux x86-64 ELF | `47.97 ms` / `48.12 ms` / `59.20 ms` | `0.426B` / `0.427B` bit-passes/s (`qemu-x86_64`) | Bit-exact match with Apple Silicon & Spark Grace (`8/8`) | `ELF BUILT` + `EMULATED` |
| **RISC-V 64-bit ELF** | `rv64-rvv` (`EM_RISCV=243`) | **`308 B`** static RISC-V ELF (`0` dyn deps) | `5.24 ms` / `5.76 ms` / `5.87 ms` (wall w/ `qemu-riscv64`) | `0.445B` / `0.489B` bit-passes/s (`128b` Feistel) | `10,000` fwd/rev (`exit 0`); 1-bit mutant caught (`exit 1`) | `ELF BUILT` + `EMULATED` |
| **Vulkan 1.3 SPIR-V** | `spirv-vulkan` / `amd-mi300x` / `amd-strix-halo` | `130,592 B` `.spv` (`8,772` lines disasm, `2×` exact) | — | — | Passes `spirv-val --target-env vulkan1.3` (`exit 0`) | `SPEC-VALIDATED` · GPU Silicon `NOT_RUN` |
| **Intel Xe2 / Xe3 GPU** | `intel-xe2` / `intel-xe3-ptl` | `1,360 B` (`85` 128-bit EU insns, `0` loop loads) | — | — | Passes pure-OM-2 `intel/xe/isa check`; zero-SWSB mutant caught (`exit 1`) | `ISA-VALIDATED` · GPU Silicon `NOT_RUN` |
| **Blackwell GB10 SM121** | `sm121` (`rtx5090`, `apu-gb10`, `spark-ring`) | `512 B` (`32` 128-bit SASS insns, `0` `LDG`/`STG` in loop) | — | — | Passes pure-OM-2 `monk_check` (`hazards=0`, `stall_ref=188`); mutants caught (`exit 12`, `exit 17`) | `MONK-VERIFIED` · GPU Silicon `NOT_RUN` |

Speedup notes (Wolfram-verified):
- On Spark `Cortex-X925` specifically (`1.637 ms` min / `1.650 ms` X925 median): **`1.85×`** faster peak and **`2.09×`** faster steady median than Apple Silicon (`3.022 ms` min / `3.452 ms` median; **`4.48×`** vs initial cold Apple run `7.332 ms` / `1.637 ms`).
- Spark `grace-x925` native beats emulated `qemu-x86_64` by **`29.40×`** (`48.12 ms / 1.637 ms`).

---

## 2. Negative Controls & Security / Physics Refusals

All 8 negative controls failed closed with the exact expected non-zero exit codes:

1. **Slow DRAM inside loop (`bad_swap_in_loop.ores`):** Compile refusal `exit 71` (`ERR_SWAP_IN_LOOP`) — [neg1_swap_loop.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/neg1_swap_loop.txt).
2. **Exceeding chip scratchpad (`bad_over_smem.ores`, `98,304 B`):** Accepted on `sm121` (`101,376 B`) and `intel-xe2` (`131,072 B`), refused on `amd-strix-halo` (`65,536 B`) at `exit 72` (`TDK_ERR_2`) — [neg2_over_smem.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/neg2_over_smem.txt).
3. **Exceeding CPU register count (`bad_over_regs.ores`, `48` regs):** Refused raw on `intel-x64` and `x64-linux` (`15` GPRs) at `exit 72` (`TDK_ERR_3`) — [neg3_over_regs.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/neg3_over_regs.txt).
4. **1-bit corrupted reverse loop on Apple Silicon (`brain_mutant`):** Trapped at runtime `exit 110` (`OM-2 Trap 10: ENSURES eq result 0`) — [neg4_rev_mutant.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/neg4_rev_mutant.txt).
5. **1-bit corrupted reverse loop on RISC-V (`brain_rv64_mut.elf`):** Valid instruction bit flip (`shamt` `17 -> 16`) caught by hardware equivalence check (`exit 1`) — [neg_rv64_mutant.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/neg_rv64_mutant.txt).
6. **Zero-scoreboard mutant on Intel Xe2 (`intel_xe_mut.bin`):** Refused by `intel/xe/isa check` (`exit 1`) — [neg_intel_xe_mutant.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/neg_intel_xe_mutant.txt).
7. **Unsigned tamper + hazard mutant on Blackwell SM121:** Unsigned byte tamper refused `exit 12` (`digest-spoof`), self-signed `2`-cycle stall hazard refused `exit 17` (`sm121-hazard`) — [neg_sm121_tamper.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/neg_sm121_tamper.txt), [neg_sm121_mutant.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/neg_sm121_mutant.txt).
8. **Zero-recompile maintainer test (`future-chip-2030`):** Adding one new row to a copy of `chips.tsv` compiled and contract-checked cleanly (`300,000 B` SMEM overload caught `exit 72` against the `262,144 B` limit) with zero compiler edits — [neg5_future_chip.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/neg5_future_chip.txt).

---

## 3. Live Spark Thermal State vs. NVIDIA Linux Driver Status (`NOT_RUN`)

**Blunt Hardware Status on DGX Spark (`spark-b87b`):**
- PCI device `000f:01:00.0` (NVIDIA GB20B `10de:2e12`) currently has **`driver=UNBOUND`** on Linux. `nvidia-smi` exits with failure because `nvidia.ko` is not loaded, and `vfio-pci` is blocked by ACPI IORT RMR (`remap_permitted=0`).
- Therefore:
  1. **Live GPU silicon execution (`sm121`, `intel-xe2`, `amd-*`) is `NOT_RUN` today.**
  2. **A live side-by-side `nvidia.ko` vs. bare-metal GPU power/heat/fan run is `NOT_RUN` today** on this host. Running raw `.om` GPU instructions directly without Linux requires cold-booting `SPARK.EFI` at the physical console.

**What WAS Measured Live Today (Spark CPU & Thermal Zones — [spark_hwmon_telemetry.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/spark_hwmon_telemetry.txt)):**
- Before Spark verification gate: `acpitz` zones `48.3°C` to `54.0°C`; NVMe `47.85°C–51.85°C`; WiFi `45.0°C`.
- After Spark 7-backend gate: `acpitz` zone 0 `54.0°C -> 54.7°C` (`+0.7°C`), zone 4 `53.2°C -> 54.7°C` (`+1.5°C`), remaining zones `48.4°C–54.3°C`.
- Fan tachometer (`fan*_input`) and real-time board wattmeters (`power*_input`) are **not exposed** under Spark's Linux `hwmon` (`hwmon0..hwmon2`) with the NVIDIA driver unloaded.

**Reference Baseline From Archived Spark `nvidia.ko` Receipts (Read-Only Historical Evidence in `omega-mv`):**
- On `2026-11-20` when `nvidia.ko` WAS active on this exact Spark hardware ([telemetry-summary.csv](file:///Users/drakestapleton/workspace/omega-mv/evidence/q38-stress-gb10-20261120T143359Z/telemetry-summary.csv), [telemetry-by-command.csv](file:///Users/drakestapleton/workspace/omega-mv/evidence/q38-stress-gb10-20261120T143359Z/telemetry-by-command.csv)), `nvidia-smi` recorded **quiet idle GPU `4.96 W` (`46°C`, `208 MHz`)** jumping **`9.51×`** to **`47.15 W` max (`56°C`, `2,535 MHz`)** under tensor core load (with no fan RPM field exposed by `nvidia-smi` on GB10).
- On `2026-11-12` ([RESULT.txt](file:///Users/drakestapleton/workspace/omega-mv/evidence/a64efi-dgx-spark-20261112/RESULT.txt)), bare-metal `a64efi` (zero Linux, zero `nvidia.ko`) enumerated `000f.01.00.0 id 2e1210de` directly from firmware. *(Historical baselines only — never claimed as live `omega-resir` GPU execution.)*
