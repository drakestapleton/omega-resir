#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# baremetal_spark/build_resir_mathphys_efi.sh
# Pure POSIX sh + pure seeded OM-2 builder & 4/4 20-core QEMU AAVMF verifier for
# bare-metal DGX Spark GB10 RESIR-MATHPHYS.EFI (ZERO Linux, ZERO nvidia.ko, ZERO libcuda,
# ZERO C/Python/LLVM/CUDA, ZERO writes to ~/canon/omega-mv or /boot/efi).
set -eu

PIN_SPARK_OMC="85b84c6de85083e4d9d2368015c1ddcab3d863aada922be0e63d774dddf23134"
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
CANON="${OMEGA_MV:-$HOME/canon/omega-mv}"
OMEGA_MV_GIT="${OMEGA_MV_GIT:-$HOME/git/omega-mv.git}"
STAGE="${STAGE_DIR:-/tmp/resir-mathphys-stage}"

[ -d "$CANON/aienux/spark" ] || { echo "FAIL: read-only canon omega-mv not found at $CANON" >&2; exit 1; }
[ -d "$OMEGA_MV_GIT" ] || { echo "FAIL: omega-mv git repo not found at $OMEGA_MV_GIT" >&2; exit 1; }

mkdir -p "$STAGE"
WORK=$(mktemp -d "${TMPDIR:-/tmp}/resir-mathphys-build.XXXXXX")
trap 'rm -rf "$WORK"' EXIT

echo "=== [1/7] Pin & Verify Spark omc ($PIN_SPARK_OMC) ==="
OMC="$WORK/omc"
git -C "$OMEGA_MV_GIT" show main:seed/out/omc > "$OMC"
chmod 755 "$OMC"
actual_omc_sha=$(sha256sum "$OMC" | awk '{print $1}')
if [ "$actual_omc_sha" != "$PIN_SPARK_OMC" ]; then
  echo "FAIL: pinned omc sha256 mismatch: got $actual_omc_sha expected $PIN_SPARK_OMC" >&2
  exit 1
fi
echo "PASS pinned_omc sha256=$actual_omc_sha"

echo "=== [2/7] Build Pure-OM-2 Tools (sparkefi, spark-image, monk_check, resir_mp_stage5_emit, mk_qemu_nvme_disk) ==="
cat "$CANON/seed/build/common.om" "$SCRIPT_DIR/gb10_silicon/sparkefi_resir.om" | "$OMC" > "$WORK/om-sparkefi"
chmod 755 "$WORK/om-sparkefi"

"$OMC" < "$CANON/aienux/tools/spark-image/spark-image.om" > "$WORK/om-spark-image"
chmod 755 "$WORK/om-spark-image"

{ printf 'om2\n'; cat "$CANON/seed/ng/sha256.om" "$CANON/gpu/nvidia/om/codegen/bw_hazard.om" "$CANON/seed/helix/hx_dec_ext.om" "$CANON/seed/helix/monk_check.om"; } | "$OMC" > "$WORK/monk_check"
chmod 755 "$WORK/monk_check"

{ printf 'om2\n'; cat "$CANON/seed/ng/sha256.om" "$CANON/om/encoder/bw_enc_sm121.om" "$SCRIPT_DIR/resir_mp_stage5_emit.om"; } | "$OMC" > "$WORK/resir_mp_stage5_emit"
chmod 755 "$WORK/resir_mp_stage5_emit"

{ printf 'om2\n'; cat "$CANON/aienux/disk/sha256_bare.om" "$SCRIPT_DIR/mk_qemu_nvme_disk.om"; } | "$OMC" > "$WORK/mk_qemu_nvme_disk"
chmod 755 "$WORK/mk_qemu_nvme_disk"
echo "PASS pure_om2_tools_built (5/5 compiled by pinned omc)"

echo "=== [3/7] Verify Monk Check (hazards=0) + Tamper Negative Control on Stage 5 MathPhys SASS ==="
"$WORK/resir_mp_stage5_emit" "$STAGE/resir_mp_stage5.sass" "$STAGE/resir_mp_stage5.hxp1"
"$WORK/monk_check" "$STAGE/resir_mp_stage5.sass" "$STAGE/resir_mp_stage5.sass" "$STAGE/resir_mp_stage5.hxp1" | tee "$STAGE/monk_resir_mp_stage5.log"
grep -q "MONK PASS .* hazards=0" "$STAGE/monk_resir_mp_stage5.log"

