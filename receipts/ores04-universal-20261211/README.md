# `ORES04` Universal Compute IR & 9-Backend Fleet Receipt (`2026-12-11`)

## Summary

`omega-resir` (`resir_cc`) now supports **`ORES04`**, a general-purpose, physics-contracted compute IR spanning **all model architectures** (`AI_LLM`, `AI_MOE`, `AI_SSM`/GDN, `AI_VISION`) and **all scientific/systems compute** (`LINALG`, `PHYSICS_PDE`, `SIGNAL_FFT`, `CRYPTO`, `GRAPH`, `CUSTOM`) across 10 dtypes (`FP32`, `BF16`, `FP16`, `FP8`, `W4`, `NVFP4`, `TERNARY`, `BIT1`, `INT32`, `INT64`).

One plain `.ores` recipe compiles via `resir_cc plan` and `resir_cc emit-all` across **all 9 silicon backends** simultaneously with zero C, C++, GCC, Python, LLVM, Node, or vendor GPU SDKs in the compiler:
1. Apple Silicon Mach-O (`apple-m`)
2. Linux AArch64 (`arm64-linux`: NVIDIA Grace X925/A725, ARM Graviton/Pi 5, Qualcomm Oryon)
3. Linux x86-64 (`x64-linux`: Intel Core/Xeon AVX2/AVX-512/AMX, AMD Zen 5)
4. Direct-to-bytes RISC-V RV64GC static ELF64 (`rv64-elf`)
5. **Real binary WebAssembly 1.0 (`.wasm`)** (`wasm-universal`) — validated by WABT `wasm-validate` + live `wasmtime`
6. **Real binary Vulkan 1.3 SPIR-V (`.spv`)** (`spirv-vulkan`, `h100-sxm`, `amd-strix-halo`, `amd-rdna4`, Apple MoltenVK, Android/Adreno/Mali) — validated by official Khronos `spirv-val --target-env vulkan1.3`
7. Intel Xe2 / Xe3 128-bit EU binary (`intel-xe`) — validated by `intel_xe_isa check`
8. NVIDIA Blackwell SM121 128-bit SASS + `HXP1` Monk proof (`sm121`, `apu-gb10`, `spark-ring`, `rtx5090`) — validated by `monk_check` (`hazards=0`)
9. **Native AMD CDNA3 (`gfx942`, `isa=19`) HSA v5 `AMDGPU_HSACO` ELF64** (`amd-mi300x`) — 5 distinct compute kernel families (`mfma`, `splitk`, `reduce`, `stencil`, `elem`), all 5 verified by `audit-gfx942`, `omega-mv/gpu/targets.om`, `llvm-objdump --mcpu=gfx942`, and **live AMD Instinct MI300X silicon**.

## Scope & Evidence Labels

- **5-Way Bit-Exact Execution Parity (CPU + RISC-V + WebAssembly):** `HOST_VERIFIED` + `EMULATED` — Apple Silicon native (`a64macos`) == DGX Spark Grace ARM64 native (`aarch64`) == x86-64 static ELF (`qemu-x86_64`) == direct-to-bytes RV64GC static ELF64 (`qemu-riscv64`) == direct-to-bytes WebAssembly 1.0 (`wasmtime --invoke resir_run`) across all 6 `ORES04` domains.
- **AMD Instinct MI300X (`gfx942`) GPU Silicon:** `MICROKERNEL_SASS_PASS` across all 5 native compute kernel families (`mfma`, `splitk`, `reduce`, `stencil`, `elem`), `max_abs_err=0.000000` (`EXACT`), `XID_DELTA=0` (`before=0`, `after=0`) on **AMD Instinct MI300X VF** (`Card Model: 0x74b5`, `Card Vendor: 0x1002`).
- **Vulkan 1.3 SPIR-V / Intel Xe2 / Blackwell SM121:** Static ISA & formal verification (`spirv-val --target-env vulkan1.3` PASS, `intel_xe_isa check` PASS, `monk_check hazards=0` PASS); physical GPU silicon execution for `spirv`/`intel-xe`/`sm121` on `ORES04` recipes is `NOT_RUN` in this receipt.

