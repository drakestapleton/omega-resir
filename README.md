# Omega Resir: Offline Disaster-Zone, War-Zone & Field Clinical/Hazard Triage QR + Direct-Silicon Compute (`ORES01`..`ORES04`)

![Omega Resir Architecture Overview](assets/omega-resir-hero-twitter.jpg)

**Using an Android phone?** [Build Omega Pocket for ARM64](mobile/android/README.md)
to try offline battery, supply and walking-time calculations. The optional
Principia Gen4 model completes Omega code. [See the Android emulator results
and model limitations](receipts/PIXEL-FIELD-20261211/README.md). The app
has no camera or QR reader and cannot provide clinical or emergency advice.
The [earlier command-line guide](mobile/README.md) covers the first prototype.

**What this unlocks in the field:** When the power grid, cellular network, or fiber uplink goes down in a disaster zone, war-zone medical tent, blacked-out clinic, or air-gapped facility, teams cannot download 20-gigabyte software installers or trust mismatched computers that give different numbers for the same patient or wildfire grid. `omega-resir` puts deterministic clinical biosignal monitoring and hazard plume forecasting onto a **184-byte plain recipe** (a printable **Version 8 QR code** or a **`< 4 KB` signed `ORESSD01` seed**), checks every surviving computer's memory limits before running, and produces **bit-for-bit identical 64-bit results** across Apple Silicon, ARM64, x86-64, RISC-V, and offline WebAssembly browsers.

**Three concrete walls solved:**
1. **The 20 GB Air-Gap & Satellite Wall:** Ship a complete triage compute recipe over a printed paper QR code (`resir_qr.om`, `184 B` / `186 B`) or a single `< 4 KB` `ORESSD01` packet with zero cloud dependency.
2. **The Cross-Chip Drift Wall:** Prove exact 5-way bit-exact parity (`apple-m == grace-x925 == x64-linux == rv64-elf == wasm-universal`) and 4-way live sensor-buffer parity (`resir_run_mem`) so moving from a nurse's laptop to an old desk PC never changes the reading.
3. **The Mid-Emergency Crash/Swap Wall:** Refuse memory-spilling loops (`exit 71`) and hardware-exceeding kernels (`exit 72`) *before* execution starts using an editable 24-chip dictionary ([chips.tsv](chips.tsv)).

> **Open-Core & Honest Scope Notice:** Apache-2.0 with LLVM-exception, free forever for humanitarian, disaster-relief, rural clinic, and open-source use (zero login, zero waitlist, zero trackers, zero C/LLVM/CUDA dependency; all 22 `.om` modules are 100% pure seeded Omega `OM-2`). Commercial fleet integration and custom-chip bring-up are supported directly via `drake@aienos.com`. Reference triage recipes in [programs/triage/](programs/triage/) are open-source compute demonstrations, not FDA-cleared medical devices and not announced partnerships with any agency or satellite carrier. See [receipts/triage-qr-20261211/README.md](receipts/triage-qr-20261211/README.md), [AGENTS.md](AGENTS.md), and [SOVEREIGNTY.md](SOVEREIGNTY.md).

### Offline QR Field Triage Quick Start (30 Seconds)

```sh
# 1. Plan & emit all 9 targets + WebAssembly live-I/O binary + <4 KB seed + scannable QR SVG
./bin/resir_cc plan programs/triage/ecg_anomaly_ssm.ores
./bin/resir_cc emit wasm-universal programs/triage/ecg_anomaly_ssm.ores build/ecg.wasm
./bin/resir_cc audit-wasm build/ecg.wasm
./bin/resir_qr encode programs/triage/ecg_anomaly_ssm.ores build/ecg-qr.svg
./bin/resir_qr encode programs/triage/hazard_plume_pde.ores build/plume-qr.svg
./bin/resir_qr verify build/ecg-qr.svg
./bin/resir_qr verify build/plume-qr.svg

# 2. Verify all sealed triage receipts & negative controls offline
(cd receipts/triage-qr-20261211 && shasum -a 256 -c SHA256SUMS.txt)
./bin/resir_cc check-contract programs/triage/bad_triage_dram_spill.ores apple-m   # exits 71 (fail-closed)
```

