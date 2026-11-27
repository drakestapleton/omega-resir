# Bare-Metal DGX Spark GB10 Straight-to-the-Metal UEFI (`RESIR-SPARK.EFI`)

100% pure seeded `OM-2` (`target a64efi`) bare-metal UEFI executable for the NVIDIA DGX Spark GB10 superchip (20-core Grace ARM64 + GB20B `sm_121` Blackwell GPU).

- **Zero Linux, Zero `nvidia.ko`, Zero `libcuda`, Zero C/Python/Node/LLVM/CUDA.**
- Compiled exclusively by pinned Spark `omc` (`85b84c6de85083e4d9d2368015c1ddcab3d863aada922be0e63d774dddf23134` from `git -C ~/git/omega-mv.git show main:seed/out/omc`).
- Composed read-only over `~/canon/omega-mv` (`aienux/spark/`, `aienux/kernel/`, `aienux/disk/`, `aienux/net/`, `gpu/driver/`, `gpu/nvidia/`, `seed/build/sparkefi.om`, `aienux/tools/spark-image/spark-image.om`) — zero edits to `~/canon/omega-mv`.
- **Verification status:** `QEMU-VERIFIED` (20-core AAVMF UEFI Stages 1–3 + SMMUv3 + RO-NVMe/GPT/ext4/`OMFWBND1` SHA-256 + embedded `omega-resir` `sm_121` SASS/SHA-256 self-check + 96 MiB USB image boot + negative controls). Physical GB10 silicon execution remains **`gpu_silicon=NOT_RUN (awaiting physical console cold-boot)`**.

## What Changed vs `aienux/spark/spark_main.om`

`spark_main.om` halts at Stage 5 with `[SPARK FAIL stage=5 code=504]` (`SPK_E_WEIGHTS`) because it requires all 14 Qwen3.8-27B kernels and 64 weight layers to be bound.

[`resir_spark_main.om`](resir_spark_main.om) preserves the full proven bare-metal Stages 1–4 stack and replaces Stage 5 with direct `omega-resir` `sm_121` silicon dispatch:

1. **Stage 1 (Slice A):** UEFI `ExitBootServices` -> EL2->EL1h -> MMU (`MAIR 0x440004ff`, 512 MiB Normal-NC pool) -> GICv3 + ITS -> 20-core Grace SMP (`SMP_ONLINE online=20 expected=20 failed=0`).
2. **Stage 2 (Slice B):** Multi-segment PCIe MCFG/ECAM Bus 0..1 probe -> GB20B (`0x10de`, `BOOT_0=0x1bb000a1`, `BOOT_42=0x1bba1000`) / NVMe / RTL8127 -> `pcie_quiesce_unused` -> ACPI IORT + SMMUv3 A/B/C (disjoint Normal-NC streams + 3 RMRs) -> BAR0 MMIO mode 1 -> `irqbm` (`iqmode=2`).
3. **Stage 3 (Slice D):** Strictly read-only NVMe -> GPT -> 64-bit ext4 -> `/aienos/spark-bundle.img` (`OMFWBND1` TOC + per-entry FIPS 180-4 SHA-256 verification of kinds 1..6) -> RTL8127 init.
4. **Stage 4 (Slice C):** GB20B GSP-FMC cold-boot (`abbuild` pre-queues RPC 72 only and strictly omits RPC 73 so GSP preserves compiled-in thermal/DPM defaults and Spark EC maintains autonomous fan/thermal regulation) -> `bstate==9` -> GMMU identity `VA==PA` + `mminval` -> `rmchan` (`0xca6f` GPFIFO + `0xcec0` Blackwell Compute B + RPC 54 `bsetpd` + `cmbind(marker_va + 16)`).
5. **Stage 5 (Omega RESIR Direct Silicon Dispatch):**
   - Encodes all 3 Monk-verified (`hazards=0`) `omega-resir` `sm_121` SASS kernels directly via `bw_enc_sm121.om` (`enc1`) and self-checks all 3 FIPS 180-4 SHA-256 digests via `sha256_bare.om`:
     - `ORES01` (`sovereign_brain.ores`): 56 insns = 896 B (`d1d6ed99a59765f8ad88d2001f9bd29c19a6305889b9ef37ae69f3ba82cf80cc`)
     - `ORES02` (`qwen_layer_resident.ores`): 128 insns = 2048 B (`3f32d4120243da9d60685287c7dc04392d848a39f039a88af12c51d52ebacfa5`)
     - `RESIR_SILICON` (`ORES01` 16-iteration resident loop with `R40..R43` zeroed, `IMAD.IADD R12, R15, 0x1, R12`, `@!P0 BRA 0x150` + GB10 Trap #4 `MEMBAR.ALL.SYS` [op 23] + `STG.E.STRONG.SYS` sentinel `0x52455349` at `out_va + 16`, verified by `nvdisasm -b SM121` and `monk_check` `hazards=0`): 64 insns = 1024 B (`09ace164820f81eac100f15d4b3150a6791cccf0b01331f29d8e8df1bfedd50e`)
   - Enforces GB10 hardware safety rules:
     - **Traps #1 & #2:** `marker_va`, `pb_pa`, `in_va`, `out_va`, `sent_va`, `qmds`, `banks`, and `sems` are all allocated in GPU-uncached Normal-NC memory (`dma_alloc_nc`, `MAIR 0x44`, `GMHPOLL`).
     - **Trap #4:** Every SASS control word is explicitly scoreboarded (`monk_check` `hazards=0`), declared GPRs = `64` (`peak=56`, `>= used+2`), `MEMBAR.ALL.SYS` (op 23, system-scope barrier covering `.SC.SYS`) precedes the `STG.E.STRONG.SYS` tail store, and pushbuffer ends with the C3 tail (`marker1(WFI) -> L2_FLUSH -> marker2(WFI)`).
     - **Trap #13:** `sent_va` (`out_va + 16`) is poisoned with `0xdeadbeef` before launch and verified equal to `0x52455349` (`"RESI"`) alongside `out_w0 != 0x3f000000` after completion.
   - Dispatches directly via bare-metal `rmchan` (`chpush` -> `DSB SY -> GPFIFO -> DSB SY -> USERD.GPPut -> DSB SY -> BAR0 0x00BB0090 doorbell` -> `cmsub` -> bounded `cmpoll` + `iqservice`), reads back output + completion marker + live GB20B/GSP identity registers, prints `RESIR_SPARK_SILICON_RECEIPT ...` and `RESIR_SPARK_SILICON_GATE PASS` to UART `0x16A00000` (115200 8N1), and halts cleanly in `WFE`.

## Files

- `baremetal_spark/resir_spark_main.om` — Bare-metal `target a64efi` entry point (Stages 1–5).
- `baremetal_spark/resir_silicon_sass_emit.om` — Pure-`OM-2` host tool emitting `resir_silicon.sass` + `resir_silicon.hxp1` for `monk_check`.
- `baremetal_spark/mk_qemu_nvme_disk.om` — Pure-`OM-2` synthetic 64 MiB GPT+ext4+`OMFWBND1` NVMe disk generator for QEMU verification (zero Python, zero `mkfs`/`mke2fs`/`dd`/`mount`).
- `baremetal_spark/build_resir_spark_efi.sh` — Pure POSIX `sh` build & QEMU AAVMF verification gate.
- `receipts/resir_spark_efi_receipt.txt` — Immutable build, PE32+, Monk, `nvdisasm`, SHA-256, and QEMU E2E verification receipt.

## Rebuild & Re-Verify (Host / QEMU Only — Zero Disk/UEFI/GPU Writes)

```sh
sh baremetal_spark/build_resir_spark_efi.sh
```

Staged artifacts written to `/tmp/resir-spark-stage/`:

| Artifact | Size | Verification | SHA-256 |
|---|---|---|---|
| `/tmp/resir-spark-stage/RESIR-SPARK.EFI` | `619,520 B` | PE32+ `0xaa64` `EFI_APP`, `SizeOfImage=10,592,256 B`; QEMU Stage 1 20/20 SMP -> clean fail-closed Stage 2 `code=201` | `8bb42a589e279938a27edd168bf5aeb232d7e8096a1e78a4ff227f5ac2532ff8` |
| `/tmp/resir-spark-stage/RESIR-SPARK-QEMU.EFI` | `619,520 B` | PE32+ `0xaa64` `EFI_APP`; QEMU Stages 1–3 + embedded `ORES01`/`ORES02`/`RESIR_SILICON` SHA-256 PASS + tamper `code=304` PASS | `85d14dce5156025fd125270f04b0ea734df25c63de601db396a085d57847eb28` |
| `/tmp/resir-spark-stage/resir-spark-boot.img` | `100,663,296 B` (96 MiB) | Pure-`OM-2` GPT+FAT32 ESP (`AIENUX`), booted directly in QEMU AAVMF -> Stage 1 20/20 SMP -> Stage 2 `code=201`, 0 PANIC | `fdc575201554896bba2e39529e7a38097da3b115b41280d94ddb107821e927d2` |
| `/tmp/resir-spark-stage/resir_silicon.sass` | `1,024 B` (64 insns) | `monk_check` `MONK PASS hazards=0`, `nvdisasm -b SM121` verified (`IMAD.IADD`, `@!P0 BRA`, `R40..R43=0`, `MEMBAR.ALL.SYS` + `STG.E.STRONG.SYS`) | `09ace164820f81eac100f15d4b3150a6791cccf0b01331f29d8e8df1bfedd50e` |

## Drake's 4-Step Console Staging Checklist (`sda1` `AIENOSRECOV` + UART `0x16A00000`)

> Run ONLY at the physical DGX Spark console. Never modifies Ubuntu's `/boot/efi` (`nvme0n1p1`), `BootOrder`, or `Boot0001`.

**Step 1 — Verify staged SHA-256 digests and confirm `/dev/sda1` is `AIENOSRECOV`:**
```sh
sha256sum -c /tmp/resir-spark-stage/SHA256SUMS.txt
lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINT /dev/sda1
```

**Step 2 — Stage `RESIR-SPARK.EFI` onto `sda1` (`AIENOSRECOV`):**
```sh
sudo mkdir -p /mnt/aienosrecov && sudo mount /dev/disk/by-label/AIENOSRECOV /mnt/aienosrecov
sudo mkdir -p /mnt/aienosrecov/EFI/BOOT
sudo cp /tmp/resir-spark-stage/RESIR-SPARK.EFI /mnt/aienosrecov/EFI/BOOT/BOOTAA64.EFI
printf 'fs0:\\EFI\\BOOT\\BOOTAA64.EFI\r\n' | sudo tee /mnt/aienosrecov/STARTUP.NSH >/dev/null
sha256sum /mnt/aienosrecov/EFI/BOOT/BOOTAA64.EFI && sync && sudo umount /mnt/aienosrecov
```

**Step 3 — Attach serial terminal to Spark 16550 UART `0x16A00000` (115200 8N1):**
```sh
# macOS (USB-UART adapter):
screen /dev/cu.usbserial-* 115200
# Linux (USB-UART adapter):
picocom -b 115200 /dev/ttyUSB0
```
Expected UART receipt on physical GB10 silicon:
- `[RESIR-SPARK 1/5]` .. `[RESIR-SPARK 5/5]`
- `RESIR_SPARK_SILICON_RECEIPT status=PASS driver=ZERO_LINUX_ZERO_NVIDIA_KO`
- `gpu_boot0=0x1bb000a1 gpu_boot42=0x1bba1000 gsp_bstate=9 ... sentinel=0x52455349`
- `RESIR_SPARK_SILICON_GATE PASS`

**Step 4 — Cold-boot `AIENOSRECOV` USB (one-shot via UEFI Boot Menu):**
```sh
sudo systemctl reboot --firmware-setup
```
Select the `AIENOSRECOV` USB drive in the UEFI Boot Manager. Once `RESIR_SPARK_SILICON_GATE PASS` prints on UART `0x16A00000`, power-cycle or reset returns straight to Ubuntu Linux.