## 6-Domain x 9-Backend Verification Matrix

| Compute Domain | Recipe | 5-Way Bit-Exact `COMPUTE_OUT_HASH` (Mac == Grace == x64 == RV64 == Wasm) | SPIR-V 1.3 (`spirv-val`) | Intel Xe2 (`intel_xe_isa`) | Blackwell SM121 (`monk_check`) | AMD MI300X `gfx942` Kernel & SHA-256 (Mac == Spark == MI300X) | Live MI300X Silicon |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **AI LLM Matrix** | `llm_mfma_gemm.ores` | `17050531415033689109` | `PASS` | `PASS` | `MONK PASS (hazards=0)` | `resir_gfx942_mfma` (`a193c03181c2bee2c34025113a29eb2b744a1831900aeee19ecda2c2fb026068`) | `max_abs_err=0.000000` (`C00=-2.000`, `EXACT`) |
| **AI MoE / FP8 Decode** | `llm_fp8_decode.ores` | `3781003349278426713` | `PASS` | `PASS` | `MONK PASS (hazards=0)` | `resir_gfx942_splitk` (`79fb58d435f39848c3b2f74a80d5337fd94260665c07bd2c5601f1a1c96e76db`) | `max_abs_err=0.000000` (`y0=-26.000`, `EXACT`) |
| **AI SSM / GDN State** | `ssm_gdn_state.ores` | `7693190406955064137` | `PASS` | `PASS` | `MONK PASS (hazards=0)` | `resir_gfx942_elem` (`2b7cfb2b9bbcf9b0af36f5cc3fe23de178a22fd4abfa87e68585af2dfe75ba7d`) | `max_abs_err=0.000000` (`e0=-8.500`, `EXACT`) |
| **Physics 2D PDE Stencil** | `physics_pde_stencil.ores` | `8040013313687105742` | `PASS` | `PASS` | `MONK PASS (hazards=0)` | `resir_gfx942_stencil` (`65fba9effa215562ec4db27edf88283c2eef9f38b796b643c07aa0007ac44b84`) | `max_abs_err=0.000000` (`s11=5.125`, `EXACT`) |
| **Signal / FFT Reduction** | `signal_fft_reduce.ores` | `14048385154945286935` | `PASS` | `PASS` | `MONK PASS (hazards=0)` | `resir_gfx942_reduce` (`e8eda65a50ec7d4620ca0493a215dffe5186fe5c383a68902d583e8a545e9178`) | `max_abs_err=0.000000` (`r0=-67.000`, `EXACT`) |
| **Crypto / Lattice NTT** | `crypto_ntt_stream.ores` | `4913991977085782598` | `PASS` | `PASS` | `MONK PASS (hazards=0)` | `resir_gfx942_elem` (`2b7cfb2b9bbcf9b0af36f5cc3fe23de178a22fd4abfa87e68585af2dfe75ba7d`) | `max_abs_err=0.000000` (`e0=-8.500`, `EXACT`) |

## Fail-Closed Negative Controls

- `bad_ores4_swap.ores` (`DRAM_LOAD` inside `BEGIN_RESIDENT_LOOP`): rejected with exit `71` (`ERR_ZERO_SWAP`).
- `bad_ores4_smem.ores` (`262144` B SMEM on `amd-mi300x` `65536` B limit): rejected with exit `72` (`ERR_CONTRACT`).
- Tampered WebAssembly binary (`mut.wasm`, magic flipped): rejected by `audit-wasm` with exit `81`.
- Tampered SPIR-V binary (`mut.spv`, magic flipped): rejected by `audit-spirv` with exit `82`.
- `gfx942` `MFMA_HAZARD` mutant (`s_nop 10 -> s_nop 0`) & `SGPR_TOP6_OVERLAP` mutant (`64 -> 48` SGPRs): rejected by `audit-gfx942` with exit `79` and exit `78`.