**Technical Architecture Summary:**  
Normally, running the same math across laptops, servers, RISC-V chips, and GPUs means juggling C++/LLVM toolchains, Python wrappers, browser shims, and vendor GPU SDKs, and hoping a hot loop does not silently spill into slow system memory at runtime.

**How `omega-resir` works (in plain English):**  
Write a short math recipe once ([programs/sovereign_brain.ores](programs/sovereign_brain.ores) for `ORES01` reversible holographic waves, [programs/qwen_layer_resident.ores](programs/qwen_layer_resident.ores) for `ORES02` W4 quantized transformer layers, or [programs/omega_ores3_ternary.ores](programs/omega_ores3_ternary.ores) / [programs/ores3_pareto_edge.ores](programs/ores3_pareto_edge.ores) for `ORES03` autoregressive quantized inference with SI2 physics budgets and OM-3 Aegis static proofs), keep one plain-text 24-chip spreadsheet ([chips.tsv](chips.tsv)), and run our pure seeded-`OM-2` compiler (`resir_cc.om` + modular backends) to derive/check physical memory, latency, power, and accuracy laws before emitting:
1. **Native direct-silicon machine code** (Apple Silicon Mach-O, DGX Spark Grace ARM64 ELF, x86-64 static ELF, full algorithmic RISC-V RV64GC static ELF with 3-way bit-exact `LAYER_OUT_HASH=11707745888376377915`, Intel Xe2/Xe3 128-bit EU GPU binary, and NVIDIA Blackwell SM121 SASS + `HXP1` Monk proof cert),
2. **`ORESSD01` (`< 4 KB` Compile-on-Arrival Pure Seeds):** carrying the recipe, all 24 chip limits, optional `OMWT01` weight digest binding, and FIPS 180-4 SHA-256 self-checks so any machine with `omc` compiles directly on arrival,
3. **`OMCAPS01` v2 Self-Unpacking Universal Capsules & `OMTN01` Zero-Trust Silicon Mesh:** single-file universal bundles checked by full 256-bit `hdr_toc_sha256` + per-section SHA-256 (`resir_capsule.om`, self-executing `resir_run_linux.om` with prebuilt & compile-on-arrival paths), encrypted over `OMTN01` (`SHA-256-CTR` + `HMAC-SHA256`, `resir_omtn.om`),
4. **Five Sovereign Pure-OM-2 Capabilities:** `OMEM01` content-addressed pure memoization (`resir_memo.om`), `OMSP01` proof-carrying self-specialization with `SLAB_MUTABLE_ALARMED` rollback guard (`resir_live.om`), SI2 Pareto physics realization solver (`DEADLINE_US` / `POWER_MW` / `MAX_ERR_Q16` in `resir_ores3.om`), `OMEF01` reversible backwards-causal time-travel & counterfactual universe forking (`resir_timetravel.om`), and Zero-Trust Personal Silicon Mesh (`resir_omtn.om` + `resir_run_linux.om`), and
5. **`resir_hud.om` Native macOS AppKit Inspector:** a pure `.om` desktop window (cross-compiled via `@ng a64 macho`) with full in-HUD FIPS 180-4 SHA-256 verification of `ORESSD01`/`OMCAPS01` and dynamic `chips.tsv` parsing (zero HTTP/HTML/JS).

---

## 1. Plain-English Workflow (Anyone Can Run It)