"$WORK/resir_mp_stage5_emit" "$WORK/resir_mp_stage5_tamper.sass" "$WORK/resir_mp_stage5_tamper.hxp1" tamper >/dev/null
set +e
"$WORK/monk_check" "$STAGE/resir_mp_stage5.sass" "$WORK/resir_mp_stage5_tamper.sass" "$STAGE/resir_mp_stage5.hxp1" > "$STAGE/monk_neg_tamper.log" 2>&1
rc_mneg=$?
set -e
[ "$rc_mneg" = "12" ] || { echo "FAIL: monk_check negative tamper expected exit 12 got $rc_mneg" >&2; exit 1; }
echo "PASS monk_neg_tamper exit=$rc_mneg"

echo "=== [4/7] Prepare Read-Only Symlink Composition Tree & Build PE32+ EFI Apps ==="
COMP="$WORK/compose"
GB10_OVR="$SCRIPT_DIR/gb10_silicon"
mkdir -p "$COMP/aienux/kernel/arm64" "$COMP/aienux/kernel/hal" "$COMP/aienux/disk" \
         "$COMP/aienux/net/rtl8127/om/rtl8127" "$COMP/aienux/spark" \
         "$COMP/gpu/driver/gsp" "$COMP/gpu/driver/chan"

ln -s "$CANON/seed" "$COMP/seed"
ln -s "$CANON/om" "$COMP/om"
ln -s "$CANON/gpu/nvidia" "$COMP/gpu/nvidia"
ln -s "$CANON/aienux/net/tcp" "$COMP/aienux/net/tcp"
ln -s "$CANON/aienux/net/wire" "$COMP/aienux/net/wire"

for f in "$CANON/aienux/kernel/arm64/"*; do ln -s "$f" "$COMP/aienux/kernel/arm64/"; done
ln -sf "$GB10_OVR/mmu.om" "$COMP/aienux/kernel/arm64/mmu.om"
ln -sf "$GB10_OVR/uart.om" "$COMP/aienux/kernel/arm64/uart.om"

for f in "$CANON/aienux/kernel/hal/"*; do ln -s "$f" "$COMP/aienux/kernel/hal/"; done
ln -sf "$GB10_OVR/bar0_mmio.om" "$COMP/aienux/kernel/hal/bar0_mmio.om"
ln -sf "$GB10_OVR/pcie.om" "$COMP/aienux/kernel/hal/pcie.om"
ln -sf "$GB10_OVR/smmuv3.om" "$COMP/aienux/kernel/hal/smmuv3.om"

for f in "$CANON/aienux/disk/"*; do ln -s "$f" "$COMP/aienux/disk/"; done
ln -sf "$GB10_OVR/gpt_ro.om" "$COMP/aienux/disk/gpt_ro.om"

for f in "$CANON/aienux/net/rtl8127/om/rtl8127/"*; do ln -s "$f" "$COMP/aienux/net/rtl8127/om/rtl8127/"; done
ln -sf "$GB10_OVR/rtl8127.om" "$COMP/aienux/net/rtl8127/om/rtl8127/rtl8127.om"
ln -sf "$GB10_OVR/bare_a64efi.om" "$COMP/aienux/net/rtl8127/om/rtl8127/bare_a64efi.om"

for f in "$CANON/gpu/driver/gsp/"*; do ln -s "$f" "$COMP/gpu/driver/gsp/"; done
ln -sf "$GB10_OVR/arena_bm.om" "$COMP/gpu/driver/gsp/arena_bm.om"
ln -sf "$GB10_OVR/boot.om" "$COMP/gpu/driver/gsp/boot.om"
ln -sf "$GB10_OVR/irqbm.om" "$COMP/gpu/driver/gsp/irqbm.om"

