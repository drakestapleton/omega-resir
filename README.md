# Omega Resir — One Plain Recipe, Direct Silicon (`ORES01` + `ORES02`)

![Omega Resir Architecture Overview](assets/omega-resir-hero-twitter.jpg)

> **Public Lighthouse & Sovereign Purity Notice:** Nothing is for sale here. There is no login, no waitlist, no SDK installer, no HTTP server, no HTML/CSS/JavaScript/Node.js, no WebAssembly JS runner, no background phone-home, no telemetry, and zero C/LLVM/CUDA dependency. Every tool in this repo is 100% pure seeded Omega (`OM-2`). See [AGENTS.md](AGENTS.md) and [SOVEREIGNTY.md](SOVEREIGNTY.md).

**The everyday problem this solves:**  
Normally, running the same math across laptops, servers, RISC-V chips, and GPUs means juggling C++/LLVM toolchains, Python wrappers, browser shims, and vendor GPU SDKs — and hoping a hot loop doesn't silently spill into slow system memory at runtime.

**How `omega-resir` works (in plain English):**  
Write a short math recipe once ([programs/sovereign_brain.ores](programs/sovereign_brain.ores) for `ORES01` reversible holographic waves, or [programs/qwen_layer_resident.ores](programs/qwen_layer_resident.ores) for `ORES02` W4 quantized transformer layers), keep one plain-text 24-chip spreadsheet ([chips.tsv](chips.tsv)), and run our pure seeded-`OM-2` compiler (`resir_cc.om`) to check physical memory laws before emitting:
1. **Native direct-silicon machine code** (Apple Silicon Mach-O, DGX Spark Grace ARM64 ELF, x86-64 static ELF, RISC-V RV64GC static ELF, Intel Xe2/Xe3 128-bit EU GPU binary, and NVIDIA Blackwell SM121 SASS + `HXP1` Monk proof cert),
2. **`ORESSD01` (`< 4 KB` Compile-on-Arrival Pure Seeds):** `2,173 B` (`53.05%` of `4 KB`) and `2,314 B` (`56.49%` of `4 KB`) carrying the recipe, all 24 chip limits, and SHA-256 self-checks so any machine with `omc` compiles directly on arrival,
3. **`OMCAPS01` Self-Unpacking Universal Capsules:** single-file `118,469 B` / `167,543 B` bundles holding all 9 verified artifacts (`ORES`, `CHIP`, `MACO`, `A64E`, `X64E`, `RV64`, `XEEU`, `SM21`, `HXP1`) checked by full 32-byte SHA-256 digests, and
4. **`resir_hud.om` Native macOS AppKit Inspector:** a pure `.om` desktop window (cross-compiled via `@ng a64 macho`) reading live receipts with zero HTTP/HTML/JS.

---

## 1. Plain-English Workflow (Anyone Can Run It)

1. **Pick or write one `.ores` recipe:**
   - **`ORES01`** ([programs/sovereign_brain.ores](programs/sovereign_brain.ores)): 1,024-bit holographic associative memory (`8/8` `FACT` circuits, `10,000` forward/reverse Feistel steps with `err_bits=0`, equilibrium noise sweep healing `40%` corruption and abstaining cleanly at `50%`).
   - **`ORES02`** ([programs/qwen_layer_resident.ores](programs/qwen_layer_resident.ores)): W4 quantized resident transformer stack (`LAYERS 4`, `HIDDEN 64`, `HEADS 4`, `QUANT W4`, `SEED 1337`, executing `RMSNORM` -> `ROPE` -> `GEMM_W4` -> `ATTENTION_GQA` -> `SWIGLU` -> `RESIDUAL_ADD`) using bit-exact 64-bit `Q16.16` integer arithmetic (`LAYER_OUT_HASH=11707745888376377915` across Apple Silicon, Grace ARM64, and x86-64).
2. **Physical bouncer checks before emitting machine code (`chips.tsv`):**
   - **Zero-Swap Rule (`exit 71`):** Any `DRAM_LOAD` or `DRAM_STORE` inside `BEGIN_RESIDENT_LOOP .. END_RESIDENT_LOOP` fails at compile time (`ERR_SWAP_IN_LOOP` — tested in [bad_swap_in_loop.ores](programs/bad_swap_in_loop.ores) & [bad_transformer_swap.ores](programs/bad_transformer_swap.ores)).
   - **Chip Geometry Fit (`exit 72`):** Checks on-chip scratchpad `REQ_SMEM`, register pressure `REQ_REGS`, warp/subgroup alignment, and `HMMA.16816` tensor support dynamically against all 24 chips in [chips.tsv](chips.tsv). Appending a new chip row requires **zero compiler recompilation** ([neg5_future_chip.txt](receipts/neg5_future_chip.txt)).