1. **Pick or write one `.ores` recipe:**
   - **`ORES01`** ([programs/sovereign_brain.ores](programs/sovereign_brain.ores)): 1,024-bit holographic associative memory (`8/8` `FACT` circuits, `10,000` forward/reverse Feistel steps with `err_bits=0`, equilibrium noise sweep).
   - **`ORES02`** ([programs/qwen_layer_resident.ores](programs/qwen_layer_resident.ores)): W4 quantized resident transformer stack (`LAYERS 4`, `HIDDEN 64`, `HEADS 4`, `QUANT W4`, `SEED 1337`, executing `RMSNORM` -> `ROPE` -> `GEMM_W4` -> `ATTENTION_GQA` -> `SWIGLU` -> `RESIDUAL_ADD`) using bit-exact 64-bit `Q16.16` integer arithmetic (`LAYER_OUT_HASH=11707745888376377915` across Apple Silicon, Grace ARM64, x86-64, and full algorithmic RV64GC).
   - **`ORES03`** ([programs/omega_ores3_ternary.ores](programs/omega_ores3_ternary.ores), [programs/ores3_pareto_edge.ores](programs/ores3_pareto_edge.ores)): Autoregressive quantized inference (`W4`, `NVFP4`, OMX dense 5-trits/byte `TERNARY`, `BIT1`, `FP8`, `BF16`) backed by SHA-256-sealed `OMWT01` weights, pure-`OM-2` tokenizer + causal KV-cache + `LM_HEAD_ARGMAX`, OM-3 Strand 5 Aegis erased static proofs (`REGION`/`ACCESS`/`RAW_PTR`), and SI2 Pareto physics realization selection (`DEADLINE_US`, `POWER_MW`, `MAX_ERR_Q16`).
   - **`ORES04` Universal Compute** ([programs/universal/](programs/universal/)): General-purpose compute IR spanning **all model architectures** (`AI_LLM`, `AI_MOE`, `AI_SSM`/GDN, `AI_VISION`) and **all scientific/systems compute** (`LINALG`, `PHYSICS_PDE`, `SIGNAL_FFT`, `CRYPTO`, `GRAPH`, `CUSTOM`) across 10 dtypes (`FP32`, `BF16`, `FP16`, `FP8`, `W4`, `NVFP4`, `TERNARY`, `BIT1`, `INT32`, `INT64`). One command (`resir_cc plan` / `resir_cc emit-all`) targets **all 9 silicon backends** simultaneously: Apple Silicon Mach-O, Linux ARM64, Linux x86-64, direct RV64GC ELF64, **real binary WebAssembly 1.0 (`.wasm`)**, **real binary Vulkan 1.3 SPIR-V (`.spv`)**, Intel Xe2/Xe3 EU, NVIDIA Blackwell SM121 SASS + `HXP1`, and **native AMD CDNA3 (`gfx942`, `isa=19`) HSA v5 HSACO** (5 compute kernel families verified bit-exact on live MI300X silicon; see [receipts/ores04-universal-20261211/README.md](receipts/ores04-universal-20261211/README.md)).
2. **Physical bouncer checks before emitting machine code (`chips.tsv`):**
   - **Zero-Swap Rule (`exit 71`):** Any `DRAM_LOAD` or `DRAM_STORE` inside `BEGIN_RESIDENT_LOOP .. END_RESIDENT_LOOP` fails at compile time.
   - **Auto-Derived Chip Geometry & SI2 Pareto Physics Fit (`exit 72`):** Derives scratchpad (`act + kv + wt`) and register pressure from IR geometry, auto-tiles against [chips.tsv](chips.tsv), refuses lying/under-reported `REQ_SMEM` (`bad_underreported_smem.ores`), and refuses impossible physics budgets (`bad_impossible_physics.ores`).
   - **OM-3 Strand 5 Aegis Static Memory Laws (`exit 77`):** Erased zero-runtime-overhead compile-time checks rejecting overlapping domains (`bad_aegis_overlap.ores`), out-of-bounds static accesses (`bad_aegis_bounds.ores`), and raw pointer escapes (`bad_aegis_raw_ptr.ores`).

---

