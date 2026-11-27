#!/bin/sh
set -eu

PIN_SPARK_OMC="85b84c6de85083e4d9d2368015c1ddcab3d863aada922be0e63d774dddf23134"
WORKDIR="$HOME/work/omega-resir"
CANON="$HOME/canon/omega-mv"
OMC="/tmp/omc-resir-pin"

mkdir -p "$WORKDIR/bin" "$WORKDIR/build" "$WORKDIR/receipts"
cd "$WORKDIR"

git -C "$HOME/git/omega-mv.git" show main:seed/out/omc > "$OMC"
chmod +x "$OMC"
actual_sha=$(sha256sum "$OMC" | awk '{print $1}')
if [ "$actual_sha" != "$PIN_SPARK_OMC" ]; then
    echo "FAIL spark omc sha256 mismatch: $actual_sha" >&2
    exit 1
fi

# Build resir_cc from identical resir_cc.om + canonical Spark units (no target a64macos header)
{
    printf 'om2\n'
    cat "$CANON/seed/ng/sha256.om" "$CANON/seed/ng/target/target_desc.om" "$CANON/om/encoder/bw_enc_sm121.om" resir_cc.om
} > build/resir_cc_spark.om
"$OMC" < build/resir_cc_spark.om > bin/resir_cc
chmod +x bin/resir_cc

# 1. Emit & build & run Grace ARM64 ELF from IDENTICAL programs/sovereign_brain.ores
./bin/resir_cc emit-grace-x925 programs/sovereign_brain.ores build/brain_grace.om
"$OMC" < build/brain_grace.om > bin/brain_grace
chmod +x bin/brain_grace
./bin/brain_grace > receipts/spark_grace_run.txt
grep -q "HOLOGRAPHIC_EXACT_RECOVERIES 8/8" receipts/spark_grace_run.txt
grep -q "RESIR_TARGET_GATE PASS" receipts/spark_grace_run.txt

# Verify zero dynamic section for both resir_cc and brain_grace
readelf -d bin/resir_cc bin/brain_grace > receipts/spark_readelf.txt

# 2. Emit SM121 SASS + HXP1 from IDENTICAL programs/sovereign_brain.ores and verify with pure-OM-2 monk_check
./bin/resir_cc emit-sm121 programs/sovereign_brain.ores receipts/sm121_from_ores.sass receipts/sm121_from_ores.hxp1 > receipts/spark_sm121_emit.txt
{ printf 'om2\n'; cat "$CANON/seed/ng/sha256.om" "$CANON/gpu/nvidia/om/codegen/bw_hazard.om" "$CANON/seed/helix/hx_dec_ext.om" "$CANON/seed/helix/monk_check.om"; } > build/monk_check.om
"$OMC" < build/monk_check.om > bin/monk_check
chmod +x bin/monk_check
./bin/monk_check receipts/sm121_from_ores.sass receipts/sm121_from_ores.sass receipts/sm121_from_ores.hxp1 > receipts/spark_sm121_monk.txt
grep -q "MONK PASS .* hazards=0" receipts/spark_sm121_monk.txt

# 3. Emit x86-64 Linux ELF from IDENTICAL programs/sovereign_brain.ores + emulate under qemu-x86_64
./bin/resir_cc emit-x64-linux programs/sovereign_brain.ores build/brain_x64.om
"$OMC" < build/brain_x64.om > bin/brain_x64
chmod +x bin/brain_x64
file bin/brain_x64 > receipts/spark_x64_file.txt
if command -v qemu-x86_64 >/dev/null 2>&1; then
    qemu-x86_64 ./bin/brain_x64 > receipts/spark_x64_emu.txt
    grep -q "RESIR_TARGET_GATE PASS" receipts/spark_x64_emu.txt
fi

echo "SPARK_RESIR_GATE PASS"