for f in "$CANON/gpu/driver/chan/"*; do ln -s "$f" "$COMP/gpu/driver/chan/"; done
ln -sf "$GB10_OVR/gmmu_bm.om" "$COMP/gpu/driver/chan/gmmu_bm.om"
ln -sf "$GB10_OVR/params.om" "$COMP/gpu/driver/chan/params.om"
ln -sf "$GB10_OVR/rmchan.om" "$COMP/gpu/driver/chan/rmchan.om"

ln -sf "$GB10_OVR/plat_gb10.om" "$COMP/aienux/spark/plat_gb10.om"
ln -s "$CANON/aienux/spark/plat_qemu.om" "$COMP/aienux/spark/plat_qemu.om"
ln -sf "$GB10_OVR/fb_con.om" "$COMP/aienux/spark/fb_con.om"
ln -sf "$SCRIPT_DIR/resir_mathphys_spark_main.om" "$COMP/aienux/spark/spark_main.om"

(
  cd "$COMP"
  PLAT=gb10 OMC="$OMC" "$WORK/om-sparkefi" "$STAGE/RESIR-MATHPHYS.EFI" | tee "$STAGE/pe_verify_gb10.log"
  PLAT=qemu OMC="$OMC" "$WORK/om-sparkefi" "$STAGE/RESIR-MATHPHYS-QEMU.EFI" | tee "$STAGE/pe_verify_qemu.log"
)

grep -q "PE32+ Machine=0xaa64 Subsystem=EFI_APP" "$STAGE/pe_verify_gb10.log"
grep -q "PE32+ Machine=0xaa64 Subsystem=EFI_APP" "$STAGE/pe_verify_qemu.log"

echo "=== [5/7] Build Pure-OM-2 Bootable 96 MiB GPT+FAT32 USB Image (resir-mathphys-boot.img) ==="
IMGDIR="$WORK/usbimg"
mkdir -p "$IMGDIR"
cp "$STAGE/RESIR-MATHPHYS.EFI" "$IMGDIR/BOOTAA64.EFI"
(
  cd "$IMGDIR"
  "$WORK/om-spark-image"
)
mv -f "$IMGDIR/spark-boot.img" "$STAGE/resir-mathphys-boot.img"
img_bytes=$(wc -c < "$STAGE/resir-mathphys-boot.img" | tr -d ' ')
[ "$img_bytes" = "100663296" ] || { echo "FAIL: expected 100663296 B USB image, got $img_bytes" >&2; exit 1; }
echo "PASS usb_boot_image path=$STAGE/resir-mathphys-boot.img bytes=$img_bytes sha256=$(sha256sum "$STAGE/resir-mathphys-boot.img" | awk '{print $1}')"

echo "=== [6/7] Live 20-Core QEMU AAVMF UEFI Verification (QEMU-VERIFIED; gpu_silicon=NOT_RUN) ==="
code="${A64EFI_CODE:-}"
for f in /usr/share/qemu-efi-aarch64/QEMU_EFI.fd \
         /usr/share/edk2/aarch64/QEMU_EFI.fd \
         /usr/share/AAVMF/QEMU_EFI.fd \
         /opt/homebrew/share/qemu/edk2-aarch64-code.fd; do
  [ -z "$code" ] && [ -f "$f" ] && code="$f"
done
[ -n "$code" ] && [ -f "$code" ] || { echo "FAIL: EDK2 AAVMF firmware not found" >&2; exit 1; }
command -v qemu-system-aarch64 >/dev/null 2>&1 || { echo "FAIL: qemu-system-aarch64 not found" >&2; exit 1; }

"$WORK/mk_qemu_nvme_disk" "$WORK/nvme-good.img"
"$WORK/mk_qemu_nvme_disk" "$WORK/nvme-bad.img" tamper