## 2. Pure Seeded `OM-2` Files in This Repo (22 Modules)

| File | Role | Target / Host |
|---|---|---|
| [resir_cc.om](resir_cc.om) | `ORES01` + `ORES02` + `ORES03` physics-contracted compiler core & auto-tiling (`24` chips) | `omc` (`a64macos` & Linux `aarch64`) |
| [resir_ores3.om](resir_ores3.om) | `ORES03` dialect, `OMWT01` quantized weights (W4/NVFP4/OMX Ternary/BIT1/FP8/BF16), autoregressive KV-cache loop, SI2 Pareto solver, OM-3 Aegis | Composed with `resir_cc.om` |
| [resir_ores4.om](resir_ores4.om) | `ORES04` universal compute IR (`AI_LLM`/`AI_MOE`/`AI_SSM`/`AI_VISION`/`LINALG`/`PHYSICS_PDE`/`SIGNAL_FFT`/`CRYPTO`/`GRAPH`), roofline fleet planner (`plan`), 5-way bit-exact CPU emitter | Composed with `resir_cc.om` |
| [resir_portable.om](resir_portable.om) | Real binary WebAssembly 1.0 (`.wasm`, `wasm-validate` + `wasmtime` exact parity) & Vulkan 1.3 SPIR-V (`.spv`, `spirv-val` clean) emitters + `audit-wasm`/`audit-spirv` | Composed with `resir_cc.om` |
| [resir_gfx942.om](resir_gfx942.om) | Native AMD CDNA3 (`gfx942`, `isa=19`) HSA v5 HSACO emitter (5 live-MI300X-verified compute kernels: `mfma`, `splitk`, `reduce`, `stencil`, `elem`) + `audit-gfx942` hazard verifier | Composed with `resir_cc.om` |
| [resir_rv64.om](resir_rv64.om) | Direct-to-bytes static RV64GC ELF64 backend (full algorithmic `ORES02` Q16.16 transformer + `ORES01`) | Composed with `resir_cc.om` |
| [resir_xe.om](resir_xe.om) | Lowered Intel Xe2/Xe3 128-bit EU resident-loop GPU backend (`loop_lsc_loads=0`, `gpu_silicon=NOT_RUN`) | Composed with `resir_cc.om` |
| [resir_sm121.om](resir_sm121.om) | Lowered Blackwell SM121 SASS + `HXP1` Monk proof backend (`hazards=0`, `gpu_silicon=NOT_RUN`) | Composed with `resir_cc.om` |
| [resir_tool.om](resir_tool.om) | Pure-`OM-2` binary mutators & `< 4 KB` `ORESSD01` seed packer/verifier/extractor (with optional `OMWT` binding, tamper `exit 74`) | `omc` (`a64macos`, Linux `aarch64`, `x86linux`) |
| [resir_qr.om](resir_qr.om) | Pure-`OM-2` ISO/IEC 18004 QR Code SVG generator & verifier (Versions 1..40, ECC-L, GF(256) RS, single-path zero-script SVG, `zbarimg` verified, tamper `exit 74`) | `omc` (`a64macos`, Linux `aarch64`, `x86linux`) |
| [resir_capsule.om](resir_capsule.om) | Pure-`OM-2` `OMCAPS01` v2 universal capsule (88B header, full 256-bit `hdr_toc_sha256`, v1 read-compat, `OMWT`/`META` tags, tamper `exit 75`) | `omc` (`a64macos`, Linux `aarch64`, `x86linux`) |
| [resir_omtn.om](resir_omtn.om) | Pure-`OM-2` `OMTN01` encrypted transport (`SHA-256-CTR` + `HMAC-SHA256`, anti-replay, `OMJB01`/`OMRC01` mesh frames, tamper/replay `exit 77`) | `omc` (`a64macos`, Linux `aarch64`, `x86linux`) |
| [resir_run_linux.om](resir_run_linux.om) | Linux-only self-executing capsule runner (prebuilt + compile-on-arrival), raw `tcp-loopback`, and two-process Zero-Trust Silicon Mesh `mesh-loopback` | `omc` (Linux `aarch64` & `x86linux`) |
| [resir_memo.om](resir_memo.om) | Pillar 1: `OMEM01` self-verifying content-addressed pure memoization store (tamper/equivocation `exit 77`) | `omc` (`a64macos` & Linux `aarch64`) |
| [resir_live.om](resir_live.om) | Pillar 2: `OMSP01` proof-carrying self-specialization engine with formal dual-checker & `SLAB_MUTABLE_ALARMED` rollback guard (tamper/unproved `exit 78`) | `omc` (`a64macos` & Linux `aarch64`) |
| [resir_timetravel.om](resir_timetravel.om) | Pillar 4: `OMEF01` hash-chained reversible execution, backwards causal bisection, and counterfactual universe forking (tamper `exit 79`) | `omc` (`a64macos`, Linux `aarch64`, `x86linux`) |
| [resir_timer.om](resir_timer.om) | Pure-`OM-2` nanosecond process execution timer (`monons` + `fork` + `execprog` + `waitpid`) for Linux QEMU trials | `omc` (Linux `aarch64` & `x86linux`) |
| [resir_hud.om](resir_hud.om) | Pure-`OM-2` native macOS AppKit inspector with built-in FIPS 180-4 SHA-256 verification (`ORESSD01`/`OMCAPS01` v1&v2) & dynamic `chips.tsv` parsing | `@ng a64 macho` (`target macos`) |
| [resir_baremetal.om](resir_baremetal.om) | Pure-`OM-2` bare-metal DGX Spark EFI image & UEFI boot/disk payload orchestrator (`SPARK_OM.EFI` staging) | `omc` (`a64macos` & Linux `aarch64`) |
| [resir_capgraph.om](resir_capgraph.om) | Pure-`OM-2` capability graph gate verifier (`OMCG01` compile-time privilege & effect algebra) | `omc` (`a64macos` & Linux `aarch64`) |
| [resir_efi_payload.om](resir_efi_payload.om) | Standalone pure-`OM-2` AArch64 PE/COFF UEFI kernel & GOP framebuffer payload | `omc` (`a64macos` & Linux `aarch64`) |
| [resir_evolve.om](resir_evolve.om) | Five-pillar self-evolution verifier uniting `OMEM01`, `OMSP01`, `OMEF01`, `OMCG01`, and `ORESSD01` | `omc` (`a64macos` & Linux `aarch64`) |
| [resir_r3_proof.om](resir_r3_proof.om) | Warm-basin recovery & brownout fault-tolerance proof gate (`r3` invariance & determinism receipts) | `omc` (`a64macos` & Linux `aarch64`) |
| [resir_bot.om](resir_bot.om) | Portable pure-`OM-2` autonomous droid brain, `OMBTJ01` reversible self-healer, honesty & purity auditor (`gpu_silicon=NOT_RUN` guard, `OMCG01` refusal) | `omc` (`a64macos`, Linux `aarch64`, `x86linux`) |
| [resir_bot_linux.om](resir_bot_linux.om) | Linux-only pure-`OM-2` autonomous droid runner (`getdnts` repo walker, `execpure` Landlock+seccomp+prlimit64 probes, `fork`/`execprog`, TCP `:18090`/`:18097`/`:18092` probe) | `omc` (Linux `aarch64` & `x86linux`) |
| [chips.tsv](chips.tsv) | Editable 15-column, 24-chip physical hardware dictionary (byte-identical to `omega-mv/seed/ng/target/chips.tsv`) | Loaded live at runtime |

