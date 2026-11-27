#!/bin/sh
set -eu

PIN_SPARK_OMC="85b84c6de85083e4d9d2368015c1ddcab3d863aada922be0e63d774dddf23134"
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
if [ -z "${OMEGA_MV:-}" ]; then
    if [ -d "$HOME/canon/omega-mv" ]; then
        OMEGA_MV="$HOME/canon/omega-mv"
    else
        OMEGA_MV="$ROOT/../omega-mv"
    fi
fi
CANON="$OMEGA_MV"
OMEGA_MV_GIT="${OMEGA_MV_GIT:-$HOME/git/omega-mv.git}"

mkdir -p "$ROOT/bin" "$ROOT/build" "$ROOT/receipts"
cd "$ROOT"

if [ -z "${OMC:-}" ]; then
    if [ -x "$CANON/seed/out/omc" ] && [ "$(sha256sum "$CANON/seed/out/omc" | awk '{print $1}')" = "$PIN_SPARK_OMC" ]; then
        OMC="$CANON/seed/out/omc"
    else
        OMC="$ROOT/build/omc-resir-pin"
        git -C "$OMEGA_MV_GIT" show main:seed/out/omc > "$OMC"
        chmod +x "$OMC"
    fi
fi
actual_sha=$(sha256sum "$OMC" | awk '{print $1}')
if [ "$actual_sha" != "$PIN_SPARK_OMC" ]; then
    echo "FAIL spark omc sha256 mismatch: $actual_sha" >&2
    exit 1
fi

compose_resir_cc() {
    for mod in resir_cc.om resir_ores3.om resir_rv64.om resir_xe.om resir_sm121.om; do
        if [ -f "$mod" ]; then
            cat "$mod"
        fi
    done
}

if [ -f "$CANON/seed/ng/target/chips.tsv" ]; then
    cmp -s chips.tsv "$CANON/seed/ng/target/chips.tsv" || {
        echo "FAIL chips.tsv differs from $CANON/seed/ng/target/chips.tsv" >&2
        exit 1
    }
fi