---

## 2. Pure Seeded `OM-2` Files in This Repo

| File | Role | Target / Host |
|---|---|---|
| [resir_cc.om](resir_cc.om) | `ORES01` + `ORES02` physics-contracted multi-target compiler (`24` chips) | `omc` (`a64macos` & Linux `aarch64`) |
| [resir_tool.om](resir_tool.om) | Pure-`OM-2` mutator (`flip-byte`, `rv64-mut`, `xe-zero-swsb`, `sm-shave-stall`, `resign-hxp1`) & `ORESSD01` `< 4 KB` seed packer/verifier/extractor | `omc` (`a64macos` & Linux `aarch64`) |
| [resir_capsule.om](resir_capsule.om) | Pure-`OM-2` `OMCAPS01` 9-section universal capsule packer/inspector/extractor (`exit 75` on 1-byte tamper) | `omc` (`a64macos` & Linux `aarch64`) |
| [resir_timer.om](resir_timer.om) | Pure-`OM-2` nanosecond process execution timer (`monons` + `fork` + `execprog` + `waitpid`) for Linux QEMU trials | `omc` (Linux `aarch64` & `x86linux`) |
| [resir_hud.om](resir_hud.om) | Pure-`OM-2` native macOS AppKit `NSWindow` / `NSTextView` desktop inspector (zero HTTP/HTML/JS) | `@ng a64 macho` (`target macos`) |
| [chips.tsv](chips.tsv) | Editable 15-column, 24-chip physical hardware dictionary (byte-identical to `omega-mv/seed/ng/target/chips.tsv`) | Loaded live at runtime |

Read-only `.om` modules composed directly from `omega-mv` (never modified here): `seed/ng/sha256.om`, `seed/ng/target/target_desc.om`, `om/encoder/bw_enc_sm121.om`, `gpu/nvidia/om/codegen/bw_hazard.om`, `seed/helix/hx_dec_ext.om`, `seed/helix/monk_check.om`, `gpu/intel/xe/isa.om`.

---

## 3. Verified Results Across Both Hosts (MacBook + DGX Spark, 5-Trial Medians via Wolfram)

Full receipt tables and Wolfram calculations live in [docs/evidence/BENCHMARK-REPORT.md](docs/evidence/BENCHMARK-REPORT.md) and [receipts/wolfram_math_check.txt](receipts/wolfram_math_check.txt).

| Target Backend | `ORES01` (20,000 steps, 1024b) | `ORES02` W4 Transformer (4,000 layer passes) | Verification Status |
|---|---|---|---|
| **DGX Spark Grace (`grace-x925`)** | `1.635 ms` min / `1.639 ms` med (`12.53B` bit-passes/s peak) | `344.47 ms` min / **`365.04 ms`** med (**`10,958`** layers/s, `1.47×` faster than Mac) | **`HOST-VERIFIED`** (`SPARK_RESIR_GATE PASS`) |
| **Apple Silicon (`apple-m`)** | `2.712 ms` min / `3.061 ms` med (`8/8` exact, `err_bits=0`) | `533.92 ms` min / `538.35 ms` med (`LAYER_OUT_HASH=11707745888376377915`) | **`HOST-VERIFIED`** (`MAC_RESIR_GATE PASS`) |
| **x86-64 ELF (`x64-qemu` on Spark)** | `47.93 ms` min / `58.49 ms` med (`8/8` bit-exact) | `4,015.75 ms` min / `4,028.19 ms` med (`LAYER_OUT_HASH=11707745888376377915`) | **`ELF BUILT` + `EMULATED`** (`11.03×` slower than Spark Grace) |
| **RISC-V RV64GC (`rv64-qemu`)** | `308 B` static ELF (`EM_RISCV=243`), `2.766 ms` med wall | `308 B` static ELF (`EM_RISCV=243`), `3.689 ms` med (`10,000` steps) | **`ELF BUILT` + `EMULATED`** (mutants caught `exit 1`) |
| **Intel Xe2 / Xe3 GPU (`intel-xe2`)** | `1,360 B` (`85` insns, `0` loop loads) | `1,168 B` (`73` insns, `0` loop loads, `XE_MATH`+`XE_MADM`) | **`ISA-VALIDATED`** (`intel_xe_isa check`, mutant `exit 1`) · **GPU Silicon `NOT_RUN`** |
| **Blackwell SM121 (`sm121`)** | `512 B` (`32` insns) + `200 B` `HXP1` | `512 B` (`32` insns) + `200 B` `HXP1` (`FFMA`+`HMMA`+`LOP3`) | **`MONK-VERIFIED`** (`hazards=0`, tamper `exit 12`, shave `exit 17`) · **GPU Silicon `NOT_RUN`** |
| **`ORESSD01` `< 4 KB` Pure Seed** | `2,314 B` (`56.49%` of `4 KB`, `24` chips) | `2,173 B` (`53.05%` of `4 KB`) + extract + Mach-O parity | **`HOST-VERIFIED`** (1-byte tamper `exit 74`) |
| **`OMCAPS01` Universal Capsule** | `118,469 B` (`9` sections) | `167,543 B` (`9` sections) + extract + ARM64/Mac parity | **`HOST-VERIFIED`** (1-byte tamper `exit 75`) |
| **`resir_hud` Native Mac AppKit** | `RESIR_HUD_CHECK PASS` (`window=1`, `text_len=2617`, `chips=24`) | Displays live `ORES02`, `ORESSD01`, `OMCAPS01`, & `gpu_silicon=NOT_RUN` | **`HOST-VERIFIED`** (`@ng a64 macho` ad-hoc signed) |