# 6a. Boot RESIR-MATHPHYS-QEMU.EFI (PLAT=qemu): Stages 1-3 + Stage 5 MathPhys SASS SHA-256 self-check
mkdir -p "$WORK/esp-qemu/EFI/BOOT"
cp "$STAGE/RESIR-MATHPHYS-QEMU.EFI" "$WORK/esp-qemu/EFI/BOOT/BOOTAA64.EFI"
timeout 120 qemu-system-aarch64 \
  -M virt,gic-version=3,its=on,virtualization=on,iommu=smmuv3 -cpu max -smp 20 -m 4096 \
  -display none -bios "$code" \
  -drive if=none,id=d0,format=raw,file=fat:rw:"$WORK/esp-qemu" \
  -device virtio-blk-device,drive=d0 \
  -drive if=none,id=nv0,format=raw,readonly=on,file="$WORK/nvme-good.img" \
  -device nvme,serial=spk0,drive=nv0 \
  -device edu,dma_mask=0xffffffffff \
  -net none -serial file:"$STAGE/qemu_mp_e2e.log" -monitor none -no-reboot </dev/null >/dev/null 2>&1 || true

tr -d '\r' < "$STAGE/qemu_mp_e2e.log" | grep -E '\[RESIR-MATHPHYS|\[RESIR SASS|EL1_ALIVE|GICV3_|ITS_|SMP_ONLINE|\[SPARK|RESIR_MATHPHYS_QEMU|PANIC' || true
if grep -q 'PANIC' "$STAGE/qemu_mp_e2e.log"; then echo "FAIL: PANIC in RESIR-MATHPHYS-QEMU.EFI" >&2; exit 1; fi
if grep -q '\[SPARK FAIL' "$STAGE/qemu_mp_e2e.log"; then echo "FAIL: stage failure in RESIR-MATHPHYS-QEMU.EFI" >&2; exit 1; fi
grep -q 'EL1_ALIVE current_el=1 mair=0x00000000440004ff' "$STAGE/qemu_mp_e2e.log"
grep -q 'SMP_ONLINE online=20 expected=20 failed=0' "$STAGE/qemu_mp_e2e.log"
grep -q '\[SPARK QEMU\] stage 2 SMMUv3 streams live' "$STAGE/qemu_mp_e2e.log"
grep -q '\[SPARK QEMU\] stage 3 bundle verified' "$STAGE/qemu_mp_e2e.log"
grep -q '\[RESIR SASS\] silicon_kernel_bytes=1024 membar_all_sys=1 sha256=54e126d0852b1ea2ec8659950bf5572fea25c360671e198e99c227e56f1f363e MATCH' "$STAGE/qemu_mp_e2e.log"
grep -q 'RESIR_MATHPHYS_QEMU_E2E_PASS ' "$STAGE/qemu_mp_e2e.log"
echo "PASS qemu_mp_qemu_efi (Stages 1-3 + Stage 5 MathPhys SASS SHA-256 self-check)"

# 6b. Negative control: tampered bundle on NVMe disk must fail closed at Stage 3 code=304
timeout 120 qemu-system-aarch64 \
  -M virt,gic-version=3,its=on,virtualization=on,iommu=smmuv3 -cpu max -smp 20 -m 4096 \
  -display none -bios "$code" \
  -drive if=none,id=d0,format=raw,file=fat:rw:"$WORK/esp-qemu" \
  -device virtio-blk-device,drive=d0 \
  -drive if=none,id=nv0,format=raw,readonly=on,file="$WORK/nvme-bad.img" \
  -device nvme,serial=spk0,drive=nv0 \
  -device edu,dma_mask=0xffffffffff \
  -net none -serial file:"$STAGE/qemu_mp_tamper.log" -monitor none -no-reboot </dev/null >/dev/null 2>&1 || true

if grep -q 'PANIC' "$STAGE/qemu_mp_tamper.log"; then echo "FAIL: PANIC in tamper negative control" >&2; exit 1; fi
grep -q '\[SPARK FAIL stage=3 code=304\]' "$STAGE/qemu_mp_tamper.log"
if grep -q 'RESIR_MATHPHYS_QEMU_E2E_PASS' "$STAGE/qemu_mp_tamper.log"; then echo "FAIL: tampered bundle accepted" >&2; exit 1; fi
echo "PASS qemu_mp_tamper_neg (Stage 3 fail-closed code=304)"

