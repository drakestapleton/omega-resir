# Omega Resonator IR (`omega-resir`)

Sovereign, write-once, multi-chip intermediate representation (`ORES01`) and pure seeded `OM-2` compiler ([resir_cc.om](file:///Users/drakestapleton/workspace/omega-resir/resir_cc.om)) plugged directly into `omega-mv`'s 16-chip `TargetDesc` hardware matrix, FIPS 180-4 `SEMANTIC_ID`, `bw_enc_sm121.om`, and `monk_check`.

## What Only Omega Does Here

1. **Compile-Time Zero-Swap Physics Laws (Stricter Than Hardware):**
   Any `DRAM_LOAD` or `DRAM_STORE` inside `BEGIN_RESIDENT_LOOP .. END_RESIDENT_LOOP` is refused at compile time (`exit 71`: `ERR_SWAP_IN_LOOP`).
2. **16-Target Hardware Contract Enforcement Before Emission:**
   Checks `REQ_SMEM`, `REQ_REGS`, `EXEC_SIMT_WARP` / `EXEC_SCALAR_SIMD`, subgroup width, and MMA/feature bits against `TargetDesc[0..15]` before emitting a single byte (`exit 72`: `TDK_ERR_*`).
3. **One Sovereign Source (`SEMANTIC_ID=1813e3e522d7ff090862a259d72cd2c83c33495741e2817ef2697897ddc1615a`) → 4 Real Targets:**
   From identical [programs/sovereign_brain.ores](file:///Users/drakestapleton/workspace/omega-resir/programs/sovereign_brain.ores) and identical [resir_cc.om](file:///Users/drakestapleton/workspace/omega-resir/resir_cc.om):
   - **Apple Silicon ARM64 Mach-O (`emit-apple-m`):** **`HOST-VERIFIED`** (`7.332 ms`, `2.793B` bit-passes/s, `8/8` exact holographic recoveries, `err_bits=0`, `0%..40%` exact lock, `50%` abstained) — [receipts/mac_run.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/mac_run.txt).
   - **DGX Spark Grace ARMv9.2 Static ELF (`emit-grace-x925`):** **`HOST-VERIFIED`** (`1.637 ms`, **`4.478×`** faster than Apple Silicon = `12.51B` bit-passes/s / `212.6B` 1-bit gate ops/s, `0` dynamic deps in [receipts/spark_readelf.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/spark_readelf.txt), **100% bit-exact semantic parity** with MacBook!) — [receipts/spark_grace_run.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/spark_grace_run.txt).
   - **x86-64 Linux Static ELF (`emit-x64-linux`):** **`ELF BUILT` + `EMULATED`** under `qemu-x86_64` (`61.61 ms`, **100% bit-exact semantic parity** with MacBook and Spark Grace!) — [receipts/spark_x64_emu.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/spark_x64_emu.txt).
   - **Blackwell GB10 SM121 SASS (`emit-sm121`):** **`MONK-VERIFIED (0 HAZARDS)`** (`32` insns, `512 B`, zero `LDG`/`STG` inside loop, verified by pure-OM-2 `monk_check`) — [receipts/spark_sm121_monk.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/spark_sm121_monk.txt). **Live GB10 GPU silicon execution remains `NOT_RUN`** pending console cold-boot into bare-metal `SPARK.EFI` (`000f:01:00.0` currently unbound on Linux).
4. **4 Killed Negative Controls:**
   - `bad_swap_in_loop.ores` → `exit 71` (`ERR_SWAP_IN_LOOP`, [receipts/neg1_swap_loop.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/neg1_swap_loop.txt))
   - `bad_over_smem.ores` (`98,304 B`) on `strix-halo` (`65,536 B` cap) → `exit 72` (`TDK_ERR_2`, while `sm121` passes, [receipts/neg2_over_smem.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/neg2_over_smem.txt))
   - `bad_over_regs.ores` (`48` regs) on `x64-linux` (`15` GPRs) → `exit 72` (`TDK_ERR_3`, [receipts/neg3_over_regs.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/neg3_over_regs.txt))
   - 1-bit reverse Feistel mutant → `exit 110` (`OM-2 Trap 10: ENSURES`, [receipts/neg4_rev_mutant.txt](file:///Users/drakestapleton/workspace/omega-resir/receipts/neg4_rev_mutant.txt))

## Verification

```sh
sh verify_mac.sh
shasum -a 256 -c receipts/SHA256SUMS.txt
```
