# Benchmark & Verification Report (`omega-resir`)

- **ORES01 (`sovereign_brain.ores`) Semantic ID:** `1813e3e522d7ff090862a259d72cd2c83c33495741e2817ef2697897ddc1615a`
- **ORES02 (`qwen_layer_resident.ores`) Semantic ID:** `76b9de50923676ec3ffdae9da76d879e31fef6bd2d7450c1b6f638adac929987`
- **Compiler Pin (macOS `a64macos` `omc`):** `68a590c37dfb1ec37a183f0032e02db1570db299266f574f65556edfc70feb9c`
- **Compiler Pin (Spark AArch64 Linux `omc`):** `85b84c6de85083e4d9d2368015c1ddcab3d863aada922be0e63d774dddf23134`
- **Wolfram Verification Receipt:** [receipts/wolfram_math_check.txt](../../receipts/wolfram_math_check.txt) (`WolframLanguageEvaluator`, session `Y1V8afYu`)

> Note: Per [SOVEREIGNTY.md](../../SOVEREIGNTY.md), all external Node.js, WebAssembly, and SPIR-V runner dependencies were removed. Every timing harness (`resir_timer.om`), binary mutator (`resir_tool.om`), capsule packer (`resir_capsule.om`), compiler (`resir_cc.om`), and native Mac HUD (`resir_hud.om`) is 100% pure seeded Omega (`OM-2`).

---

## 1. `ORES02` (`qwen_layer_resident.ores`) — W4 Quantized Resident Transformer (`1,000 × 4` Layers)

Bit-exact 64-bit `Q16.16` fixed-point execution (`RMSNORM` -> `ROPE` -> `GEMM_W4` -> `ATTENTION_GQA` -> `SWIGLU` -> `RESIDUAL_ADD`) over `1,000` timed iterations (`4,000` transformer layer passes), verified with runtime trap invariant (`INVARIANT_CHECK parity=0`):

| Target Backend | Chip Profile | Binary Size | 5-Trial Timing (min / median / max) | Throughput (median / peak) | Exact Deterministic Output | Status |
|---|---|---|---|---|---|---|
| **DGX Spark Grace CPU** | `grace-x925` (`arm64-linux`) | Static ELF (`13,484 B`, `0` dyn deps) | `344.47 ms` / **`365.04 ms`** / `371.97 ms` | **`10,958`** / **`11,612`** layers/s | `LAYER_OUT_HASH=11707745888376377915` (`parity=0`) | `HOST-VERIFIED` |
| **Apple Silicon CPU** | `apple-m` (`a64macos`) | Signed Mach-O (`51,152 B`) | `533.92 ms` / `538.35 ms` / `665.93 ms` | `7,430` / `7,492` layers/s | `LAYER_OUT_HASH=11707745888376377915` (`parity=0`) | `HOST-VERIFIED` |
| **Intel/AMD x86-64 ELF** | `intel-x64` (`x64-qemu`) | Static ELF (`95,216 B`, `0` dyn deps) | `4,015.75 ms` / `4,028.19 ms` / `4,030.77 ms` | `993` / `996` layers/s (`qemu-x86_64`) | `LAYER_OUT_HASH=11707745888376377915` (`parity=0`) | `ELF BUILT` + `EMULATED` |
| **RISC-V RV64GC ELF** | `rv64-rvv` (`EM_RISCV=243`) | **`308 B`** static ELF (`0` dyn deps) | `3.394 ms` / `3.689 ms` / `3.762 ms` (wall, `resir_timer`) | `2.71M` / `2.95M` steps/s (`10,000` steps) | Exited `0`; 1-bit mutant caught (`exit 1`) | `ELF BUILT` + `EMULATED` |
| **Intel Xe2 / Xe3 GPU** | `intel-xe2` / `intel-xe3-ptl` | `1,168 B` (`73` 128-bit EU insns, `0` loop loads) | — | — | `XE_MATH`+`XE_MADM`+`XE_SEL`; `intel_xe_isa check` exit `0`; zero-SWSB mutant `exit 1` | `ISA-VALIDATED` · GPU `NOT_RUN` |
| **Blackwell GB10 SM121** | `sm121` (`apu-gb10`, `rtx5090`) | `512 B` (`32` 128-bit SASS insns) + `200 B` `HXP1` | — | — | `monk_check` (`hazards=0`, `stall_ref=200`); tamper `exit 12`; shave `exit 17` | `MONK-VERIFIED` · GPU `NOT_RUN` |

