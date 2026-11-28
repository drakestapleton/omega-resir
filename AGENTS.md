# AGENTS.md — `omega-resir` Engineering Rules

This repository implements **Omega RESIR (`ORES01` / `ORES02`)**: a pure seeded-Omega (`OM-2`) physics-contracted resident-silicon IR compiler, `< 4 KB` compile-on-arrival seed packer (`ORESSD01`), and self-verifying universal binary capsule (`OMCAPS01`).

## 1. Non-Negotiable Sovereign Purity Rule

Read [SOVEREIGNTY.md](file:///Users/drakestapleton/workspace/omega-resir/SOVEREIGNTY.md) before editing any file.

- **Zero borrowed abstractions / Zero third-party runtimes:**
  - **NO** HTTP servers, REST endpoints, JSON gateways, or web wrappers (`localhost:8080`, `curl` services, SSE servers, etc.). Inter-device transport uses pure-Omega binary capsules (`OMCAPS01` / `ORESSD01` / `OMTN01`).
  - **NO** HTML, CSS, JavaScript, TypeScript, Node.js, npm, browsers, Electron, or WebAssembly/WASM JS runners anywhere in repo tooling, tests, receipts, or UI.
  - **NO** C, C++, GCC, Clang, Python, LLVM, CUDA, `ptxas`, or Docker.
- **Pure Seeded `OM-2` Tooling Only:**
  - Every compiler (`resir_cc.om`), binary mutator & seed tool (`resir_tool.om`), capsule packer/verifier (`resir_capsule.om`), execution timer (`resir_timer.om`), verifier, and native UI window MUST be 100% pure seeded `.om` compiled by pinned `omc`.
  - Standard OS inspection/emulation tools (`sh`, `awk`, `sed`, `cmp`, `file`, `readelf`, `shasum`, `codesign`, `qemu-x86_64`, `qemu-riscv64`, `intel_xe_isa`, `monk_check`) are read-only execution/inspection oracles only — never code generators or scriptable runtime workarounds.

## 2. Boundary With `omega-mv` and Other Repos

- **Never edit `omega-mv`, `omega-mv-macos`, or `nntc` from tasks inside `omega-resir`.**
- Only compose read-only verified `.om` modules from `omega-mv`:
  - `seed/ng/sha256.om`
  - `seed/ng/target/target_desc.om`
  - `om/encoder/bw_enc_sm121.om`
  - `gpu/nvidia/om/codegen/bw_hazard.om`
  - `seed/helix/hx_dec_ext.om`
  - `seed/helix/monk_check.om`
  - `gpu/intel/xe/isa.om`

## 3. Seeded `omc` Language Constraints

Every `.om` file in this repository MUST compile identically with pinned `omc` (`target a64macos` on Apple Silicon, default AArch64 ELF on DGX Spark Linux, and `target x86linux` for x86-64):
- Maximum **6 parameter slots** per function (`view T *` / `edit T *` consumes 2 slots) — `error 9` otherwise.
- Strictly **< 12 live locals** per function — `error 12` otherwise. Split helpers aggressively.
- Reserved words never usable as names in `om2`: `ops`, `out`, `fresh`, `seal`, `open`, `sub`, `le`, `part`, `len`, `view`, `edit`, `new`, `free`, `text`, `global`, `const`, `note`, `exit`, `trap`, `bound`, etc. — `error 16` otherwise.
- Never place `ret` after `exit` or `trap` in the same block — `error 17` otherwise.
- Explicit type conversions everywhere (`ulong argcnt`, `int fopen ...`) — `error 7` otherwise.
- On `target a64macos`, keep portable tools (`resir_cc.om`, `resir_tool.om`, `resir_capsule.om`) strictly within the Darwin-translated host words (`read`, `write`, `fopen`, `fclose`, `fsync`, `fseek`, `pread`, `pwrite`, `monons`, `argcnt`, `argread`, `envcnt`, `envread`, `renames`). Linux-only process words (`fork`, `execprog`, `waitpid`) live strictly in Linux-only `resir_timer.om`.

## 4. Verification Gates

- MacBook gate: `sh verify_mac.sh` -> MUST print `MAC_RESIR_GATE PASS`.
- DGX Spark gate: `sh verify_spark.sh` -> MUST print `SPARK_RESIR_GATE PASS`.
- Never claim hardware silicon GPU execution unless an immutable hardware receipt exists; static/ISA/Monk verification on GPU binaries must always state `gpu_silicon=NOT_RUN` when unexecuted on physical GPU cards.
- Live GB10 SM121 gate (Spark): `sh verify_live_gb10_lane1.sh` -> MUST pass inside serialized `spark-window` with `XID_DELTA=0`, `PEAK_W < 80.0`, `iadd3_imad_swap_bugs=0`, bit-exact 3-way `ORES02`/`ORES03` parity, and print `SPARK_LANE1_VERIFICATION PASS`.
- Live 3-host mesh gate (MacBook <-> Spark <-> Pi 5 `hub`): `sh verify_live_multimesh_lane2.sh` -> MUST print `LANE2_LIVE_MULTIMESH PASS` (`OMTN01` TCP on allowed Spark Tailscale ports `14318–14323`).
- **`resir_cc` compose order:** Always compose `resir_cc.om` **before** `resir_ores3.om resir_rv64.om resir_xe.om resir_sm121.om` (after `sha256.om`, `target_desc.om`, `bw_enc_sm121.om`), and do **not** link `gpu/intel/xe/isa.om` into `resir_cc`.
- **Prior receipt immutability:** When adding new milestone verification runs, store new receipts under a dated `receipts/<MILESTONE>/` subdirectory with its own `SHA256SUMS.txt` and verify existing `receipts/SHA256SUMS.txt` prior entries remain `OK` (do not overwrite prior `receipts/*.txt` unless regenerating a full baseline release).