**11 Fail-Closed Negative Controls:** `exit 71` (swap in `ORES01`/`ORES02` loop), `exit 72` (`REQ_SMEM > 65,536 B`, `REQ_REGS > 15`, and `future-chip-2030` `300,000 B` rejection), `exit 110` (`OM-2` Trap 10 reversible/invariant mutants), `exit 1` (Xe2 zero-SWSB & RV64 mutants), `exit 12`/`exit 17` (SM121 tamper & stall-shave), `exit 74` (`ORESSD01` tamper), and `exit 75` (`OMCAPS01` tamper).

---

## 4. Two Columns You Should Always Read Side-by-Side

| Verify It Yourself Today (MacBook + Spark) | What Is Honest-to-God NOT Run Yet |
|---|---|
| Run `sh verify_mac.sh` on macOS Apple Silicon (~9 s) and/or `sh verify_spark.sh` on DGX Spark (~20 s) to rebuild all pure-`OM-2` tools from source, verify `chips.tsv` parity with `omega-mv`, run 5 trials each of `ORES01` and `ORES02`, check `OMCAPS01`, `< 4 KB` `ORESSD01`, native AppKit `resir_hud` (`RESIR_HUD_CHECK=1 ./bin/resir_hud`), and trigger all 11 fail-closed negative controls. | **Physical GPU card execution (`sm121`, `intel-xe2`, `amd-*`) is `NOT_RUN`.** Today on Spark, PCI `000f:01:00.0` sits `driver=UNBOUND` (`nvidia-smi` fails), so GPU outputs are verified strictly by static `intel_xe_isa` and `monk_check` proof gates — **never** presented as live GPU silicon timings. |
| Verify every receipt hash from repo root: `shasum -a 256 -c receipts/SHA256SUMS.txt`. | **Live side-by-side `nvidia.ko` vs bare-metal `SPARK.EFI` GPU power/fan A/B run is `NOT_RUN`** here (requires physical console boot into bare-metal Aienux). Only Spark Linux `acpitz` zones (`51.6°C -> 53.4°C`) and archived `2026-11-20` baseline notes are cited cleanly. |

---

## 5. Quick Start Commands (Zero Web / Zero External SDK)

```sh
# 1. Run full MacBook pure-OM-2 gate (builds tools, runs ORES01+ORES02, packs seeds/capsules, checks HUD)
sh verify_mac.sh

# 2. Launch the native Mac desktop inspector window interactively (pure Cocoa/AppKit, zero HTTP/HTML)
./bin/resir_hud

# 3. Inspect 24-chip physical contract compatibility or emit direct silicon targets
./bin/resir_cc matrix programs/qwen_layer_resident.ores
./bin/resir_cc emit intel-xe2 programs/qwen_layer_resident.ores build/qwen_xe.bin
./bin/resir_cc emit sm121     programs/qwen_layer_resident.ores build/qwen.sass build/qwen.hxp1

# 4. Pack & verify <4 KB Compile-on-Arrival Seed (ORESSD01) and Universal Capsule (OMCAPS01)
./bin/resir_tool seed-pack   programs/qwen_layer_resident.ores chips.tsv build/qwen.seed
./bin/resir_tool seed-verify build/qwen.seed
./bin/resir_capsule inspect  receipts/qwen_layer_resident.omcaps
```
