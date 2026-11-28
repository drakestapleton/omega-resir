# Bare-Metal DGX Spark GB10 Straight-to-the-Metal UEFI (`RESIR-SPARK.EFI`)

100% pure seeded `OM-2` (`target a64efi`) bare-metal UEFI executable for the NVIDIA DGX Spark GB10 superchip (20-core Grace ARM64 + GB20B `sm_121` Blackwell GPU).

- **Zero Linux, Zero `nvidia.ko`, Zero `libcuda`, Zero C/Python/Node/LLVM/CUDA.**
- Compiled exclusively by pinned Spark `omc` (`85b84c6de85083e4d9d2368015c1ddcab3d863aada922be0e63d774dddf23134` from `git -C ~/git/omega-mv.git show main:seed/out/omc`).
- Composed read-only over `~/canon/omega-mv` plus 17 self-contained pure-`OM-2` physical GB10 override modules under [`baremetal_spark/gb10_silicon/`](gb10_silicon/) — zero edits to `~/canon/omega-mv`.
- **Verification status:** `QEMU-VERIFIED` (4/4 live 20-core AAVMF UEFI gates: Stages 1–3 + SMMUv3 + RO-NVMe/GPT/ext4/`OMFWBND1` SHA-256 + Microsoft Basic Data `EBD0A0A2` GPT + UEFI GOP `-device ramfb` + embedded `omega-resir` `sm_121` SASS/SHA-256 self-check + 96 MiB USB image boot + tamper negative control). Physical GB10 silicon execution remains **`gpu_silicon=NOT_RUN (awaiting physical console cold-boot)`**.

## What Changed vs `aienux/spark/spark_main.om`

`spark_main.om` halts at Stage 5 with `[SPARK FAIL stage=5 code=504]` (`SPK_E_WEIGHTS`) because it requires all 14 Qwen3.8-27B kernels and 64 weight layers to be bound.

[`resir_spark_main.om`](resir_spark_main.om) + [`gb10_silicon/`](gb10_silicon/) preserve the full bare-metal Stages 1–4 stack (with all physical GB10 silicon fixes applied) and replace Stage 5 with direct `omega-resir` `sm_121` silicon dispatch:

1. **Stage 1 (Slice A):** UEFI GOP framebuffer capture (`fb_con.om` with yellow-on-crimson physical HDMI panic/fail `WFE` hold, fast PSCI reset on headless QEMU) -> `ExitBootServices` -> EL2->EL1h -> MMU (`MAIR 0x440004ff`, `MMU_MAX_PT_FRAMES=1024`, 4 GiB Normal-NC pool with 512 MiB fallback) -> GICv3 + ITS -> 20-core Grace SMP (`SMP_ONLINE online=20 expected=20 failed=0`).
2. **Stage 2 (Slice B):** Multi-segment PCIe MCFG/ECAM Bus 0..1 probe (32-slot `bar0_mmio.om`, GB20B restricted to `10de:2e12` `BOOT_0=0x1bb000a1`, `BOOT_42=0x1bba1000`) -> `pcie_quiesce_unused` -> 16 KiB ACPI IORT + SMMUv3 A/B/C (16 streams / 64 spans, disjoint Normal-NC streams + 3 RMRs) -> `pcie_enable_endpoint` disables PCIe Extended Cap `ATS` (`0x000f` bit 15) and `PASID` (`0x001b` bits `2:0`) before setting `BusMaster` (matching `STE.EATS=0`, `STE.S1CDMax=0`) -> BAR0 MMIO mode 1 -> `irqbm` (`iqmode=2`, `SWGEN1` filter).
3. **Stage 3 (Slice D):** Strictly read-only NVMe -> GPT (`0FC63DAF`, `B921B045`, and Microsoft Basic Data `EBD0A0A2` fallback matching live Spark `nvme0n1p2`) -> 64-bit ext4 -> 128 KiB PRP burst loader (`spk_load_bnd_fast`) for `/aienos/spark-bundle.img` (`OMFWBND1` TOC + per-entry 64-bit FIPS 180-4 SHA-256 verification of kinds 1..6) -> RTL8127 200 ms reset init.
4. **Stage 4 (Slice C):** Programs `NV_PFB_FBHUB0_PCIE_FLUSH_SYSMEM_ADDR_HI/LO` (`0x008a1d5c`/`0x008a1d58`) from an SMMU-mapped Normal-NC page, builds full `580.173.02` `GspSystemInfo` + `notify_pa` + `SET_GUEST_SYSTEM_INFO` (`VGX 43.19`) + `WprMeta` `target=2` (`NONCOHERENT_SYSTEM`), boots GB20B SEC2/GSP-FMC (`s2cfg=[2,2,500000,500000,1,1,1]`, RPC 72 only, RPC 73 strictly omitted for autonomous EC thermal/fan control; prints full `[SEC2 DIAG]` + `s2out[3]` + `SMMU-B` `EVENTQ` if `s2boot` ever fails) -> `bstate==9` -> GMMU identity `VA==PA` (`pcf=1` uncached for `pb_pa`/`nc_base`) + `mminval` -> `rmchan` (`0xca6f` GPFIFO + `0xcec0` Blackwell Compute B, `vaBase=2 GiB`, `ALL_CHANNELS` RPC 54 `bsetpd` + `cmbind(marker_va + 16)`).
5. **Stage 5 (Omega RESIR Direct Silicon Dispatch):**
   - Encodes all 3 Monk-verified (`hazards=0`) `omega-resir` `sm_121` SASS kernels directly via `bw_enc_sm121.om` (`enc1`) and self-checks all 3 FIPS 180-4 SHA-256 digests via `sha256_bare.om`:
     - `ORES01` (`sovereign_brain.ores`): 56 insns = 896 B (`d1d6ed99a59765f8ad88d2001f9bd29c19a6305889b9ef37ae69f3ba82cf80cc`)
     - `ORES02` (`qwen_layer_resident.ores`): 128 insns = 2048 B (`3f32d4120243da9d60685287c7dc04392d848a39f039a88af12c51d52ebacfa5`)
     - `RESIR_SILICON` (`ORES01` 16-iteration resident loop with `R40..R43` zeroed, `IMAD.IADD R12, R15, 0x1, R12`, `@!P0 BRA 0x150` + GB10 Trap #4 `MEMBAR.ALL.SYS` [op 23] + `STG.E.STRONG.SYS` sentinel `0x52455349` at `out_va + 16`, verified by `nvdisasm -b SM121` and `monk_check` `hazards=0`): 64 insns = 1024 B (`09ace164820f81eac100f15d4b3150a6791cccf0b01331f29d8e8df1bfedd50e`)
   - Enforces GB10 hardware safety rules (Traps #1/#2 GPU-uncached Normal-NC buffers, Trap #4 explicit scoreboarding + `MEMBAR.ALL.SYS` + C3 tail, Trap #13 `0xdeadbeef` -> `0x52455349` sentinel verification).
   - Dispatches directly via bare-metal `rmchan` (`chpush` -> `DSB SY` -> `BAR0 0x00BB0090` doorbell -> `cmpoll` + `iqservice`), reads back output + completion marker + live GB20B/GSP identity registers, prints `RESIR_SPARK_SILICON_RECEIPT ...` and `RESIR_SPARK_SILICON_GATE PASS` to HDMI + UART `0x16A00000` (115200 8N1), and halts cleanly in `WFE`.

## Files

- `baremetal_spark/resir_spark_main.om` — Bare-metal `target a64efi` entry point (Stages 1–5).
- `baremetal_spark/gb10_silicon/` — 17 pure seeded `OM-2` physical GB10 override modules (`plat_gb10.om`, `bar0_mmio.om`, `pcie.om`, `mmu.om`, `smmuv3.om`, `gpt_ro.om`, `rtl8127.om`, `bare_a64efi.om`, `arena_bm.om`, `boot.om`, `irqbm.om`, `gmmu_bm.om`, `params.om`, `rmchan.om`, `fb_con.om`, `uart.om`, `sparkefi_resir.om`).
- `baremetal_spark/resir_silicon_sass_emit.om` — Pure-`OM-2` host tool emitting `resir_silicon.sass` + `resir_silicon.hxp1` for `monk_check`.
- `baremetal_spark/mk_qemu_nvme_disk.om` — Pure-`OM-2` synthetic 64 MiB GPT+ext4+`OMFWBND1` NVMe disk generator (supports both Linux FS and Microsoft Basic Data `EBD0A0A2` GPT type GUIDs; zero Python, zero `mkfs`/`dd`/`mount`).
- `baremetal_spark/build_resir_spark_efi.sh` — Pure POSIX `sh` build & 4-test QEMU AAVMF verification gate (`qemu_resir_qemu_efi`, `qemu_resir_tamper_neg`, `qemu_prod_gb10_boot_img`, `qemu_resir_basicdata_ramfb`).
- `receipts/resir_spark_efi_receipt.txt` — Immutable build, PE32+, Monk, `nvdisasm`, SHA-256, and 4/4 QEMU E2E verification receipt.

## Rebuild & Re-Verify (Host / QEMU Only — Zero Disk/UEFI/GPU Writes)

```sh
sh baremetal_spark/build_resir_spark_efi.sh
```

Staged artifacts written to `/tmp/resir-spark-stage/`:

| Artifact | Size | Verification | SHA-256 |
|---|---|---|---|
| `/tmp/resir-spark-stage/RESIR-SPARK.EFI` | `662,528 B` | PE32+ `0xaa64` `EFI_APP`, `SizeOfImage=10,641,408 B`; QEMU Stage 1 20/20 SMP -> clean fail-closed Stage 2 `code=201` | `882b54fdd76b00bb51e7019a5b87aa34b941b391db57fe9ac411ff3fa4c5bcd4` |
| `/tmp/resir-spark-stage/RESIR-SPARK-QEMU.EFI` | `662,528 B` | PE32+ `0xaa64` `EFI_APP`; QEMU Stages 1–3 + `EBD0A0A2` Basic Data + `-device ramfb` GOP + RESIR SASS SHA-256 PASS + tamper `code=304` PASS | `3fb71335058116c7df9ca70e6d458826d5da9c7e8a5d354472f713451bb5b6a1` |
| `/tmp/resir-spark-stage/resir-spark-boot.img` | `100,663,296 B` (96 MiB) | Pure-`OM-2` GPT+FAT32 ESP (`AIENUX`), booted directly in QEMU AAVMF -> Stage 1 20/20 SMP -> Stage 2 `code=201`, 0 PANIC | `7ae55ed1a2b80c36035d2cb878c0ce2939cc071f1c7f64c322a4b39e4af754ee` |
| `/tmp/resir-spark-stage/resir_silicon.sass` | `1,024 B` (64 insns) | `monk_check` `MONK PASS hazards=0`, `nvdisasm -b SM121` verified (`IMAD.IADD`, `@!P0 BRA`, `R40..R43=0`, `MEMBAR.ALL.SYS` + `STG.E.STRONG.SYS`) | `09ace164820f81eac100f15d4b3150a6791cccf0b01331f29d8e8df1bfedd50e` |

## Physical Console Cold-Boot Checklist (`AIENOSRECOV` + HDMI / UART `0x16A00000`)

> Run ONLY at the physical DGX Spark console. Never modifies Ubuntu's `/boot/efi` (`nvme0n1p1`), `BootOrder`, or `Boot0001`.

1. **Attach serial terminal (optional if watching HDMI):** connect USB-UART to Spark 16550 UART `0x16A00000` (`115200 8N1`) -> `screen /dev/cu.usbserial-* 115200`. HDMI displays live GOP output and holds yellow-on-crimson in `WFE` on any error.
2. **Full cold AC power-cycle Spark:** run `sudo poweroff`, wait for power LED off, **unplug AC for 10 seconds**, plug back in, and power on (never warm-reboot after GPU init).
3. **Select `AIENOSRECOV` USB in AMI UEFI Boot Menu:** press `F7`/`F11`/`Del` and select `UEFI: USB USB Hard Drive, Partition 1 (AIENOSRECOV)`.
4. **Capture the receipt:** confirm `[RESIR-SPARK 1/5]` .. `[RESIR-SPARK 5/5]`, `RESIR_SPARK_SILICON_GATE PASS`, and audible EC fan spin. Power-cycle afterwards to boot straight back into Ubuntu Linux.
