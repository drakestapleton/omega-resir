# Omega Resir — One Plain Recipe, Any Silicon

![Omega Resir Architecture Overview](assets/omega-resir-hero-twitter.jpg)

> **Public Lighthouse Notice:** Nothing is for sale here. There is no login, no waitlist, no SDK installer, no background phone-home, no telemetry, and zero C/LLVM/CUDA dependency. Every compiler step and check below can be reproduced directly from plain-text files in this folder.

**What this repo actually does in one sentence:**  
You write a 20-line math recipe ([programs/sovereign_brain.ores](file:///Users/drakestapleton/workspace/omega-resir/programs/sovereign_brain.ores)), edit a 1-line-per-chip spreadsheet ([chips.tsv](file:///Users/drakestapleton/workspace/omega-resir/chips.tsv)), and one pure seeded Omega compiler ([resir_cc.om](file:///Users/drakestapleton/workspace/omega-resir/resir_cc.om)) enforces physical memory rules before translating that exact recipe across **24 chip profiles and 8 native/portable backends**.

---

## 1. Plain-English Explanation (For Anyone, Zero Compiler Jargon)

Think of writing code for different processors like writing **one sheet of music** for a piano, a guitar, a synthesizer, and an orchestra:

1. **Step 1 — You write the sheet music once ([programs/sovereign_brain.ores](file:///Users/drakestapleton/workspace/omega-resir/programs/sovereign_brain.ores)).**  
   You only say three plain things: what facts to remember (`FACT ENGINE=OMEGA`), how many reversible steps to run (`10000`), and what fast math happens inside the chip's high-speed loop (`MATMUL_WAVE`, `LEAKY_RC_STEP`, `NONLINEAR_MUX`). There is zero Apple, Intel, AMD, or NVIDIA code in the recipe.
2. **Step 2 — The compiler reads your chip spreadsheet ([chips.tsv](file:///Users/drakestapleton/workspace/omega-resir/chips.tsv)) and acts as a physics bouncer.**  
   Before writing a single machine instruction, it checks two strict rules:
   - **Rule A (No Slow RAM in Loops):** If your recipe tries to touch slow off-chip DRAM inside `BEGIN_RESIDENT_LOOP`, it refuses immediately (`exit 71`: `ERR_SWAP_IN_LOOP`).
   - **Rule B (Must Fit That Exact Chip):** If your recipe asks for `98,304 B` of fast on-chip memory, it passes NVIDIA `sm121` (`101,376 B`) and Intel `intel-xe2` (`131,072 B`), but refuses AMD `amd-strix-halo` (`65,536 B`) before producing a broken binary (`exit 72`).
3. **Step 3 — It translates the notes into each chip's native language.**  
   Your one 20-line file becomes Apple Mach-O, Spark Grace Linux ELF, x86-64 ELF, RISC-V ELF, WebAssembly `.wasm`, Vulkan SPIR-V `.spv`, Intel Xe2/Xe3 GPU binary, and Blackwell SM121 Tensor Core SASS.

---

## 2. Side-by-Side: What Your One Recipe Becomes

| Line in Your 20-Line `.ores` Recipe | Apple Silicon / Spark Grace / x86-64 / RISC-V | WebAssembly & Vulkan SPIR-V | Intel Xe2 / Xe3 GPU (`128b` EU) | NVIDIA Blackwell (`sm121` SASS) |
|---|---|---|---|---|
| `FACT ENGINE=OMEGA` (+ 7 more) | Baked directly into code words `wave_w(0..15)` — zero weight RAM | `wave_lo`/`wave_hi` + `f_hdist(0..7)` scalar pure functions | Preloaded once before loop (`lsc_load`) | Preloaded once (`LDC` / `S2R`) before loop |
| `REV_STEPS 10000` | `10,000` fwd + `10,000` rev loops + runtime `ensures eq result 0` trap (`exit 110`) | `rev_err(10000n) === 0n` + exact `131/256` avalanche | Bounded resident loop (`cycles <= 16`) | Bounded resident loop (`pc=16..25`) |
| `OP MATMUL_WAVE` | 1,024-bit holographic popcount convergence | Exact bit-parallel `pop64` + `xor` convergence | `XE_MUL` (`0x41`) + `XE_ADD` (`0x40`) | `HMMA.16816` Tensor Core op (`op 16`) |
| `OP LEAKY_RC_STEP` | Integer/fixed-point damped leaky accumulator | Exact modular 64-bit mixing step | `XE_MUL` + `XE_ADD` (`SWSB_DIST1`) | `FFMA` (`op 33`) on resident registers |
| `OP NONLINEAR_MUX` | Nonlinear bitwise Feistel mux (`or/and/not/rotr/rotl`) | Expanded shift-or rotate Feistel mux | `XE_SEL` (`0x62`) mux instruction | `LOP3.LUT` 3-input hardware gate (`op 51`) |
| `DRAM_LOAD` in loop | **Blocked at compile time (`exit 71`)** | **Blocked at compile time (`exit 71`)** | **0 `XE_SEND` loads inside loop** | **0 `LDG`/`STG` loads inside loop** |

---

## 3. How Anyone Adds a Brand-New Future Chip in 1 Line (No Compiler Edits)

You do **not** have to recompile or edit `resir_cc.om` when a new processor comes out. Just add **one tab-separated row** to [chips.tsv](file:///Users/drakestapleton/workspace/omega-resir/chips.tsv) with that chip's limits:

```text
future-chip-2030	FutureCorp	Quantum-2030	1	21	intel-xe	128	128	262144	16	256	32768	128	393225	Added in 10 seconds with zero recompile
```

Then run:

```sh
./bin/resir_cc --chips my_chips.tsv matrix programs/sovereign_brain.ores
./bin/resir_cc --chips my_chips.tsv emit future-chip-2030 programs/sovereign_brain.ores out.bin
```

Here is what the key columns in [chips.tsv](file:///Users/drakestapleton/workspace/omega-resir/chips.tsv) mean:
- `id`: Name you pass on the command line (e.g., `intel-xe2`, `apple-m`, `wasm-universal`).
- `exec`: `0` = CPU/WASM, `1` = GPU (`SIMT`), `2` = NPU (`systolic`).
- `backend`: Translator engine (`apple-m`, `arm64-linux`, `x64-linux`, `rv64-elf`, `wasm`, `spirv`, `intel-xe`, `sm121`, or `contract-only`).
- `ngpr`, `smem`, `subgroup`: Registers, fast on-chip scratchpad bytes, and native SIMD/warp width checked before building.

Already verified in [receipts/neg5_future_chip.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/neg5_future_chip.txt): adding `future-chip-2030` in one line automatically compiled AND enforced the `262,144 B` memory cap (`exit 72` on `300,000 B`) with zero compiler changes.

---

## 4. What This Uses From Your Other Omega Repos (Exact Boundary)

This repository **never edits `omega-mv`** and **never touches your model/LLM repositories** (`ollm`, `q36`, etc.). It only composes verified, read-only `.om` building blocks from `omega-mv`:

| File Used Read-Only From `omega-mv` | Role Here |
|---|---|
| `seed/out/omc` | Seeded pure-Omega compiler building `resir_cc` and generated binaries |
| `seed/ng/sha256.om` | FIPS 180-4 SHA-256 `SEMANTIC_ID` source fingerprinting & `HXP1` digest |
| `seed/ng/target/target_desc.om` | Base 24-field hardware contract engine (`tdCheckKernelContract`) |
| `om/encoder/bw_enc_sm121.om` | Pure-Omega 128-bit Blackwell SM121 SASS instruction encoder |
| `seed/helix/monk_check.om` | Pure-Omega mechanical SM121 safety & stall hazard verifier |
| `gpu/intel/xe/isa.om` | Pure-Omega Intel Xe2/Xe3 128-bit EU instruction checker |
| `seed/wasm/irwasm.om` | Pure-Omega OSC IR v1 -> WebAssembly `.wasm` compiler |
| `seed/spirv/vkspirv.om` | Pure-Omega OSC IR v1 -> Vulkan 1.3 SPIR-V `.spv` compiler |

---

## 5. Results, Benchmarks & Honest Status

All timings below are **5-trial distributions verified via Wolfram Engine** ([docs/evidence/BENCHMARK-REPORT.md](file:///Users/drakestapleton/workspace/omega-resir/docs/evidence/BENCHMARK-REPORT.md)):

| Backend | 5-Trial Median | Peak Throughput | Verification Status | Physical GPU Silicon? |
|---|---|---|---|---|
| **DGX Spark Grace CPU (`grace-x925`)** | `3.361 ms` (`1.637 ms` X925 min) | **`12.51B`** bit-passes/s (`212.7B` gate-ops/s) | **`HOST-VERIFIED`** (`8/8`, `err_bits=0`, `0` dyn deps) | Native ARM64 CPU |
| **Apple Silicon MacBook (`apple-m`)** | `3.452 ms` (`3.022 ms` min) | `6.78B` bit-passes/s | **`HOST-VERIFIED`** (`100%` parity with Spark) | Native Apple ARM64 CPU |
| **Universal WebAssembly (`wasm-universal`)** | `1.491 ms` (Spark Node) / `1.660 ms` (Mac Node) | `5.17B` / `5.32B` bit-passes/s | **`HOST-VERIFIED`** (`2×` deterministic `.wasm`) | Runs natively on both hosts |
| **Intel & AMD x86-64 (`intel-x64`)** | `48.12 ms` (`qemu-x86_64`) | `0.427B` bit-passes/s | **`ELF BUILT` + `EMULATED`** (`8/8` exact parity) | Emulated x86-64 (`QEMU`) |
| **RISC-V 64-bit (`rv64-rvv`)** | `5.76 ms` (`qemu-riscv64`) | `0.489B` bit-passes/s | **`ELF BUILT` + `EMULATED`** (`308 B` static ELF, mutant `exit 1`) | Emulated RISC-V (`QEMU`) |
| **Vulkan 1.3 SPIR-V (`spirv-vulkan` / AMD)** | — | — | **`SPEC-VALIDATED`** (`spirv-val vulkan1.3` exit `0`) | **GPU Silicon `NOT_RUN`** |
| **Intel Xe2 / Panther Lake Xe3 (`intel-xe2`)** | — | — | **`ISA-VALIDATED`** (`intel/xe/isa check` exit `0`, mutant `exit 1`) | **GPU Silicon `NOT_RUN`** |
| **NVIDIA Blackwell (`sm121`)** | — | — | **`MONK-VERIFIED`** (`hazards=0`, mutants `exit 12` & `exit 17`) | **GPU Silicon `NOT_RUN`** |

---

## 6. Two Columns You Should Always Read Side-by-Side

| Verify It Yourself Today (MacBook) | What Is NOT Run on Physical GPU Silicon Yet |
|---|---|
| Run `sh verify_mac.sh` (~3 seconds) to build `resir_cc`, check all 24 targets in `chips.tsv`, time 5 Apple Silicon native runs, run 5 Spark-built `.wasm` Node trials, test `future-chip-2030` with zero recompiles, and trigger all negative controls (`exit 71`, `exit 72`, `exit 110`). | **`omega-resir` did NOT execute live on the Spark Blackwell GPU today** and did **NOT** run a live side-by-side `nvidia.ko` GPU power/heat/fan race today. On `spark-b87b`, PCI `000f:01:00.0` currently has `driver=UNBOUND` (`nvidia-smi` fails), so bare-metal GPU execution waits for cold-booting `SPARK.EFI` at the physical console. Intel Xe2/Xe3 and AMD ROCm hardware are also `NOT_RUN` on physical GPU cards. |
| Verify every receipt checksum from repo root: `shasum -a 256 -c receipts/SHA256SUMS.txt`. | Live Linux host thermals on Spark today measured CPU `acpitz` zones rising only `+0.7°C` to `+1.5°C` (`54.0°C -> 54.7°C`) during verification ([spark_hwmon_telemetry.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/spark_hwmon_telemetry.txt)). Archived `2026-11-20` Spark `nvidia.ko` telemetry (`4.96 W` idle -> `47.15 W` max) is documented strictly as historical context in [BENCHMARK-REPORT.md](file:///Users/drakestapleton/workspace/omega-resir/docs/evidence/BENCHMARK-REPORT.md). |

---

## 7. Quick CLI Reference

```sh
# 1. Inspect compatibility across all 24 chips in chips.tsv
./bin/resir_cc matrix programs/sovereign_brain.ores

# 2. Emit native or portable output for any chip ID in chips.tsv
./bin/resir_cc emit apple-m        programs/sovereign_brain.ores build/brain_apple_m.om
./bin/resir_cc emit intel-x64      programs/sovereign_brain.ores build/brain_x64.om
./bin/resir_cc emit rv64-rvv       programs/sovereign_brain.ores build/brain_rv64.elf
./bin/resir_cc emit wasm-universal programs/sovereign_brain.ores build/brain_portable.unit.om
./bin/resir_cc emit intel-xe2      programs/sovereign_brain.ores build/intel_xe2.bin
./bin/resir_cc emit sm121          programs/sovereign_brain.ores build/sm121.sass build/sm121.hxp1

# 3. Use a custom chip dictionary without touching compiler code
./bin/resir_cc --chips custom_chips.tsv emit my-new-chip programs/sovereign_brain.ores out.bin
```
