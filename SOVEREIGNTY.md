# SOVEREIGNTY.md — Pure Seeded-Omega Doctrine (`omega-resir`)

`omega-resir` exists to prove that one plain-text resident-silicon math recipe (`ORES01` / `ORES02`) can be physically verified and compiled across diverse CPUs and GPUs **without borrowing any external compiler stack, VM runtime, browser stack, or vendor SDK**.

## Hard Prohibitions

The following technologies are **permanently banned** from `omega-resir` source code, build scripts, verification gates, tooling, tests, and native apps:

1. **No Web / Browser Stack:** Zero HTML, CSS, JavaScript, TypeScript, Node.js, `npm`, Electron, Chromium/WebView wrappers, or browser WASM runners.
2. **No HTTP / REST Wrappers:** Zero `localhost` HTTP servers, REST endpoints, JSON-RPC gateways, or `curl`-driven services. Cross-device distribution uses self-verifying binary artifacts:
   - **`ORESSD01`** (`< 4 KB` Compile-on-Arrival Pure Seed verified by SHA-256 self-digest)
   - **`OMCAPS01`** (Self-Unpacking Universal Capsule carrying verified multi-architecture silicon payloads)
   - **`OMTN01`** (Pure-Omega encrypted point-to-point transport)
3. **No Foreign Compilers or Runtimes:** Zero C, C++, GCC, Clang, Rust/Cargo, Python, LLVM, MLIR, CUDA, `ptxas`, or Docker.

## Allowed Stack

- **Compiler Seed:** Pinned pure-Omega `omc` (`68a590c37dfb1ec37a183f0032e02db1570db299266f574f65556edfc70feb9c` on macOS Apple Silicon; `85b84c6de85083e4d9d2368015c1ddcab3d863aada922be0e63d774dddf23134` on DGX Spark AArch64).
- **Pure `.om` Sources:** `resir_cc.om`, `resir_tool.om`, `resir_capsule.om`, `resir_timer.om`, `resir_hud.om` (plus read-only `omega-mv` pure `.om` compositions: `sha256.om`, `target_desc.om`, `bw_enc_sm121.om`, `bw_hazard.om`, `hx_dec_ext.om`, `monk_check.om`, `isa.om`).
- **Read-Only OS Inspection / Execution Oracles:** `sh`, `awk`, `sed`, `cmp`, `file`, `readelf`, `shasum`, `codesign`, `qemu-x86_64`, `qemu-riscv64`.

## Target Silicon Scope (Direct Native + Capsule + Seed)

1. **Apple Silicon Mach-O** (`apple-m`, `a64macos`)
2. **DGX Spark Grace ARM64 ELF** (`grace-x925`, `grace-a725`, `arm-linux-a64`, `qualcomm-oryon`)
3. **Intel / AMD x86-64 Static ELF** (`intel-x64`, `intel-xeon-avx512`, `amd-zen5`, `x64-linux`)
4. **RISC-V RV64GC Static ELF** (`rv64-rvv`, `EM_RISCV=243`)
5. **Intel Xe2 / Xe3 GPU 128-bit EU** (`intel-xe2`, `intel-xe3-ptl`)
6. **NVIDIA Blackwell GB10 SM121 SASS + `HXP1` Monk Cert** (`sm121`, `apu-gb10`, `spark-ring`, `rtx5090`)
7. **24-Chip Physical Contract Matrix** (`chips.tsv` including Hopper, MI300X, Strix Halo, RDNA4, Cortex-M55, Ethos-U55)
8. **`OMCAPS01` Universal Capsule** & **`< 4 KB` `ORESSD01` Compile-on-Arrival Pure Seed**
