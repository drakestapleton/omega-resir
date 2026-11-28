# SOVEREIGNTY.md — Pure Seeded-Omega Doctrine (`omega-resir`)

`omega-resir` exists to prove that one plain-text resident-silicon math recipe (`ORES01` / `ORES02` / `ORES03`) can be physically verified, specialized, memoized, time-traveled, and compiled across diverse CPUs and GPUs **without borrowing any external compiler stack, VM runtime, browser stack, or vendor SDK**.

## Hard Prohibitions

The following technologies are **permanently banned** from `omega-resir` source code, build scripts, verification gates, tooling, tests, and native apps:

1. **No Web / Browser Stack:** Zero HTML, CSS, JavaScript, TypeScript, Node.js, `npm`, Electron, Chromium/WebView wrappers, or browser WASM runners.
2. **No HTTP / REST Wrappers:** Zero `localhost` HTTP servers, REST endpoints, JSON-RPC gateways, or `curl`-driven services. Cross-device distribution and verification use pure-Omega self-verifying binary artifacts:
   - **`ORESSD01`** (`< 4 KB` Compile-on-Arrival Pure Seed verified by FIPS 180-4 SHA-256 self-digest, with optional `OMWT` binding)
   - **`OMCAPS01`** (Self-Unpacking Universal Capsule v2, 88-byte header with full 256-bit `hdr_toc_sha256` + per-section SHA-256, v1 read-compat)
   - **`OMTN01`** (Pure-Omega `SHA-256-CTR` + `HMAC-SHA256` encrypted point-to-point transport + Zero-Trust Silicon Mesh `OMJB01`/`OMRC01`)
   - **`OMWT01`** (Self-verifying quantized weight container for `W4`, `NVFP4`, `TERNARY`/OMX 5-trits/byte, `BIT1`, `FP8`, `BF16`)
   - **`OMEM01`** (Self-verifying pure content-addressed memoization store)
   - **`OMSP01`** (Signed specialization equivalence proof with `SLAB_MUTABLE_ALARMED` rollback guard)
   - **`OMEF01`** (SHA-256 hash-chained reversible effect stream for backwards causal time-travel & counterfactual universe forking)
3. **No Foreign Compilers or Runtimes:** Zero C, C++, GCC, Clang, Rust/Cargo, Python, LLVM, MLIR, CUDA, `ptxas`, SQLite, Redis, or Docker.

## Allowed Stack

- **Compiler Seed:** Pinned pure-Omega `omc` (`68a590c37dfb1ec37a183f0032e02db1570db299266f574f65556edfc70feb9c` on macOS Apple Silicon; `85b84c6de85083e4d9d2368015c1ddcab3d863aada922be0e63d774dddf23134` on DGX Spark AArch64).
- **Pure `.om` Sources (21 modules):** `resir_cc.om`, `resir_ores3.om`, `resir_rv64.om`, `resir_xe.om`, `resir_sm121.om`, `resir_tool.om`, `resir_capsule.om`, `resir_omtn.om`, `resir_run_linux.om`, `resir_memo.om`, `resir_live.om`, `resir_timetravel.om`, `resir_timer.om`, `resir_hud.om`, `resir_baremetal.om`, `resir_capgraph.om`, `resir_efi_payload.om`, `resir_evolve.om`, `resir_r3_proof.om`, `resir_bot.om`, `resir_bot_linux.om` (plus 20 `baremetal_spark/*.om` modules and read-only `omega-mv` pure `.om` compositions: `sha256.om`, `target_desc.om`, `bw_enc_sm121.om`, `bw_hazard.om`, `hx_dec_ext.om`, `monk_check.om`, `isa.om`).
- **Read-Only OS Inspection / Execution Oracles:** `sh`, `awk`, `sed`, `cmp`, `file`, `readelf`, `shasum`/`sha256sum`, `codesign`, `qemu-x86_64`, `qemu-riscv64`.

## Target Silicon Scope (Direct Native + Capsule + Seed)

1. **Apple Silicon Mach-O** (`apple-m`, `a64macos`)
2. **DGX Spark Grace ARM64 ELF** (`grace-x925`, `grace-a725`, `arm-linux-a64`, `qualcomm-oryon`)
3. **Intel / AMD x86-64 Static ELF** (`intel-x64`, `intel-xeon-avx512`, `amd-zen5`, `x64-linux`)
4. **RISC-V RV64GC Static ELF** (`rv64-rvv`, `EM_RISCV=243`)
5. **Intel Xe2 / Xe3 GPU 128-bit EU** (`intel-xe2`, `intel-xe3-ptl`)
6. **NVIDIA Blackwell GB10 SM121 SASS + `HXP1` Monk Cert** (`sm121`, `apu-gb10`, `spark-ring`, `rtx5090`)
7. **24-Chip Physical Contract Matrix** (`chips.tsv` including Hopper, MI300X, Strix Halo, RDNA4, Cortex-M55, Ethos-U55)
8. **`OMCAPS01` Universal Capsule** & **`< 4 KB` `ORESSD01` Compile-on-Arrival Pure Seed**