Read-only `.om` modules composed directly from `omega-mv` (never modified here): `seed/ng/sha256.om`, `seed/ng/target/target_desc.om`, `om/encoder/bw_enc_sm121.om`, `gpu/nvidia/om/codegen/bw_hazard.om`, `seed/helix/hx_dec_ext.om`, `seed/helix/monk_check.om`, `gpu/intel/xe/isa.om`.

---

## 3. Verified Results Across Both Hosts (MacBook + DGX Spark)

Full baseline receipt tables and Wolfram calculations live in [docs/evidence/BENCHMARK-REPORT.md](docs/evidence/BENCHMARK-REPORT.md) and [receipts/wolfram_math_check.txt](receipts/wolfram_math_check.txt).

| Target / Subsystem | Measured / Verified Output | Verification Status |
|---|---|---|
| **DGX Spark Grace (`grace-x925`)** | `ORES01` `8/8` (`err_bits=0`); `ORES02` `LAYER_OUT_HASH=11707745888376377915`; `ORES03` `W4`/`TERNARY`/`NVFP4`/`BIT1` + Pareto `BF16` | **`SPARK HOST-VERIFIED`** (`SPARK_RESIR_GATE PASS`) |
| **Apple Silicon (`apple-m`)** | `ORES01` `8/8` + `ORES02` `LAYER_OUT_HASH=11707745888376377915` (prior Mac run); all portable new tools cross-compiled to `Mach-O 64-bit arm64` on Spark | **`MAC BASELINE VERIFIED`** · New Pillars Mac runtime `NOT_RUN` until `sh verify_mac.sh` is run on MacBook |
| **x86-64 ELF (`x64-qemu` on Spark)** | Bit-exact `ORES01` `8/8`, `ORES02` `11707745888376377915`, all 4 `ORES03` quant modes, & `OMEF01` stream parity | **`ELF BUILT` + `EMULATED`** (`SPARK_RESIR_GATE PASS`) |
| **RISC-V RV64GC (`rv64-qemu`)** | Full algorithmic `4,732 B` static ELF64 (`EM_RISCV=243`, zero dyn deps) -> **`LAYER_OUT_HASH=11707745888376377915`** (`RESIR_TRANSFORMER_GATE PASS`, mutant `exit 110`); `ORES01` `308 B` (`exit 1` mutant) | **`ELF BUILT` + `EMULATED`** (3-way bit-exact parity!) |
| **Intel Xe2 / Xe3 GPU (`intel-xe2`, `intel-xe3-ptl`)** | Lowered resident EU loops (`217` insns `ORES01`, `203` insns `ORES02`, `loop_lsc_loads=0`) passing `intel_xe_isa check` (mutant `exit 1`) | **`ISA-VALIDATED`** · **GPU Silicon `NOT_RUN`** |
| **Blackwell SM121 (`sm121`, `apu-gb10`, `spark-ring`, `rtx5090`)** | Lowered resident SASS (`56` insns `ORES01`, `128` insns `ORES02`, `loop_ldg=0`) + `HXP1` passing `monk_check` (`hazards=0`, tamper `exit 12`, shave `exit 17`) | **`MONK-VERIFIED`** · **GPU Silicon `NOT_RUN`** |
| **`ORESSD01` + `OMCAPS01` v2 + `OMTN01` Mesh** | `< 4 KB` seeds (+ `OMWT` binding, tamper `exit 74`), `OMCAPS01` v2 88B full 256-bit `hdr_toc_sha256` (tamper `exit 75`), `resir_run_linux` prebuilt & COA, `OMTN01` `selftest` + `tcp-loopback` + two-process `mesh-loopback` (`tamper_rcpt_exit=77`) | **`SPARK HOST-VERIFIED`** |
| **OMEGA-LIVE (`OMEM01` + `OMSP01`)** | `resir_memo bench` `53.5x` verified cache hit (`bit_exact=1 err_bits=0`, tamper/equiv `exit 77`); `resir_live` `14.9x` dual-checked hot-swap + 2 `SLAB_MUTABLE_ALARMED` rollbacks (`err_bits=0`, tamper/unproved `exit 78`) | **`SPARK HOST-VERIFIED`** (`a64macos` Mach-O built) |
| **Time-Travel (`OMEF01`)** | `2,112 B` stream `REPLAY_PARITY=EXACT`, backwards `CAUSAL_ROOT_STEP=23` (`COUNTERFACTUAL_HEALED=YES`), `36` counterfactual universes (`SUGGESTED_GUARD_POWER_MW=20000 THERMAL_C=81`), 3-region tamper `exit 79`, Grace/x64 byte-exact | **`SPARK HOST-VERIFIED`** (`a64macos` Mach-O built) |
| **`resir_hud` Native Mac AppKit** | Cross-compiled via `@ng a64 macho` (`65,576 B` `Mach-O 64-bit arm64 executable`); in-HUD FIPS 180-4 SHA-256 (`ORESSD01` + `OMCAPS01` v1/v2) & dynamic `chips.tsv` verified (`text_len=8760`, tamper `exit 76`) | **`MACHO BUILT` + `LOGIC VERIFIED`** (macOS Window runtime requires MacBook) |