# 6c. Boot production RESIR-MATHPHYS.EFI (PLAT=gb10) directly from 96 MiB GPT+FAT32 USB image
timeout 60 qemu-system-aarch64 \
  -M virt,gic-version=3,its=on,virtualization=on -cpu max -smp 20 -m 4096 \
  -display none -bios "$code" \
  -drive if=none,id=d0,format=raw,readonly=on,file="$STAGE/resir-mathphys-boot.img" \
  -device virtio-blk-device,drive=d0 \
  -net none -serial file:"$STAGE/qemu_mp_prod_usb.log" -monitor none -no-reboot </dev/null >/dev/null 2>&1 || true

if grep -q 'PANIC' "$STAGE/qemu_mp_prod_usb.log"; then echo "FAIL: PANIC in production RESIR-MATHPHYS.EFI" >&2; exit 1; fi
grep -q '\[RESIR-MATHPHYS 1/5\]' "$STAGE/qemu_mp_prod_usb.log"
grep -q 'SMP_ONLINE online=20 expected=20 failed=0' "$STAGE/qemu_mp_prod_usb.log"
grep -q '\[SPARK FAIL stage=2 code=201\]' "$STAGE/qemu_mp_prod_usb.log"
echo "PASS qemu_mp_prod_boot_img (96 MiB GPT+FAT32 USB -> Stage 1 20/20 SMP -> clean fail-closed Stage 2 code=201)"

# 6d. Live DGX Spark disk layout + UEFI GOP test: Microsoft Basic Data (EBD0A0A2) + -device ramfb
"$WORK/mk_qemu_nvme_disk" "$WORK/nvme-basicdata.img" basicdata
timeout 120 qemu-system-aarch64 \
  -M virt,gic-version=3,its=on,virtualization=on,iommu=smmuv3 -cpu max -smp 20 -m 4096 \
  -display none -device ramfb -bios "$code" \
  -drive if=none,id=d0,format=raw,file=fat:rw:"$WORK/esp-qemu" \
  -device virtio-blk-device,drive=d0 \
  -drive if=none,id=nv0,format=raw,readonly=on,file="$WORK/nvme-basicdata.img" \
  -device nvme,serial=spk0,drive=nv0 \
  -device edu,dma_mask=0xffffffffff \
  -net none -serial file:"$STAGE/qemu_mp_basicdata_ramfb.log" -monitor none -no-reboot </dev/null >/dev/null 2>&1 || true

if grep -q 'PANIC' "$STAGE/qemu_mp_basicdata_ramfb.log"; then echo "FAIL: PANIC in basicdata+ramfb test" >&2; exit 1; fi
if grep -q '\[SPARK FAIL' "$STAGE/qemu_mp_basicdata_ramfb.log"; then echo "FAIL: stage failure in basicdata+ramfb test" >&2; exit 1; fi
grep -q '\[SPARK FB\] gop_ok ' "$STAGE/qemu_mp_basicdata_ramfb.log"
grep -q '\[RESIR SASS\] silicon_kernel_bytes=1024 membar_all_sys=1 sha256=54e126d0852b1ea2ec8659950bf5572fea25c360671e198e99c227e56f1f363e MATCH' "$STAGE/qemu_mp_basicdata_ramfb.log"
grep -q 'RESIR_MATHPHYS_QEMU_E2E_PASS ' "$STAGE/qemu_mp_basicdata_ramfb.log"
echo "PASS qemu_mp_basicdata_ramfb (EBD0A0A2 Basic Data GPT + UEFI GOP ramfb + Stage 5 MathPhys SASS PASS)"

echo "=== [7/7] Stage SHA-256 Manifest ==="
(
  cd "$STAGE"
  sha256sum RESIR-MATHPHYS.EFI RESIR-MATHPHYS-QEMU.EFI resir-mathphys-boot.img resir_mp_stage5.sass resir_mp_stage5.hxp1 | tee SHA256SUMS.txt
)
echo "verdict=NOT_RUN qemu_gate=PASS gpu_silicon=NOT_RUN (QEMU-VERIFIED; awaiting physical console cold-boot)"
echo "RESIR_MATHPHYS_EFI_BUILD_AND_QEMU_GATE PASS (QEMU-VERIFIED; gpu_silicon=NOT_RUN)"