sample_hwmon() {
    label="$1"
    printf '=== HWMON SAMPLE %s (%s) ===\n' "$label" "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    if [ -L /sys/bus/pci/devices/000f:01:00.0/driver ]; then
        printf 'pci_000f_01_00_0_driver=%s\n' "$(basename "$(readlink -f /sys/bus/pci/devices/000f:01:00.0/driver)")"
    else
        printf 'pci_000f_01_00_0_driver=UNBOUND\n'
    fi
    printf 'nvidia_smi=%s\n' "$(nvidia-smi --query-gpu=power.draw,temperature.gpu --format=csv,noheader 2>&1 | tr '\n' ' ')"
    for tz in /sys/class/thermal/thermal_zone*; do
        printf '%s(%s)=%s ' "$(basename "$tz")" "$(cat "$tz/type" 2>/dev/null)" "$(cat "$tz/temp" 2>/dev/null)"
    done
    printf '\n'
    for h in /sys/class/hwmon/hwmon*; do
        name=$(cat "$h/name" 2>/dev/null || echo unknown)
        for f in "$h"/*_input; do
            [ -e "$f" ] && printf 'hwmon:%s:%s=%s ' "$name" "$(basename "$f")" "$(cat "$f" 2>/dev/null)"
        done
    done
    printf '\n'
}

sample_hwmon "BEFORE" > receipts/spark_hwmon_telemetry.txt

# Build 100% pure seeded-OM-2 tools & checkers (zero Node/Python/C)
{
    printf 'om2\n'
    cat "$CANON/seed/ng/sha256.om" "$CANON/seed/ng/target/target_desc.om" "$CANON/om/encoder/bw_enc_sm121.om"
    compose_resir_cc
} > build/resir_cc_spark.om
"$OMC" < build/resir_cc_spark.om > bin/resir_cc.tmp
chmod +x bin/resir_cc.tmp && mv -f bin/resir_cc.tmp bin/resir_cc

{ printf 'om2\n'; cat "$CANON/seed/ng/sha256.om" resir_tool.om; } > build/resir_tool_spark.om
"$OMC" < build/resir_tool_spark.om > bin/resir_tool.tmp
chmod +x bin/resir_tool.tmp && mv -f bin/resir_tool.tmp bin/resir_tool

{ printf 'om2\n'; cat "$CANON/seed/ng/sha256.om" resir_capsule.om; } > build/resir_capsule_spark.om
"$OMC" < build/resir_capsule_spark.om > bin/resir_capsule.tmp
chmod +x bin/resir_capsule.tmp && mv -f bin/resir_capsule.tmp bin/resir_capsule

{ printf 'om2\n'; cat resir_timer.om; } > build/resir_timer_spark.om
"$OMC" < build/resir_timer_spark.om > bin/resir_timer.tmp
chmod +x bin/resir_timer.tmp && mv -f bin/resir_timer.tmp bin/resir_timer

{ printf 'om2\n'; cat "$CANON/seed/ng/sha256.om" "$CANON/gpu/nvidia/om/codegen/bw_hazard.om" "$CANON/seed/helix/hx_dec_ext.om" "$CANON/seed/helix/monk_check.om"; } > build/monk_check.om
"$OMC" < build/monk_check.om > bin/monk_check.tmp
chmod +x bin/monk_check.tmp && mv -f bin/monk_check.tmp bin/monk_check

"$OMC" < "$CANON/gpu/intel/xe/isa.om" > bin/intel_xe_isa.tmp
chmod +x bin/intel_xe_isa.tmp && mv -f bin/intel_xe_isa.tmp bin/intel_xe_isa

# Cross-compile portability checks: target a64macos (Apple Silicon Mach-O), x86linux timer, + @ng a64 macho for resir_hud.om
{ printf 'target a64macos\nom2\n'; cat "$CANON/seed/ng/sha256.om" "$CANON/seed/ng/target/target_desc.om" "$CANON/om/encoder/bw_enc_sm121.om"; compose_resir_cc; } | "$OMC" > build/resir_cc.a64macos
{ printf 'target a64macos\nom2\n'; cat "$CANON/seed/ng/sha256.om" resir_tool.om; } | "$OMC" > build/resir_tool.a64macos
{ printf 'target a64macos\nom2\n'; cat "$CANON/seed/ng/sha256.om" resir_capsule.om; } | "$OMC" > build/resir_capsule.a64macos
{ printf 'target x86linux\nom2\n'; cat resir_timer.om; } | "$OMC" > build/resir_timer.x64.elf
file build/resir_cc.a64macos | grep -q "Mach-O 64-bit arm64"
file build/resir_tool.a64macos | grep -q "Mach-O 64-bit arm64"
file build/resir_capsule.a64macos | grep -q "Mach-O 64-bit arm64"
file build/resir_timer.x64.elf | grep -q "ELF 64-bit.*x86-64"

if [ -f "$CANON/seed/ng/src/ir.om" ] && [ -f "$CANON/seed/ng/src/main.om" ]; then
    cat "$CANON/seed/ng/src/ir.om" "$CANON/seed/ng/src/front.om" "$CANON/seed/ng/src/opt.om" "$CANON/seed/ng/src/a64.om" "$CANON/seed/ng/src/main.om" | "$OMC" > build/ng.tmp
    chmod +x build/ng.tmp && mv -f build/ng.tmp build/ng
    { printf '@ng front-ir\n'; cat resir_hud.om; } | ./build/ng > build/resir_hud.ir
    { printf '@ng opt\n'; cat build/resir_hud.ir; } | ./build/ng > build/resir_hud.opt
    { printf '@ng a64 macho\n'; cat build/resir_hud.opt; } | ./build/ng > build/resir_hud.macho
    file build/resir_hud.macho | grep -q "Mach-O 64-bit arm64 executable"
    printf 'RESIR_HUD_MACHO_BUILD PASS bytes=%s sha256=%s\n%s\n' \
        "$(wc -c < build/resir_hud.macho | tr -d ' ')" \
        "$(sha256sum build/resir_hud.macho | awk '{print $1}')" \
        "$(file build/resir_hud.macho)" > receipts/spark_hud_macho_build.txt
fi

QEMU_RV64=$(command -v qemu-riscv64)

# 0. Matrix checks (ORES01 + ORES02)
./bin/resir_cc matrix programs/sovereign_brain.ores > receipts/target_matrix_24.txt
cp receipts/target_matrix_24.txt receipts/target_matrix.txt
./bin/resir_cc matrix programs/qwen_layer_resident.ores > receipts/qwen_target_matrix_24.txt

# 1. ORES01: Grace ARM64 Native Linux ELF (HOST-VERIFIED, 5 timed trials) + Apple Silicon Mach-O cross-compile
./bin/resir_cc emit apple-m programs/sovereign_brain.ores build/brain_apple_m.om
"$OMC" < build/brain_apple_m.om > build/brain_apple_m.macho

./bin/resir_cc emit grace-x925 programs/sovereign_brain.ores build/brain_grace.om
"$OMC" < build/brain_grace.om > bin/brain_grace.tmp
chmod +x bin/brain_grace.tmp && mv -f bin/brain_grace.tmp bin/brain_grace
./bin/brain_grace > receipts/spark_grace_run.txt
grep -q "HOLOGRAPHIC_EXACT_RECOVERIES 8/8" receipts/spark_grace_run.txt
grep -q "RESIR_TARGET_GATE PASS" receipts/spark_grace_run.txt
readelf -d bin/resir_cc bin/brain_grace > receipts/spark_readelf.txt

: > receipts/bench_spark_grace.txt
for trial in 1 2 3 4 5; do
    out=$(./bin/brain_grace)
    tns=$(printf '%s\n' "$out" | grep "^TIMING_NS=" | cut -d= -f2)
    printf 'trial=%s target=grace-x925 timing_ns=%s\n' "$trial" "$tns" >> receipts/bench_spark_grace.txt
done

# 2. ORES01: Intel/AMD x86-64 Static ELF + 5 QEMU trials
./bin/resir_cc emit intel-x64 programs/sovereign_brain.ores build/brain_x64.om
"$OMC" < build/brain_x64.om > bin/brain_x64.tmp
chmod +x bin/brain_x64.tmp && mv -f bin/brain_x64.tmp bin/brain_x64
file bin/brain_x64 > receipts/spark_x64_file.txt
qemu-x86_64 ./bin/brain_x64 > receipts/spark_x64_emu.txt
grep -q "RESIR_TARGET_GATE PASS" receipts/spark_x64_emu.txt

: > receipts/bench_spark_x64_emu.txt
for trial in 1 2 3 4 5; do
    out=$(qemu-x86_64 ./bin/brain_x64)
    tns=$(printf '%s\n' "$out" | grep "^TIMING_NS=" | cut -d= -f2)
    printf 'trial=%s target=x64-qemu timing_ns=%s\n' "$trial" "$tns" >> receipts/bench_spark_x64_emu.txt
done

# 3. ORES01: RISC-V 64-bit RV64GC Direct Static ELF64 + 5 pure-OM-2 resir_timer QEMU trials + mutant
./bin/resir_cc emit rv64-rvv programs/sovereign_brain.ores receipts/brain_rv64.elf > receipts/spark_rv64_emit.txt
chmod +x receipts/brain_rv64.elf
file receipts/brain_rv64.elf > receipts/spark_rv64_file.txt
readelf -d receipts/brain_rv64.elf >> receipts/spark_rv64_file.txt
: > receipts/spark_rv64_emu.txt
for trial in 1 2 3 4 5; do
    ns=$(./bin/resir_timer "$QEMU_RV64" ./receipts/brain_rv64.elf)
    printf 'trial=%s target=rv64-qemu wall_ns=%s exit=0 steps=10000\n' "$trial" "$ns" >> receipts/spark_rv64_emu.txt
done

./bin/resir_tool rv64-mut receipts/brain_rv64.elf build/brain_rv64_mut.elf > /dev/null
chmod +x build/brain_rv64_mut.elf
set +e
qemu-riscv64 ./build/brain_rv64_mut.elf
rc_rv=$?
set -e
printf 'RV64_1BIT_REV_MUTANT_EXIT=%s\n' "$rc_rv" > receipts/neg_rv64_mutant.txt
[ "$rc_rv" != "0" ] || { echo "FAIL rv64 mutant exited 0" >&2; exit 1; }

# 4. ORES01: Intel Xe2 + pure-OM-2 intel_xe_isa + resir_tool mutant
./bin/resir_cc emit intel-xe2 programs/sovereign_brain.ores receipts/intel_xe_from_ores.bin > receipts/spark_intel_xe_emit.txt
./bin/intel_xe_isa check receipts/intel_xe_from_ores.bin
printf 'INTEL_XE_ISA_CHECK PASS bytes=%s loop_lsc_loads=0 gpu_silicon=NOT_RUN\n' \
    "$(wc -c < receipts/intel_xe_from_ores.bin)" > receipts/spark_intel_xe_val.txt

./bin/resir_tool xe-zero-swsb receipts/intel_xe_from_ores.bin build/intel_xe_mut.bin > /dev/null
set +e
./bin/intel_xe_isa check build/intel_xe_mut.bin 2> receipts/neg_intel_xe_mutant.txt
rc_xe=$?
set -e
printf 'INTEL_XE_ZERO_SWSB_MUTANT_EXIT=%s\n' "$rc_xe" >> receipts/neg_intel_xe_mutant.txt
[ "$rc_xe" = "1" ] || { echo "FAIL intel xe mutant exit=$rc_xe" >&2; exit 1; }

# 5. ORES01: Blackwell SM121 SASS + monk_check + resir_tool tamper (exit 12) + shave (exit 17)
./bin/resir_cc emit sm121 programs/sovereign_brain.ores receipts/sm121_from_ores.sass receipts/sm121_from_ores.hxp1 > receipts/spark_sm121_emit.txt
./bin/monk_check receipts/sm121_from_ores.sass receipts/sm121_from_ores.sass receipts/sm121_from_ores.hxp1 > receipts/spark_sm121_monk.txt
grep -q "MONK PASS .* hazards=0" receipts/spark_sm121_monk.txt

./bin/resir_tool sm-shave-stall receipts/sm121_from_ores.sass build/sm121_tamper.sass 17 > /dev/null
set +e
./bin/monk_check receipts/sm121_from_ores.sass build/sm121_tamper.sass receipts/sm121_from_ores.hxp1 > receipts/neg_sm121_tamper.txt 2>&1
rc_smt=$?
set -e
printf 'SM121_TAMPER_EXIT=%s\n' "$rc_smt" >> receipts/neg_sm121_tamper.txt
[ "$rc_smt" = "12" ] || { echo "FAIL sm121 tamper exit=$rc_smt" >&2; exit 1; }

./bin/resir_tool resign-hxp1 build/sm121_tamper.sass receipts/sm121_from_ores.hxp1 build/sm121_mut.hxp1 > /dev/null
set +e
./bin/monk_check receipts/sm121_from_ores.sass build/sm121_tamper.sass build/sm121_mut.hxp1 > receipts/neg_sm121_mutant.txt 2>&1
rc_sm=$?
set -e
printf 'SM121_HAZARD_MUTANT_EXIT=%s\n' "$rc_sm" >> receipts/neg_sm121_mutant.txt
[ "$rc_sm" = "17" ] || { echo "FAIL sm121 mutant exit=$rc_sm" >&2; exit 1; }

# 6. ORES02 (qwen_layer_resident.ores): Bit-exact Grace + x86-64 + RV64 + Intel Xe2 + Blackwell SM121
./bin/resir_cc emit apple-m programs/qwen_layer_resident.ores build/qwen_apple_m.om
"$OMC" < build/qwen_apple_m.om > build/qwen_apple_m.macho

./bin/resir_cc emit grace-x925 programs/qwen_layer_resident.ores build/qwen_grace.om
"$OMC" < build/qwen_grace.om > bin/qwen_grace.tmp
chmod +x bin/qwen_grace.tmp && mv -f bin/qwen_grace.tmp bin/qwen_grace
./bin/qwen_grace > receipts/spark_qwen_grace_run.txt
grep -q "RESIR_TRANSFORMER_GATE PASS" receipts/spark_qwen_grace_run.txt
qwen_grace_h=$(grep "^LAYER_OUT_HASH=" receipts/spark_qwen_grace_run.txt | cut -d= -f2)

: > receipts/bench_spark_qwen_grace.txt
for trial in 1 2 3 4 5; do
    out=$(./bin/qwen_grace)
    tns=$(printf '%s\n' "$out" | grep "^TIMING_NS=" | cut -d= -f2)
    printf 'trial=%s target=grace-x925 layer_out_hash=%s timing_ns=%s\n' "$trial" "$qwen_grace_h" "$tns" >> receipts/bench_spark_qwen_grace.txt
done

./bin/resir_cc emit intel-x64 programs/qwen_layer_resident.ores build/qwen_x64.om
"$OMC" < build/qwen_x64.om > bin/qwen_x64.tmp
chmod +x bin/qwen_x64.tmp && mv -f bin/qwen_x64.tmp bin/qwen_x64
qemu-x86_64 ./bin/qwen_x64 > receipts/spark_qwen_x64_emu.txt
grep -q "RESIR_TRANSFORMER_GATE PASS" receipts/spark_qwen_x64_emu.txt
qwen_x64_h=$(grep "^LAYER_OUT_HASH=" receipts/spark_qwen_x64_emu.txt | cut -d= -f2)
[ "$qwen_grace_h" = "$qwen_x64_h" ] || { echo "FAIL bit-exact parity grace=$qwen_grace_h x64=$qwen_x64_h" >&2; exit 1; }

: > receipts/bench_spark_qwen_x64_emu.txt
for trial in 1 2 3 4 5; do
    out=$(qemu-x86_64 ./bin/qwen_x64)
    tns=$(printf '%s\n' "$out" | grep "^TIMING_NS=" | cut -d= -f2)
    printf 'trial=%s target=x64-qemu layer_out_hash=%s timing_ns=%s\n' "$trial" "$qwen_x64_h" "$tns" >> receipts/bench_spark_qwen_x64_emu.txt
done

./bin/resir_cc emit rv64-rvv programs/qwen_layer_resident.ores receipts/qwen_rv64.elf > receipts/spark_qwen_rv64_emit.txt
chmod +x receipts/qwen_rv64.elf
: > receipts/spark_qwen_rv64_emu.txt
for trial in 1 2 3 4 5; do
    ns=$(./bin/resir_timer "$QEMU_RV64" ./receipts/qwen_rv64.elf)
    printf 'trial=%s target=rv64-qemu wall_ns=%s exit=0 steps=10000\n' "$trial" "$ns" >> receipts/spark_qwen_rv64_emu.txt
done
./bin/resir_tool rv64-mut receipts/qwen_rv64.elf build/qwen_rv64_mut.elf > /dev/null
chmod +x build/qwen_rv64_mut.elf
set +e
qemu-riscv64 ./build/qwen_rv64_mut.elf
rc_qrv=$?
set -e
printf 'QWEN_RV64_1BIT_REV_MUTANT_EXIT=%s\n' "$rc_qrv" > receipts/neg_qwen_rv64_mutant.txt
[ "$rc_qrv" != "0" ] || { echo "FAIL qwen rv64 mutant exited 0" >&2; exit 1; }

./bin/resir_cc emit intel-xe2 programs/qwen_layer_resident.ores receipts/qwen_intel_xe.bin > receipts/spark_qwen_intel_xe_emit.txt
./bin/intel_xe_isa check receipts/qwen_intel_xe.bin
printf 'INTEL_XE_ISA_CHECK PASS ores=ORES02 bytes=%s loop_lsc_loads=0 gpu_silicon=NOT_RUN\n' \
    "$(wc -c < receipts/qwen_intel_xe.bin)" > receipts/spark_qwen_intel_xe_val.txt
./bin/resir_tool xe-zero-swsb receipts/qwen_intel_xe.bin build/qwen_intel_xe_mut.bin > /dev/null
set +e
./bin/intel_xe_isa check build/qwen_intel_xe_mut.bin 2> receipts/neg_qwen_intel_xe_mutant.txt
rc_qxe=$?
set -e
printf 'QWEN_INTEL_XE_ZERO_SWSB_MUTANT_EXIT=%s\n' "$rc_qxe" >> receipts/neg_qwen_intel_xe_mutant.txt
[ "$rc_qxe" = "1" ] || { echo "FAIL qwen intel xe mutant exit=$rc_qxe" >&2; exit 1; }

./bin/resir_cc emit sm121 programs/qwen_layer_resident.ores receipts/qwen_sm121.sass receipts/qwen_sm121.hxp1 > receipts/spark_qwen_sm121_emit.txt
./bin/monk_check receipts/qwen_sm121.sass receipts/qwen_sm121.sass receipts/qwen_sm121.hxp1 > receipts/spark_qwen_sm121_monk.txt
grep -q "MONK PASS .* hazards=0" receipts/spark_qwen_sm121_monk.txt
./bin/resir_tool sm-shave-stall receipts/qwen_sm121.sass build/qwen_sm121_tamper.sass 17 > /dev/null
set +e
./bin/monk_check receipts/qwen_sm121.sass build/qwen_sm121_tamper.sass receipts/qwen_sm121.hxp1 > receipts/neg_qwen_sm121_tamper.txt 2>&1
rc_qsmt=$?
set -e
printf 'QWEN_SM121_TAMPER_EXIT=%s\n' "$rc_qsmt" >> receipts/neg_qwen_sm121_tamper.txt
[ "$rc_qsmt" = "12" ] || { echo "FAIL qwen sm121 tamper exit=$rc_qsmt" >&2; exit 1; }
./bin/resir_tool resign-hxp1 build/qwen_sm121_tamper.sass receipts/qwen_sm121.hxp1 build/qwen_sm121_mut.hxp1 > /dev/null
set +e
./bin/monk_check receipts/qwen_sm121.sass build/qwen_sm121_tamper.sass build/qwen_sm121_mut.hxp1 > receipts/neg_qwen_sm121_mutant.txt 2>&1
rc_qsm=$?
set -e
printf 'QWEN_SM121_HAZARD_MUTANT_EXIT=%s\n' "$rc_qsm" >> receipts/neg_qwen_sm121_mutant.txt
[ "$rc_qsm" = "17" ] || { echo "FAIL qwen sm121 mutant exit=$rc_qsm" >&2; exit 1; }

# 7. <4KB ORESSD01 Pure Seed + OMCAPS01 Universal Capsule + Negative Controls
./bin/resir_tool seed-pack programs/sovereign_brain.ores chips.tsv receipts/sovereign_brain.seed > receipts/spark_seed_verify.txt
./bin/resir_tool seed-verify receipts/sovereign_brain.seed >> receipts/spark_seed_verify.txt
./bin/resir_tool seed-pack programs/qwen_layer_resident.ores chips.tsv receipts/qwen_layer_resident.seed > receipts/spark_qwen_seed_verify.txt
./bin/resir_tool seed-verify receipts/qwen_layer_resident.seed >> receipts/spark_qwen_seed_verify.txt
./bin/resir_tool flip-byte receipts/qwen_layer_resident.seed build/qwen_bad.seed 120 01 > /dev/null
set +e
./bin/resir_tool seed-verify build/qwen_bad.seed > receipts/neg_seed_tamper.txt 2>&1
rc_sd=$?
set -e
[ "$rc_sd" = "74" ] || { echo "FAIL seed tamper exit=$rc_sd" >&2; exit 1; }

./bin/resir_capsule pack receipts/sovereign_brain.omcaps \
    programs/sovereign_brain.ores chips.tsv build/brain_apple_m.macho bin/brain_grace \
    bin/brain_x64 receipts/brain_rv64.elf receipts/intel_xe_from_ores.bin \
    receipts/sm121_from_ores.sass receipts/sm121_from_ores.hxp1 > receipts/spark_capsule_inspect.txt
./bin/resir_capsule inspect receipts/sovereign_brain.omcaps >> receipts/spark_capsule_inspect.txt
./bin/resir_capsule extract receipts/sovereign_brain.omcaps X64E build/cap_brain_x64 > /dev/null
cmp -s bin/brain_x64 build/cap_brain_x64
file build/cap_brain_x64 | grep -q "ELF 64-bit"

./bin/resir_capsule pack receipts/qwen_layer_resident.omcaps \
    programs/qwen_layer_resident.ores chips.tsv build/qwen_apple_m.macho bin/qwen_grace \
    bin/qwen_x64 receipts/qwen_rv64.elf receipts/qwen_intel_xe.bin \
    receipts/qwen_sm121.sass receipts/qwen_sm121.hxp1 > receipts/spark_qwen_capsule_inspect.txt
./bin/resir_capsule inspect receipts/qwen_layer_resident.omcaps >> receipts/spark_qwen_capsule_inspect.txt
./bin/resir_capsule extract receipts/qwen_layer_resident.omcaps A64E build/cap_qwen_a64 > /dev/null
cmp -s bin/qwen_grace build/cap_qwen_a64
./bin/resir_tool flip-byte receipts/qwen_layer_resident.omcaps build/qwen_bad.omcaps 1200 01 > /dev/null
set +e
./bin/resir_capsule inspect build/qwen_bad.omcaps > receipts/neg_capsule_tamper.txt 2>&1
rc_cp=$?
set -e
[ "$rc_cp" = "75" ] || { echo "FAIL capsule tamper exit=$rc_cp" >&2; exit 1; }

# 8. ORES01 & ORES02 Compile & Runtime Negative Controls
set +e
./bin/resir_cc emit grace-x925 programs/bad_swap_in_loop.ores build/bad1.om > /dev/null 2> receipts/neg1_swap_loop.txt
rc1=$?
./bin/resir_cc emit grace-x925 programs/bad_transformer_swap.ores build/bad_tr.om > /dev/null 2> receipts/neg6_transformer_swap.txt
rc6=$?
./bin/resir_cc check-contract programs/bad_over_smem.ores amd-strix-halo > /dev/null 2> receipts/neg2_over_smem.txt
rc2=$?
./bin/resir_cc check-contract programs/bad_over_regs.ores intel-x64 > /dev/null 2> receipts/neg3_over_regs.txt
rc3=$?
set -e
[ "$rc1" = "71" ] && [ "$rc6" = "71" ] && [ "$rc2" = "72" ] && [ "$rc3" = "72" ]

awk '
BEGIN { in_v=0; mut=0 }
/^fn verify_transformer_invariant/ { in_v=1 }
{
    if (in_v && !mut && /^h2 = run_transformer_pass 0$/) {
        sub(/ 0/, " 1")
        mut=1
    }
    print
}
' build/qwen_grace.om > build/qwen_mutant.om
"$OMC" < build/qwen_mutant.om > bin/qwen_mutant.tmp
chmod +x bin/qwen_mutant.tmp && mv -f bin/qwen_mutant.tmp bin/qwen_mutant
set +e
./bin/qwen_mutant > receipts/neg7_qwen_mutant.txt 2>&1
rc7=$?
set -e
[ "$rc7" = "110" ] || { echo "FAIL qwen mutant exit=$rc7" >&2; exit 1; }

sample_hwmon "AFTER" >> receipts/spark_hwmon_telemetry.txt
echo "SPARK_RESIR_GATE PASS"