Wolfram-verified `ORES02` speedups ([receipts/wolfram_math_check.txt](../../receipts/wolfram_math_check.txt)):
- Spark Grace ARM64 median beats Apple Silicon Mach-O median by **`1.475×`** (**`1.550×`** min-to-min).
- Spark Grace ARM64 beats Spark QEMU x86-64 median by **`11.035×`** (Apple Silicon beats QEMU x86-64 by **`7.483×`**).

---

## 2. `ORES01` (`sovereign_brain.ores`) — Reversible Holographic Equilibrium (`10,000` Fwd + `10,000` Rev Steps)

| Target Backend | Chip Profile | Artifact Format | 5-Trial Timing (min / median / max) | Throughput (median / peak) | Parity & Recovery | Status |
|---|---|---|---|---|---|---|
| **DGX Spark Grace CPU** | `grace-x925` (`arm64-linux`) | Static ELF (`22,560 B`, `0` dyn deps) | `1.635 ms` / **`1.639 ms`** / `3.379 ms` | **`12.49B`** / **`12.53B`** bit-passes/s | `err_bits=0`, `8/8` holographic, `40%` healed, `50%` abstained | `HOST-VERIFIED` |
| **Apple Silicon CPU** | `apple-m` (`a64macos`) | Signed Mach-O (`67,568 B`) | `2.712 ms` / `3.061 ms` / `3.350 ms` | `6.69B` / `7.55B` bit-passes/s | Identical `8/8` (`hdist=[363,378,364,399,361,385,375,369]`) | `HOST-VERIFIED` |
| **Intel/AMD x86-64 ELF** | `intel-x64` (`x64-qemu`) | Static ELF (`0` dyn deps) | `47.93 ms` / `58.49 ms` / `62.38 ms` | `0.350B` / `0.427B` bit-passes/s | Identical `8/8` + noise sweep under `qemu-x86_64` | `ELF BUILT` + `EMULATED` |
| **RISC-V RV64GC ELF** | `rv64-rvv` (`EM_RISCV=243`) | **`308 B`** static ELF (`0` dyn deps) | `2.326 ms` / `2.766 ms` / `3.858 ms` (wall, `resir_timer`) | `0.926B` / `1.100B` bit-passes/s (`128b`) | `10,000` fwd/rev (`exit 0`); mutant caught (`exit 1`) | `ELF BUILT` + `EMULATED` |
| **Intel Xe2 / Xe3 GPU** | `intel-xe2` / `intel-xe3-ptl` | `1,360 B` (`85` 128-bit EU insns) | — | — | `intel_xe_isa check` (`loop_lsc_loads=0`); mutant `exit 1` | `ISA-VALIDATED` · GPU `NOT_RUN` |
| **Blackwell GB10 SM121** | `sm121` (`apu-gb10`, `rtx5090`) | `512 B` (`32` insns) + `200 B` `HXP1` | — | — | `monk_check` (`hazards=0`, `stall_ref=188`); `exit 12`/`exit 17` | `MONK-VERIFIED` · GPU `NOT_RUN` |

Wolfram-verified `ORES01` speedups:
- Spark Grace ARM64 median beats Apple Silicon median by **`1.867×`** (`min` vs Mac median: **`1.872×`**).
- Spark Grace ARM64 median beats Spark QEMU x86-64 median by **`35.68×`** (`35.78×` peak).

---

## 3. Packaging, Native HUD & 11 Fail-Closed Controls

- **`ORESSD01` `< 4 KB` Compile-on-Arrival Pure Seeds:**
  - `receipts/sovereign_brain.seed`: `2,314 B` (`56.49%` of `4,096 B` cap, `1,782 B` headroom).
  - `receipts/qwen_layer_resident.seed`: `2,173 B` (`53.05%` of `4,096 B` cap, `1,923 B` headroom).
  - Extract -> `resir_cc` compiles and reproduces `LAYER_OUT_HASH=11707745888376377915`; 1-byte tamper exits `74`.
