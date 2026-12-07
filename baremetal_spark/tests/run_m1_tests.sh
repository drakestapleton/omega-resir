#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# baremetal_spark/tests/run_m1_tests.sh
# Compiles and runs M1 pure seeded OM-2 unit tests on Spark (pinned omc + clean omega-mv archive).
set -eu

PIN_SPARK_OMC="85b84c6de85083e4d9d2368015c1ddcab3d863aada922be0e63d774dddf23134"
PIN_OMEGA_MV_COMMIT="7516fc55e435ce320c677a55a6b0e39253f0d26d"
TEST_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SPARK_DIR=$(CDPATH= cd -- "$TEST_DIR/.." && pwd)
GB10_OVR="$SPARK_DIR/gb10_silicon"
OMEGA_MV_GIT="${OMEGA_MV_GIT:-$HOME/git/omega-mv.git}"

[ -d "$OMEGA_MV_GIT" ] || { echo "FAIL: omega-mv git repo not found at $OMEGA_MV_GIT" >&2; exit 1; }

WORK=$(mktemp -d "${TMPDIR:-/tmp}/m1-unit-tests.XXXXXX")
trap 'rm -rf "$WORK"' EXIT

OMC="$WORK/omc"
git -C "$OMEGA_MV_GIT" show "$PIN_OMEGA_MV_COMMIT:seed/out/omc" > "$OMC"
chmod 755 "$OMC"
actual_omc_sha=$(sha256sum "$OMC" | awk '{print $1}')
[ "$actual_omc_sha" = "$PIN_SPARK_OMC" ] || { echo "FAIL: omc sha256=$actual_omc_sha" >&2; exit 1; }

CANON="$WORK/omega-mv-clean"
mkdir -p "$CANON"
git -C "$OMEGA_MV_GIT" archive "$PIN_OMEGA_MV_COMMIT" aienux gpu | tar -x -C "$CANON"

# Build & run test_m1_stage4_unit
{
  printf 'om2\n'
  cat \
    "$CANON/gpu/driver/gsp/bm_hal.om" \
    "$CANON/gpu/driver/gsp/profile.om" \
    "$CANON/gpu/driver/gsp/mmio_bm.om" \
    "$CANON/gpu/driver/gsp/rpc.om" \
    "$CANON/gpu/driver/gsp/sysinfo.om" \
    "$GB10_OVR/params.om" \
    "$GB10_OVR/boot.om" \
    "$GB10_OVR/gmmu_bm.om" \
    "$GB10_OVR/mem.om" \
    "$GB10_OVR/chan.om" \
    "$CANON/gpu/driver/chan/complete.om" \
    "$GB10_OVR/rmchan.om" \
    "$TEST_DIR/test_m1_stage4_unit.om"
} | "$OMC" > "$WORK/test_m1_stage4_unit"
chmod 755 "$WORK/test_m1_stage4_unit"
"$WORK/test_m1_stage4_unit"

# Build mk_qemu_nvme_disk and generate test nvme-good.img
{
  printf 'om2\n'
  cat "$CANON/aienux/disk/sha256_bare.om" "$SPARK_DIR/mk_qemu_nvme_disk.om"
} | "$OMC" > "$WORK/mk_qemu_nvme_disk"
chmod 755 "$WORK/mk_qemu_nvme_disk"
"$WORK/mk_qemu_nvme_disk" "$WORK/nvme-good.img"

# Build & run test_m1_seam_unit
{
  printf 'om2\n'
  cat \
    "$CANON/aienux/kernel/hal/iort.om" \
    "$GB10_OVR/bar0_mmio.om" \
    "$GB10_OVR/pcie.om" \
    "$GB10_OVR/smmuv3.om" \
    "$CANON/gpu/driver/gsp/bm_hal.om" \
    "$CANON/gpu/driver/gsp/fw_bm.om" \
    "$CANON/gpu/driver/gsp/rpc.om" \
    "$CANON/gpu/driver/gsp/sysinfo.om" \
    "$GB10_OVR/arena_bm.om" \
    "$TEST_DIR/test_m1_seam_unit.om"
} | "$OMC" > "$WORK/test_m1_seam_unit"
chmod 755 "$WORK/test_m1_seam_unit"
"$WORK/test_m1_seam_unit" "$WORK/nvme-good.img"

echo "PASS M1_UNIT_TESTS (2/2)"
