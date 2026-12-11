# Native AMD CDNA3 (`gfx942`, `isa=19`) Backend Receipt (`2026-12-11`)

## Summary

`omega-resir` (`resir_cc`) now natively compiles `amd-mi300x` (`isa=19`, `BK_GFX942 = 9`) directly in Pure Seeded Omega (`resir_gfx942.om`) into self-contained HSA v5 `AMDGPU_HSACO` ELF64 binaries (`EM_AMDGPU=224`, `e_flags=0x54c`, `.rodata` kernel descriptor, `.note` MessagePack v1.2 metadata) with zero C, C++, GCC, Python, LLVM, or `memfd_create` dependencies in the compiler.

## Scope & Evidence Labels

- **Scope label:** `MICROKERNEL_SASS_PASS` (two standalone native `gfx942` HSACO kernels verified bit-exact on live AMD Instinct MI300X silicon; full-model inference remains governed by the `omega-mv` Session D E3v3 receipt).
- **Hardware telemetry:** `XID_DELTA=0` (`before=0`, `after=0`) on **AMD Instinct MI300X VF** (`Card Model: 0x74b5`, `Card Vendor: 0x1002`, `gfx942`, junction `43.0 C`, memory `40.0 C`).
- **Compiler parity:** Bit-for-bit identical HSACO output across Apple Silicon macOS (`target a64macos`, `omc` SHA-256 `31e72871859828e19493d7395b9c70ff52e6f318bf1a8739863536d1897e2a72`) and DGX Spark Linux AArch64 (`omc` SHA-256 `6ac2b1e7bd9b37f8800a0199960f9cb8170707d9fc58f51f3f00125a2d070173`), plus cross-compile check for `target x86linux`.

## Verified Emitted HSACO Artifacts

| Kernel | Mode / Dispatch | Code Bytes | HSACO Bytes | SHA-256 (macOS == Spark == MI300X) | Live MI300X Result |
| --- | --- | ---: | ---: | --- | --- |
| `resir_gfx942_mfma` | `emit amd-mi300x` (`ORES02`/`ORES03`) / `emit-gfx942` | 324 B (64 insns) | 2,992 B | `a193c03181c2bee2c34025113a29eb2b744a1831900aeee19ecda2c2fb026068` | `max_abs_err=0.000000` (`32x32x64` BF16->FP32 MFMA GEMM, `C00=-2.000`, `EXACT`) |
| `resir_gfx942_splitk` | `emit amd-mi300x` (`ORES01`) / `emit-gfx942-splitk` | 384 B (77 insns) | 2,912 B | `79fb58d435f39848c3b2f74a80d5337fd94260665c07bd2c5601f1a1c96e76db` | `max_abs_err=0.000000` (`16x2048` 4-wave Split-K FP8 E4M3FNUZ GEMV, `y0=-26.000`, `EXACT`) |

## Mechanical Verification Gates

1. **Master `chips.tsv` Sync (`omega-mv` `6adfb231cc5169e079b6ba936b9940b488097159`):** `CT_BK_GFX942 = 9` (`gfx942`) wired for `amd-mi300x` (`isa=19`); `NG-CHIPS-TSV-GATE PASS chips=24 controls=6` on macOS and DGX Spark.
2. **Independent Disassembly Oracles:** `llvm-objdump -d --mcpu=gfx942` (LLVM 20.1.6 on macOS & LLVM 18.1.3 on DGX Spark) decoded every instruction cleanly with zero unknown/invalid opcodes (`v_mfma_f32_16x16x16_bf16`, `s_nop 10`, `v_fma_f32`, `v_cvt_pk_f32_fp8_e32`, `v_pk_fma_f32`, `s_nop 1` + 6-stage `v_add_f32_dpp`, `ds_write_b32`, `ds_read_b32`, `s_endpgm`).
3. **Independent Pure-Omega HSACO Loader (`omega-mv/gpu/targets.om`):** `LOAD ACCEPT AMDGPU_HSACO target=amdgcn-amd-amdhsa--gfx942 mach=0x4c abi=3 kernels=1` on both HSACOs on both macOS and Spark.
4. **Built-in Static Auditor (`resir_cc audit-gfx942`) + Mutant Negative Controls:**
   - Clean MFMA HSACO: `GFX942_AUDIT PASS insns=64 mfma=1 max_sgpr=44 sgpr_limit=58 endpgm=1`
   - Clean Split-K HSACO: `GFX942_AUDIT PASS insns=77 mfma=0 max_sgpr=44 sgpr_limit=58 endpgm=1`
   - Mutant 1 (`MFMA_HAZARD`, `s_nop 10` shaved to `s_nop 0` at offset `956`): rejected with exit `79` (`GFX942_AUDIT_FAIL MFMA_HAZARD`).
   - Mutant 2 (`SGPR_TOP6_OVERLAP`, `rsrc1` shaved `64 -> 48` SGPRs at offset `560`, lowering limit to `42` so `s44 >= 42`): rejected with exit `78` (`GFX942_AUDIT_FAIL SGPR_TOP6_OVERLAP`).
5. **Zero-Recompile Synthetic `isa=19` Chip Test:** Appending `amd-mi350x-synth` (`isa=19`, `backend=gfx942`) to a temporary `chips.tsv` emitted a byte-identical HSACO without recompiling `resir_cc`.
6. **Live Silicon Catch & Fix:** First live MI300X execution of `resir_gfx942_splitk` caught a CDNA3 DPP RAW hazard (back-to-back `v_add_f32_dpp v4, v4, v4` without `s_nop 1`). Adding `s_nop 1` before each `v_add_f32_dpp` in `resir_gfx942.om` immediately resolved the mismatch to `max_abs_err=0.000000` (`EXACT`, `XID_DELTA=0`).
7. **Full Cross-Platform Gates:** `MAC_RESIR_GATE PASS` (`verify_mac_gate.txt`) and `SPARK_RESIR_GATE PASS` (`verify_spark_gate.txt`).