- **`OMCAPS01` Self-Unpacking Universal Capsules:**
  - `receipts/sovereign_brain.omcaps`: `118,469 B` (`9` verified sections).
  - `receipts/qwen_layer_resident.omcaps`: `167,543 B` (`9` verified sections: `ORES/CHIP/MACO/A64E/X64E/RV64/XEEU/SM21/HXP1`).
  - Extracted ARM64 ELF and Mach-O payloads execute identically; 1-byte tamper in header/TOC/payload exits `75`.
- **`resir_hud` Native macOS AppKit Desktop Window:**
  - Cross-compiled on Spark via `@ng front-ir` -> `@ng opt` -> `@ng a64 macho` -> signed ad-hoc on Apple Silicon (`bin/resir_hud`).
  - `RESIR_HUD_CHECK=1 ./bin/resir_hud` verified `appkit=1 window=1 text_len=2617 chips=24 ores02_run=1 seed_magic=1 caps_magic=1` -> `RESIR_HUD_CHECK PASS` ([receipts/mac_hud_check.txt](../../receipts/mac_hud_check.txt)).
- **11 Negative Controls Verified:** `exit 71` (swap in `ORES01`/`ORES02` loop), `exit 72` (`REQ_SMEM > 65,536 B`, `REQ_REGS > 15`, and `future-chip-2030` dynamic `chips.tsv` overload), `exit 110` (`OM-2` Trap 10 reversible & invariant mutants), `exit 1` (Xe2 zero-SWSB & RV64 mutants), `exit 12`/`exit 17` (SM121 tamper & stall shave), `exit 74` (`ORESSD01` tamper), `exit 75` (`OMCAPS01` tamper).

---

## 4. Live Spark Thermal State vs. NVIDIA Linux Driver Status (`NOT_RUN`)

**Blunt Hardware Status on DGX Spark (`spark-b87b`):**
- PCI device `000f:01:00.0` (NVIDIA GB20B `10de:2e12`) has **`driver=UNBOUND`** on Linux. `nvidia-smi` fails (`no NVIDIA driver running`), and `vfio-pci` is blocked by ACPI IORT RMR (`remap_permitted=0`).
- Therefore:
  1. **Physical GPU silicon execution (`sm121`, `intel-xe2`, `amd-*`) is `NOT_RUN` today.**
  2. **A live side-by-side `nvidia.ko` vs. bare-metal GPU power/heat/fan A/B benchmark is `NOT_RUN` today** on this host (requires cold-booting `SPARK.EFI` at the physical console).

**What WAS Measured Live Today (Spark CPU + QEMU Gate — [receipts/spark_hwmon_telemetry.txt](../../receipts/spark_hwmon_telemetry.txt)):**
- Before `verify_spark.sh` (`2026-11-27T19:35:20Z`): `acpitz` zone 0 `51.6°C`, zones 1–6 `44.3°C–51.6°C`, NVMe `42.85°C–45.85°C`, WiFi `40.0°C`.
- After `verify_spark.sh` (`2026-11-27T19:35:48Z`): `acpitz` zone 0 `51.6°C -> 53.4°C` (`+1.8°C`), zone 4 `46.6°C -> 53.4°C` (`+6.8°C`), NVMe `42.85°C–46.85°C`, WiFi `42.0°C`.
- Fan tachometer (`fan*_input`) and board wattmeters (`power*_input`) are **not exposed** under Spark's Linux `hwmon` while NVIDIA drivers are unloaded.

**Reference Baseline From Archived Spark `nvidia.ko` Receipts (Read-Only Historical Evidence in `omega-mv`):**
- On `2026-11-20` when `nvidia.ko` WAS loaded on this Spark hardware (`omega-mv/evidence/q38-stress-gb10-20261120T143359Z/telemetry-summary.csv`), `nvidia-smi` recorded idle GPU power **`4.96 W` (`46°C`)** jumping **`9.51×`** to **`47.15 W` (`56°C`, `+10°C`)** under tensor core load (with no fan RPM field exposed on GB10).
- On `2026-11-12` (`omega-mv/evidence/a64efi-dgx-spark-20261112/RESULT.txt`), bare-metal `a64efi` (zero Linux, zero `nvidia.ko`) enumerated `000f.01.00.0 id 2e1210de` directly from firmware. *(Historical context only — not claimed as `omega-resir` GPU silicon execution.)*