**Fail-Closed Negative Controls:** `exit 71` (swap in loop / COA), `exit 72` (over-SMEM, over-regs, under-reported SMEM, auto-tile refuse, impossible SI2 physics, `future-chip-2030`), `exit 74` (`ORESSD01` tamper / `OMWT` mismatch), `exit 75` (`OMCAPS01` v1/v2 header/TOC/payload tamper), `exit 76` (`OMWT01` offline/runtime tamper & HUD SHA-256 fail), `exit 77` (OM-3 Aegis `REGION`/`ACCESS`/`RAW_PTR`, `OMTN01` tamper/replay/mesh receipt, `OMEM01` tamper/equivocation), `exit 78` (`OMSP01` unproved/tampered specialization), `exit 79` (`OMEF01` header/event/checkpoint tamper), `exit 110` (`OM-2` Trap 10 `ORES01`/`ORES02`/`ORES03`/`RV64` mutants), `exit 1` (`Xe2` zero-SWSB & `ORES01` RV64 mutants), and `exit 12`/`17` (`SM121` tamper & stall-shave).

---

## 4. Two Columns You Should Always Read Side-by-Side

| Verify It Yourself Today (DGX Spark + MacBook) | What Is Honest-to-God NOT Run Yet |
|---|---|
| Run `sh verify_spark.sh` from any directory on DGX Spark (repo-root portable; honors optional `OMEGA_MV` / `OMC` overrides) to rebuild all 21 pure-`OM-2` modules, cross-compile `target a64macos` + `@ng a64 macho` `resir_hud.om`, run `ORES01`/`ORES02`/`ORES03`, 3-way Grace/x86-64/RV64 parity, SI2 Pareto physics, OM-3 Aegis, `ORESSD01`/`OMCAPS01` v2/`OMTN01` Zero-Trust Mesh, `OMEM01`, `OMSP01`, `OMEF01`, `resir_bot`/`resir_bot_linux` droid gates, and all negative controls. | **Physical GPU card execution (`sm121`, `intel-xe2`, `intel-xe3-ptl`, `amd-*`) of `omega-resir`'s generated GPU outputs is `NOT_RUN`.** In `omega-resir`, GPU outputs are verified strictly by static `intel_xe_isa` and `monk_check` proof gates, **never** presented as live GPU silicon timings. |
| Verify every receipt & source hash from repo root: `sha256sum -c receipts/SHA256SUMS.txt` (or `shasum -a 256 -c receipts/SHA256SUMS.txt` on macOS). | **Native macOS runtime execution of the newly added Pillars 1..5 tools and upgraded `resir_hud` AppKit window is `NOT_RUN` on Spark** (verified via `target a64macos` / `@ng a64 macho` cross-compile + Linux logic harness on Spark; run `sh verify_mac.sh` on Apple Silicon to execute natively). |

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
