#!/bin/sh
set -eu

PIN_SPARK_OMC="6ac2b1e7bd9b37f8800a0199960f9cb8170707d9fc58f51f3f00125a2d070173"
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
    cat resir_cc.om
    if [ -f resir_ores3.om ]; then
        cat resir_ores3.om
    fi
    if [ -f resir_ores4.om ]; then
        cat resir_ores4.om
    fi
    if [ -f resir_portable.om ]; then
        cat resir_portable.om
    fi
    if [ -f resir_rv64.om ] && [ -f resir_xe.om ] && [ -f resir_sm121.om ]; then
        cat resir_rv64.om resir_xe.om resir_sm121.om
    elif [ -f resir_bk_legacy.om ]; then
        cat resir_bk_legacy.om
    fi
    if [ -f resir_gfx942.om ]; then
        cat resir_gfx942.om
    fi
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

# Optional modular pure-OM-2 tools (Track B5 / Pillars 1, 2, 4, 5)
if [ -f resir_omtn.om ]; then
    { printf 'om2\n'; cat "$CANON/seed/ng/sha256.om" resir_omtn.om; } | "$OMC" > bin/resir_omtn.tmp
    chmod +x bin/resir_omtn.tmp && mv -f bin/resir_omtn.tmp bin/resir_omtn
    { printf 'target a64macos\nom2\n'; cat "$CANON/seed/ng/sha256.om" resir_omtn.om; } | "$OMC" > build/resir_omtn.a64macos
    { printf 'target x86linux\nom2\n'; cat "$CANON/seed/ng/sha256.om" resir_omtn.om; } | "$OMC" > build/resir_omtn.x64.elf
    file build/resir_omtn.a64macos | grep -q "Mach-O 64-bit arm64"
    file build/resir_omtn.x64.elf | grep -q "ELF 64-bit.*x86-64"
fi
if [ -f resir_run_linux.om ]; then
    { printf 'om2\n'; cat "$CANON/seed/ng/sha256.om" resir_run_linux.om; } | "$OMC" > bin/resir_run_linux.tmp
    chmod +x bin/resir_run_linux.tmp && mv -f bin/resir_run_linux.tmp bin/resir_run_linux
    { printf 'target x86linux\nom2\n'; cat "$CANON/seed/ng/sha256.om" resir_run_linux.om; } | "$OMC" > build/resir_run_linux.x64.elf
    file build/resir_run_linux.x64.elf | grep -q "ELF 64-bit.*x86-64"
fi
if [ -f resir_memo.om ]; then
    { printf 'om2\n'; cat "$CANON/seed/ng/sha256.om" resir_memo.om; } | "$OMC" > bin/resir_memo.tmp
    chmod +x bin/resir_memo.tmp && mv -f bin/resir_memo.tmp bin/resir_memo
    { printf 'target a64macos\nom2\n'; cat "$CANON/seed/ng/sha256.om" resir_memo.om; } | "$OMC" > build/resir_memo.a64macos
    file build/resir_memo.a64macos | grep -q "Mach-O 64-bit arm64"
fi
if [ -f resir_live.om ]; then
    { printf 'om2\n'; cat "$CANON/seed/ng/sha256.om" resir_live.om; } | "$OMC" > bin/resir_live.tmp
    chmod +x bin/resir_live.tmp && mv -f bin/resir_live.tmp bin/resir_live
    { printf 'target a64macos\nom2\n'; cat "$CANON/seed/ng/sha256.om" resir_live.om; } | "$OMC" > build/resir_live.a64macos
    file build/resir_live.a64macos | grep -q "Mach-O 64-bit arm64"
fi
if [ -f resir_timetravel.om ]; then
    { printf 'om2\n'; cat "$CANON/seed/ng/sha256.om" resir_timetravel.om; } | "$OMC" > bin/resir_timetravel.tmp
    chmod +x bin/resir_timetravel.tmp && mv -f bin/resir_timetravel.tmp bin/resir_timetravel
    { printf 'target a64macos\nom2\n'; cat "$CANON/seed/ng/sha256.om" resir_timetravel.om; } | "$OMC" > build/resir_timetravel.a64macos
    { printf 'target x86linux\nom2\n'; cat "$CANON/seed/ng/sha256.om" resir_timetravel.om; } | "$OMC" > build/resir_timetravel.x64.elf
    chmod +x build/resir_timetravel.x64.elf
    file build/resir_timetravel.a64macos | grep -q "Mach-O 64-bit arm64"
    file build/resir_timetravel.x64.elf | grep -q "ELF 64-bit.*x86-64"
fi
if [ -f resir_qr.om ]; then
    { printf 'om2\n'; cat "$CANON/seed/ng/sha256.om" resir_qr.om; } > build/resir_qr_spark.om
    "$OMC" < build/resir_qr_spark.om > bin/resir_qr.tmp
    chmod +x bin/resir_qr.tmp && mv -f bin/resir_qr.tmp bin/resir_qr
    { printf 'target a64macos\nom2\n'; cat "$CANON/seed/ng/sha256.om" resir_qr.om; } | "$OMC" > build/resir_qr.a64macos
    { printf 'target x86linux\nom2\n'; cat "$CANON/seed/ng/sha256.om" resir_qr.om; } | "$OMC" > build/resir_qr.x64.elf
fi
if [ -f resir_bot.om ]; then
    { printf 'om2\n'; cat "$CANON/seed/ng/sha256.om" resir_bot.om; } | "$OMC" > bin/resir_bot.tmp
    chmod +x bin/resir_bot.tmp && mv -f bin/resir_bot.tmp bin/resir_bot
    { printf 'target a64macos\nom2\n'; cat "$CANON/seed/ng/sha256.om" resir_bot.om; } | "$OMC" > build/resir_bot.a64macos
    { printf 'target x86linux\nom2\n'; cat "$CANON/seed/ng/sha256.om" resir_bot.om; } | "$OMC" > build/resir_bot.x64.elf
    chmod +x build/resir_bot.x64.elf
    file build/resir_bot.a64macos | grep -q "Mach-O 64-bit arm64"
    file build/resir_bot.x64.elf | grep -q "ELF 64-bit.*x86-64"
fi
if [ -f resir_bot_linux.om ]; then
    { printf 'om2\n'; cat "$CANON/seed/ng/sha256.om" resir_bot_linux.om; } | "$OMC" > bin/resir_bot_linux.tmp
    chmod +x bin/resir_bot_linux.tmp && mv -f bin/resir_bot_linux.tmp bin/resir_bot_linux
    { printf 'target x86linux\nom2\n'; cat "$CANON/seed/ng/sha256.om" resir_bot_linux.om; } | "$OMC" > build/resir_bot_linux.x64.elf
    file build/resir_bot_linux.x64.elf | grep -q "ELF 64-bit.*x86-64"
fi

# 0.1 Autonomous Droid Gate (runs BEFORE benchmarks overwrite live telemetry/timing receipts)
if [ -x ./bin/resir_bot ] && [ -x ./bin/resir_bot_linux ]; then
    rm -rf /tmp/spark_resir_bot_st /tmp/spark_resir_bot_x64_st /tmp/spark_resir_bot_linux_st
    mkdir -p /tmp/spark_resir_bot_st/programs /tmp/spark_resir_bot_st/receipts \
             /tmp/spark_resir_bot_x64_st/programs /tmp/spark_resir_bot_x64_st/receipts \
             /tmp/spark_resir_bot_linux_st/programs /tmp/spark_resir_bot_linux_st/receipts
    ./bin/resir_bot selftest /tmp/spark_resir_bot_st | grep -q "RESIR_DROID_SELFTEST PASS"
    qemu-x86_64 ./build/resir_bot.x64.elf selftest /tmp/spark_resir_bot_x64_st | grep -q "RESIR_DROID_SELFTEST PASS"
    ./bin/resir_bot_linux selftest /tmp/spark_resir_bot_linux_st ./bin/resir_bot | grep -q "RESIR_DROID_LINUX_SELFTEST PASS"
    set +e
    ./bin/resir_bot check-cap ../omega-mv/omc read > /dev/null 2>&1
    rc_sbc=$?
    ./bin/resir_bot check-cap evil.py write > /dev/null 2>&1
    rc_sbp=$?
    printf 'gpu_silicon=PASS\n' > build/bad_honesty.txt
    ./bin/resir_bot check-honesty build/bad_honesty.txt > /dev/null 2>&1
    rc_sbh=$?
    ./bin/resir_bot_linux run-cmd /bin/sh -c true > /dev/null 2>&1
    rc_slx=$?
    set -e
    [ "$rc_sbc" = "72" ] && [ "$rc_sbp" = "73" ] && [ "$rc_sbh" = "79" ] && [ "$rc_slx" = "72" ] || { echo "FAIL spark resir_bot neg controls $rc_sbc/$rc_sbp/$rc_sbh/$rc_slx" >&2; exit 1; }
    ./bin/resir_bot_linux scan . build/spark_resir_inv.txt | grep -q "OMBT01_SCAN "
    ./bin/resir_bot audit . build/spark_resir_inv.txt > build/spark_droid_audit.txt || true
    grep -q "forbidden=0 honesty_bad=0" build/spark_droid_audit.txt
    echo "PASS spark_resir_bot_and_linux_droid_gate"
fi

sample_hwmon "BEFORE" > receipts/spark_hwmon_telemetry.txt

if [ -x "$CANON/seed/out/ng" ]; then
    cp "$CANON/seed/out/ng" build/ng
elif [ -f "$CANON/seed/ng/ng.units" ]; then
    (cd "$CANON" && cat $(awk '{print $2}' seed/ng/ng.units)) | "$OMC" > build/ng.tmp
    chmod +x build/ng.tmp && mv -f build/ng.tmp build/ng
elif [ -f "$CANON/seed/ng/src/ir.om" ] && [ -f "$CANON/seed/ng/src/main.om" ]; then
    cat "$CANON/seed/ng/src/ir.om" "$CANON/seed/ng/src/front.om" "$CANON/seed/ng/src/opt.om" "$CANON/seed/ng/src/a64.om" "$CANON/seed/ng/src/main.om" | "$OMC" > build/ng.tmp
    chmod +x build/ng.tmp && mv -f build/ng.tmp build/ng
fi
if [ -x build/ng ]; then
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
if [ -f resir_rv64.om ]; then
    qemu-riscv64 ./receipts/qwen_rv64.elf > receipts/spark_qwen_rv64_run.txt
    grep -q "RESIR_TRANSFORMER_GATE PASS" receipts/spark_qwen_rv64_run.txt
    qwen_rv64_h=$(grep "^LAYER_OUT_HASH=" receipts/spark_qwen_rv64_run.txt | cut -d= -f2)
    [ "$qwen_grace_h" = "$qwen_rv64_h" ] || { echo "FAIL 3-way bit-exact parity grace=$qwen_grace_h rv64=$qwen_rv64_h" >&2; exit 1; }
fi
: > receipts/spark_qwen_rv64_emu.txt
for trial in 1 2 3 4 5; do
    ns=$(./bin/resir_timer "$QEMU_RV64" ./receipts/qwen_rv64.elf | tail -n 1)
    printf 'trial=%s target=rv64-qemu wall_ns=%s exit=0 steps=10000\n' "$trial" "$ns" >> receipts/spark_qwen_rv64_emu.txt
done
./bin/resir_tool rv64-mut receipts/qwen_rv64.elf build/qwen_rv64_mut.elf > /dev/null
chmod +x build/qwen_rv64_mut.elf
set +e
qemu-riscv64 ./build/qwen_rv64_mut.elf > /dev/null 2>&1
rc_qrv=$?
set -e
printf 'QWEN_RV64_1BIT_REV_MUTANT_EXIT=%s\n' "$rc_qrv" > receipts/neg_qwen_rv64_mutant.txt
[ "$rc_qrv" != "0" ] || { echo "FAIL qwen rv64 mutant exited 0" >&2; exit 1; }
if [ -f resir_rv64.om ]; then
    [ "$rc_qrv" = "110" ] || { echo "FAIL full RV64 mutant expected exit=110 got=$rc_qrv" >&2; exit 1; }
fi

./bin/resir_cc emit intel-xe2 programs/qwen_layer_resident.ores receipts/qwen_intel_xe.bin > receipts/spark_qwen_intel_xe_emit.txt
./bin/intel_xe_isa check receipts/qwen_intel_xe.bin
if [ -f resir_xe.om ]; then
    ./bin/resir_cc emit intel-xe3-ptl programs/qwen_layer_resident.ores build/qwen_intel_xe3.bin > /dev/null
    ./bin/intel_xe_isa check build/qwen_intel_xe3.bin
fi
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
if [ -f resir_sm121.om ]; then
    for smt in apu-gb10 spark-ring rtx5090; do
        ./bin/resir_cc emit "$smt" programs/qwen_layer_resident.ores "build/qwen_${smt}.sass" "build/qwen_${smt}.hxp1" > /dev/null
        ./bin/monk_check "build/qwen_${smt}.sass" "build/qwen_${smt}.sass" "build/qwen_${smt}.hxp1" | grep -q "MONK PASS .* hazards=0"
    done
fi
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

# 9. Track B3 + B4 + Pillar 3 + OM-3 Aegis (ORES03 + OMWT01)
if [ -f resir_ores3.om ]; then
    ./bin/resir_cc physics programs/auto_tiled_transformer.ores sm121 > receipts/spark_ores03_contract.txt
    grep -q "tiled=1" receipts/spark_ores03_contract.txt
    ./bin/resir_cc physics programs/auto_tiled_transformer.ores amd-strix-halo >> receipts/spark_ores03_contract.txt
    set +e
    ./bin/resir_cc physics programs/auto_tiled_transformer.ores spirv-vulkan > /dev/null 2>&1
    rc_sv=$?
    ./bin/resir_cc check-contract programs/bad_underreported_smem.ores sm121 > /dev/null 2>&1
    rc_us=$?
    ./bin/resir_cc check-contract programs/bad_aegis_overlap.ores sm121 > /dev/null 2>&1
    rc_ao=$?
    ./bin/resir_cc check-contract programs/bad_aegis_bounds.ores sm121 > /dev/null 2>&1
    rc_ab=$?
    ./bin/resir_cc check-contract programs/bad_aegis_raw_ptr.ores sm121 > /dev/null 2>&1
    rc_ar=$?
    set -e
    [ "$rc_sv" = "72" ] && [ "$rc_us" = "72" ] || { echo "FAIL B3 physics neg sv=$rc_sv us=$rc_us" >&2; exit 1; }
    [ "$rc_ao" = "77" ] && [ "$rc_ab" = "77" ] && [ "$rc_ar" = "77" ] || { echo "FAIL Aegis neg ao=$rc_ao ab=$rc_ab ar=$rc_ar" >&2; exit 1; }

    # Pillar 3 SI2 Pareto Physics Realization Solver
    ./bin/resir_cc solve-physics programs/ores3_pareto_edge.ores sm121 >> receipts/spark_ores03_contract.txt
    grep -q "PARETO_SELECTED quant=TERNARY" receipts/spark_ores03_contract.txt
    ./bin/resir_cc solve-physics programs/ores3_pareto_edge.ores grace-x925 >> receipts/spark_ores03_contract.txt
    grep -q "PARETO_SELECTED quant=BF16" receipts/spark_ores03_contract.txt
    ./bin/resir_cc emit-weights programs/ores3_pareto_edge.ores build/pareto_edge.omwt grace-x925 > /dev/null
    ./bin/resir_cc emit grace-x925 programs/ores3_pareto_edge.ores build/pareto_edge.om > /dev/null
    "$OMC" < build/pareto_edge.om > bin/pareto_edge.tmp
    chmod +x bin/pareto_edge.tmp && mv -f bin/pareto_edge.tmp bin/pareto_edge
    ./bin/pareto_edge build/pareto_edge.omwt | grep -q "RESIR_ORES03_GATE PASS"
    set +e
    ./bin/resir_cc solve-physics programs/bad_impossible_physics.ores sm121 > /dev/null 2>&1
    rc_ip1=$?
    ./bin/resir_cc check-contract programs/bad_impossible_physics.ores sm121 > /dev/null 2>&1
    rc_ip2=$?
    ./bin/resir_cc emit grace-x925 programs/bad_impossible_physics.ores build/bad_ip.om > /dev/null 2>&1
    rc_ip3=$?
    set -e
    [ "$rc_ip1" = "72" ] && [ "$rc_ip2" = "72" ] && [ "$rc_ip3" = "72" ] || { echo "FAIL Pillar 3 impossible physics $rc_ip1/$rc_ip2/$rc_ip3" >&2; exit 1; }

    # Track B4 ORES03 + OMWT01 across W4, TERNARY (OMX), NVFP4, BIT1 + Grace/x86-64 parity
    for mode in w4 ternary nvfp4 bit1; do
        prog="programs/omega_ores3_${mode}.ores"
        ./bin/resir_cc emit-weights "$prog" "build/ores3_${mode}.omwt" > /dev/null
        ./bin/resir_cc verify-weights "build/ores3_${mode}.omwt" > /dev/null
        ./bin/resir_cc emit apple-m "$prog" "build/ores3_${mode}_mac.om" > /dev/null
        "$OMC" < "build/ores3_${mode}_mac.om" > "build/ores3_${mode}.macho"
        file "build/ores3_${mode}.macho" | grep -q "Mach-O 64-bit arm64"
        ./bin/resir_cc emit grace-x925 "$prog" "build/ores3_${mode}_grace.om" > /dev/null
        "$OMC" < "build/ores3_${mode}_grace.om" > "bin/ores3_${mode}_grace.tmp"
        chmod +x "bin/ores3_${mode}_grace.tmp" && mv -f "bin/ores3_${mode}_grace.tmp" "bin/ores3_${mode}_grace"
        "./bin/ores3_${mode}_grace" "build/ores3_${mode}.omwt" > "build/ores3_${mode}_grace.out"
        grep -q "RESIR_ORES03_GATE PASS" "build/ores3_${mode}_grace.out"
        ./bin/resir_cc emit intel-x64 "$prog" "build/ores3_${mode}_x64.om" > /dev/null
        "$OMC" < "build/ores3_${mode}_x64.om" > "bin/ores3_${mode}_x64.tmp"
        chmod +x "bin/ores3_${mode}_x64.tmp" && mv -f "bin/ores3_${mode}_x64.tmp" "bin/ores3_${mode}_x64"
        qemu-x86_64 "./bin/ores3_${mode}_x64" "build/ores3_${mode}.omwt" > "build/ores3_${mode}_x64.out"
        grep -q "RESIR_ORES03_GATE PASS" "build/ores3_${mode}_x64.out"
        g_tsh=$(grep "^TOKEN_SEQ_HASH=" "build/ores3_${mode}_grace.out" | cut -d= -f2)
        x_tsh=$(grep "^TOKEN_SEQ_HASH=" "build/ores3_${mode}_x64.out" | cut -d= -f2)
        g_lsh=$(grep "^LOGIT_STATE_HASH=" "build/ores3_${mode}_grace.out" | cut -d= -f2)
        x_lsh=$(grep "^LOGIT_STATE_HASH=" "build/ores3_${mode}_x64.out" | cut -d= -f2)
        [ "$g_tsh" = "$x_tsh" ] && [ "$g_lsh" = "$x_lsh" ] || { echo "FAIL ORES03 parity mode=$mode" >&2; exit 1; }
    done
    cp build/ores3_ternary_grace.out receipts/spark_ores03_run.txt

    # ORES03 GPU static verification (gpu_silicon=NOT_RUN)
    ./bin/resir_cc emit intel-xe2 programs/omega_ores3_w4.ores build/ores3_xe.bin > /dev/null
    ./bin/intel_xe_isa check build/ores3_xe.bin
    ./bin/resir_cc emit sm121 programs/omega_ores3_w4.ores build/ores3_sm121.sass build/ores3_sm121.hxp1 > /dev/null
    ./bin/monk_check build/ores3_sm121.sass build/ores3_sm121.sass build/ores3_sm121.hxp1 | grep -q "MONK PASS .* hazards=0"

    # OMWT01 tamper (exit 76 offline & runtime) + ORES03 invariant mutant (exit 110)
    ./bin/resir_tool flip-byte build/ores3_w4.omwt build/ores3_w4_bad.omwt 64 01 > /dev/null
    set +e
    ./bin/resir_cc verify-weights build/ores3_w4_bad.omwt > /dev/null 2>&1
    rc_wt1=$?
    ./bin/ores3_w4_grace build/ores3_w4_bad.omwt > /dev/null 2>&1
    rc_wt2=$?
    set -e
    [ "$rc_wt1" = "76" ] && [ "$rc_wt2" = "76" ] || { echo "FAIL OMWT tamper $rc_wt1/$rc_wt2" >&2; exit 1; }
    awk '
    BEGIN { in_v=0; mut=0 }
    /^fn verify_ores3_invariant/ { in_v=1 }
    {
        if (in_v && !mut && /^lh2 = run_autoregressive n_pr 0$/) {
            sub(/ 0$/, " 1")
            mut=1
        }
        print
    }
    ' build/ores3_w4_grace.om > build/ores3_mutant.om
    "$OMC" < build/ores3_mutant.om > bin/ores3_mutant.tmp
    chmod +x bin/ores3_mutant.tmp && mv -f bin/ores3_mutant.tmp bin/ores3_mutant
    set +e
    ./bin/ores3_mutant build/ores3_w4.omwt > /dev/null 2>&1
    rc_o3m=$?
    set -e
    [ "$rc_o3m" = "110" ] || { echo "FAIL ORES03 mutant exit=$rc_o3m" >&2; exit 1; }
fi

# 10. Track B5 + Pillar 5 (OMTN01 Transport, OMCAPS01 v2 Runner, Zero-Trust Mesh)
if [ -x ./bin/resir_omtn ]; then
    ./bin/resir_omtn selftest > receipts/omtn01_selftest.txt
    grep -q "OMTN01_SELFTEST PASS" receipts/omtn01_selftest.txt
    OMTN_KEY="0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
    ./bin/resir_omtn seal "$OMTN_KEY" seed 1 1 receipts/qwen_layer_resident.seed build/qwen.omtn > /dev/null
    ./bin/resir_omtn open "$OMTN_KEY" 1 1 build/qwen.omtn build/qwen_unsealed.seed > /dev/null
    cmp -s receipts/qwen_layer_resident.seed build/qwen_unsealed.seed
    ./bin/resir_tool flip-byte build/qwen.omtn build/qwen_bad.omtn 60 01 > /dev/null
    rm -f build/qwen_tamper_out.seed build/qwen_replay_out.seed
    set +e
    ./bin/resir_omtn open "$OMTN_KEY" 1 1 build/qwen_bad.omtn build/qwen_tamper_out.seed > /dev/null 2>&1
    rc_ot=$?
    ./bin/resir_omtn open "$OMTN_KEY" 1 2 build/qwen.omtn build/qwen_replay_out.seed > /dev/null 2>&1
    rc_or=$?
    set -e
    [ "$rc_ot" = "77" ] && [ ! -e build/qwen_tamper_out.seed ] || { echo "FAIL OMTN tamper rc=$rc_ot" >&2; exit 1; }
    [ "$rc_or" = "77" ] && [ ! -e build/qwen_replay_out.seed ] || { echo "FAIL OMTN replay rc=$rc_or" >&2; exit 1; }
fi
if [ -x ./bin/resir_run_linux ]; then
    ./bin/resir_run_linux run receipts/qwen_layer_resident.omcaps | grep -q "LAYER_OUT_HASH=${qwen_grace_h}"
    ./bin/resir_run_linux run receipts/qwen_layer_resident.omcaps --compile --cc ./bin/resir_cc --omc "$OMC" | grep -q "LAYER_OUT_HASH=${qwen_grace_h}"
    set +e
    ./bin/resir_run_linux run build/qwen_bad.omcaps > /dev/null 2>&1
    rc_rc=$?
    set -e
    [ "$rc_rc" = "75" ] || { echo "FAIL resir_run_linux tamper exit=$rc_rc" >&2; exit 1; }
    if [ -f build/qwen.omtn ]; then
        ./bin/resir_run_linux tcp-loopback build/qwen.omtn build/tcp_rx.omtn > /dev/null
        cmp -s build/qwen.omtn build/tcp_rx.omtn
    fi
    if [ -x ./bin/resir_omtn ]; then
        mkdir -p build/mesh_work
        ./bin/resir_run_linux mesh-loopback receipts/qwen_layer_resident.seed \
            0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef build/mesh_work \
            --cc ./bin/resir_cc --omc "$OMC" --tool ./bin/resir_tool --omtn ./bin/resir_omtn > receipts/spark_omtn_mesh.txt
        grep -q "OMTN01_MESH_LOOPBACK PASS" receipts/spark_omtn_mesh.txt
        grep -q "tamper_rcpt_exit=77" receipts/spark_omtn_mesh.txt
    fi
fi
if [ -f resir_ores3.om ] && [ -f build/ores3_w4.omwt ]; then
    ./bin/resir_tool seed-pack programs/omega_ores3_w4.ores chips.tsv build/ores3_w4_wt.seed build/ores3_w4.omwt > /dev/null
    [ "$(wc -c < build/ores3_w4_wt.seed | tr -d ' ')" -lt 4096 ]
    ./bin/resir_tool seed-verify build/ores3_w4_wt.seed build/ores3_w4.omwt > /dev/null
    set +e
    ./bin/resir_tool seed-verify build/ores3_w4_wt.seed build/ores3_w4_bad.omwt > /dev/null 2>&1
    rc_sw=$?
    set -e
    [ "$rc_sw" = "74" ] || { echo "FAIL seed OMWT mismatch exit=$rc_sw" >&2; exit 1; }
    ./bin/resir_capsule pack build/ores3_v2.omcaps ORES=programs/omega_ores3_w4.ores CHIP=chips.tsv OMWT=build/ores3_w4.omwt A64E=bin/ores3_w4_grace > /dev/null
    ./bin/resir_capsule verify build/ores3_v2.omcaps > /dev/null
    ./bin/resir_tool flip-byte build/ores3_v2.omcaps build/ores3_v2_bad.omcaps 80 01 > /dev/null
    set +e
    ./bin/resir_capsule verify build/ores3_v2_bad.omcaps > /dev/null 2>&1
    rc_v2=$?
    set -e
    [ "$rc_v2" = "75" ] || { echo "FAIL OMCAPS01 v2 header tamper exit=$rc_v2" >&2; exit 1; }
fi

# 11. OMEGA-LIVE Pillars 1 & 2 (OMEM01 Pure Memoization + OMSP01 Live Specialization)
if [ -x ./bin/resir_memo ]; then
    SEM_TEST="76b9de50923676ec3ffdae9da76d879e31fef6bd2d7450c1b6f638adac929987"
    ./bin/resir_memo init build/test.omem > /dev/null
    ./bin/resir_memo put build/test.omem "$SEM_TEST" programs/qwen_layer_resident.ores receipts/spark_qwen_grace_run.txt > /dev/null
    ./bin/resir_memo get build/test.omem "$SEM_TEST" programs/qwen_layer_resident.ores build/memo_got.txt > /dev/null
    cmp -s receipts/spark_qwen_grace_run.txt build/memo_got.txt
    ./bin/resir_memo verify build/test.omem > /dev/null
    ./bin/resir_memo bench build/bench.omem > receipts/memo_bench.txt
    grep -q "OMEM01_BENCH PASS" receipts/memo_bench.txt
    grep -q "bit_exact=1 err_bits=0" receipts/memo_bench.txt
    set +e
    ./bin/resir_memo get build/test.omem "$SEM_TEST" programs/sovereign_brain.ores build/memo_miss.txt > /dev/null 2>&1
    rc_mm=$?
    ./bin/resir_memo put build/test.omem "$SEM_TEST" programs/qwen_layer_resident.ores programs/sovereign_brain.ores > /dev/null 2>&1
    rc_meq=$?
    set -e
    [ "$rc_mm" = "1" ] && [ "$rc_meq" = "77" ] || { echo "FAIL OMEM01 miss/equiv $rc_mm/$rc_meq" >&2; exit 1; }
    ./bin/resir_tool flip-byte build/test.omem build/test_bad.omem 90 01 > /dev/null
    set +e
    ./bin/resir_memo get build/test_bad.omem "$SEM_TEST" programs/qwen_layer_resident.ores build/memo_bad.txt > /dev/null 2>&1
    rc_mt=$?
    set -e
    [ "$rc_mt" = "77" ] || { echo "FAIL OMEM01 tamper exit=$rc_mt" >&2; exit 1; }
fi
if [ -x ./bin/resir_live ]; then
    ./bin/resir_live run build/live_spec.omsp > receipts/live_spec.txt
    grep -q "OMSP01_LIVE PASS" receipts/live_spec.txt
    grep -q "err_bits=0" receipts/live_spec.txt
    grep -q "rollback_triggered=1" receipts/live_spec.txt
    ./bin/resir_live verify-proof build/live_spec.omsp > /dev/null
    ./bin/resir_live emit-unproved build/live_unproved.omsp > /dev/null
    ./bin/resir_tool flip-byte build/live_spec.omsp build/live_bad.omsp 64 01 > /dev/null
    set +e
    ./bin/resir_live verify-proof build/live_unproved.omsp > /dev/null 2>&1
    rc_lu=$?
    ./bin/resir_live verify-proof build/live_bad.omsp > /dev/null 2>&1
    rc_lb=$?
    set -e
    [ "$rc_lu" = "78" ] && [ "$rc_lb" = "78" ] || { echo "FAIL OMSP01 neg $rc_lu/$rc_lb" >&2; exit 1; }
fi

# 12. Pillar 4 Time-Travel (OMEF01 Reversible & Counterfactual Execution)
if [ -x ./bin/resir_timetravel ]; then
    mkdir -p build/tt_work build/tt_work_x64
    ./bin/resir_timetravel self-test build/tt_work > receipts/timetravel_selftest.txt
    grep -q "REPLAY_PARITY=EXACT" receipts/timetravel_selftest.txt
    grep -q "CAUSAL_ROOT_STEP=23" receipts/timetravel_selftest.txt
    grep -q "COUNTERFACTUAL_HEALED=YES" receipts/timetravel_selftest.txt
    set +e
    ./bin/resir_timetravel replay build/tt_work/selftest_tamper.omef > /dev/null 2>&1
    rc_tt=$?
    set -e
    [ "$rc_tt" = "79" ] || { echo "FAIL OMEF01 tamper exit=$rc_tt" >&2; exit 1; }
    qemu-x86_64 ./build/resir_timetravel.x64.elf self-test build/tt_work_x64 > /dev/null
    cmp -s build/tt_work/selftest.omef build/tt_work_x64/selftest.omef
fi

# 13. Native AMD CDNA3 (gfx942 / MI300X, isa=19) HSACO emit, audit, targets.om & mutant gates
if [ -f resir_gfx942.om ]; then
    ./bin/resir_cc emit amd-mi300x programs/qwen_layer_resident.ores build/gfx942_mfma.hsaco > build/gfx942_mfma_emit.txt
    ./bin/resir_cc emit amd-mi300x programs/qwen_layer_resident.ores build/gfx942_mfma_2.hsaco > /dev/null
    cmp -s build/gfx942_mfma.hsaco build/gfx942_mfma_2.hsaco
    grep -q "RESIR_GFX942_EMIT PASS kernel=resir_gfx942_mfma" build/gfx942_mfma_emit.txt

    ./bin/resir_cc emit amd-mi300x programs/sovereign_brain.ores build/gfx942_splitk.hsaco > build/gfx942_splitk_emit.txt
    ./bin/resir_cc emit amd-mi300x programs/sovereign_brain.ores build/gfx942_splitk_2.hsaco > /dev/null
    cmp -s build/gfx942_splitk.hsaco build/gfx942_splitk_2.hsaco
    grep -q "RESIR_GFX942_EMIT PASS kernel=resir_gfx942_splitk" build/gfx942_splitk_emit.txt

    ./bin/resir_cc audit-gfx942 build/gfx942_mfma.hsaco | grep -q "GFX942_AUDIT PASS.*mfma=1.*endpgm=1"
    ./bin/resir_cc audit-gfx942 build/gfx942_splitk.hsaco | grep -q "GFX942_AUDIT PASS.*endpgm=1"

    ./bin/resir_tool flip-byte build/gfx942_mfma.hsaco build/gfx942_mut_haz.hsaco 956 0a > /dev/null
    ./bin/resir_tool flip-byte build/gfx942_mfma.hsaco build/gfx942_mut_sgpr.hsaco 560 80 > /dev/null
    set +e
    ./bin/resir_cc audit-gfx942 build/gfx942_mut_haz.hsaco > /dev/null 2>&1
    rc_gh=$?
    ./bin/resir_cc audit-gfx942 build/gfx942_mut_sgpr.hsaco > /dev/null 2>&1
    rc_gs=$?
    set -e
    [ "$rc_gh" = "79" ] && [ "$rc_gs" = "78" ] || { echo "FAIL spark gfx942 mutants $rc_gh/$rc_gs" >&2; exit 1; }

    if [ -f "$CANON/gpu/targets.om" ]; then
        "$OMC" < "$CANON/gpu/targets.om" > build/targets_spark
        chmod +x build/targets_spark
        ./build/targets_spark load AMDGPU_HSACO build/gfx942_mfma.hsaco gfx942 | grep -q "LOAD ACCEPT AMDGPU_HSACO"
        ./build/targets_spark load AMDGPU_HSACO build/gfx942_splitk.hsaco gfx942 | grep -q "LOAD ACCEPT AMDGPU_HSACO"
    fi

    cp chips.tsv build/synth_gfx942_chips.tsv
    printf 'amd-mi350x-synth\tAMD\tMI350X-synth\t1\t19\tgfx942\t104\t256\t65536\t64\t32\t32768\t32\t33801\tSynthetic isa=19 CDNA chip\n' >> build/synth_gfx942_chips.tsv
    ./bin/resir_cc --chips build/synth_gfx942_chips.tsv emit amd-mi350x-synth programs/qwen_layer_resident.ores build/gfx942_synth.hsaco > /dev/null
    cmp -s build/gfx942_mfma.hsaco build/gfx942_synth.hsaco
    echo "PASS spark_gfx942_native_mfma_splitk_audit_targets_mutants"
fi

# 14. ORES04 Universal Compute Gate (6 domains x 9 backends: Grace, x86-64, RV64GC, WASM, SPIR-V 1.3, Xe2, SM121, gfx942)
if [ -f resir_ores4.om ] && [ -f resir_portable.om ] && [ -d programs/universal ]; then
    mkdir -p build/fleet
    ./bin/resir_cc plan programs/universal/llm_mfma_gemm.ores | grep -q "ver=ORES04"
    for uname in llm_mfma_gemm llm_fp8_decode ssm_gdn_state physics_pde_stencil signal_fft_reduce crypto_ntt_stream; do
        urec="programs/universal/${uname}.ores"
        upfx="build/fleet/${uname}"
        ./bin/resir_cc emit-all "$urec" "$upfx" | grep -q "RESIR_EMIT_ALL PASS targets=9"
        "$OMC" < "${upfx}_arm64.om" > "${upfx}_arm64"
        chmod +x "${upfx}_arm64"
        gh=$("${upfx}_arm64" | grep "^COMPUTE_OUT_HASH=" | cut -d= -f2)
        "$OMC" < "${upfx}_x64.om" > "${upfx}_x64"
        chmod +x "${upfx}_x64"
        xh=$(qemu-x86_64 "${upfx}_x64" | grep "^COMPUTE_OUT_HASH=" | cut -d= -f2)
        chmod +x "${upfx}_rv64.elf"
        rh=$(qemu-riscv64 "${upfx}_rv64.elf" | grep "^COMPUTE_OUT_HASH=" | cut -d= -f2)
        [ -n "$gh" ] && [ "$gh" = "$xh" ] && [ "$gh" = "$rh" ] || { echo "FAIL spark 3-way parity $uname: $gh/$xh/$rh" >&2; exit 1; }
        ./bin/resir_cc audit-wasm "${upfx}.wasm" | grep -q "WASM_AUDIT PASS"
        ./bin/resir_cc audit-spirv "${upfx}.spv" | grep -q "SPIRV_AUDIT PASS"
        if command -v spirv-val >/dev/null 2>&1; then
            spirv-val --target-env vulkan1.3 "${upfx}.spv"
        fi
        ./bin/intel_xe_isa check "${upfx}_xe2.bin" >/dev/null
        ./bin/monk_check "${upfx}_sm121.sass" "${upfx}_sm121.sass" "${upfx}_sm121.hxp1" | grep -q "MONK PASS .* hazards=0"
        ./bin/resir_cc audit-gfx942 "${upfx}_gfx942.hsaco" | grep -q "GFX942_AUDIT PASS"
        if [ -x ./build/targets_spark ]; then
            ./build/targets_spark load AMDGPU_HSACO "${upfx}_gfx942.hsaco" gfx942 | grep -q "LOAD ACCEPT AMDGPU_HSACO"
        fi
    done
    ./bin/resir_tool flip-byte build/fleet/llm_mfma_gemm.wasm build/fleet/mut.wasm 0 01 >/dev/null
    ./bin/resir_tool flip-byte build/fleet/llm_mfma_gemm.spv build/fleet/mut.spv 0 01 >/dev/null
    set +e
    ./bin/resir_cc plan programs/universal/bad_ores4_swap.ores >/dev/null 2>&1; rc_u1=$?
    ./bin/resir_cc emit amd-mi300x programs/universal/bad_ores4_smem.ores build/fleet/bad.hsaco >/dev/null 2>&1; rc_u2=$?
    ./bin/resir_cc audit-wasm build/fleet/mut.wasm >/dev/null 2>&1; rc_u3=$?
    ./bin/resir_cc audit-spirv build/fleet/mut.spv >/dev/null 2>&1; rc_u4=$?
    set -e
    [ "$rc_u1" = "71" ] && [ "$rc_u2" = "72" ] && [ "$rc_u3" = "81" ] && [ "$rc_u4" = "82" ] || { echo "FAIL spark ores04 neg $rc_u1/$rc_u2/$rc_u3/$rc_u4" >&2; exit 1; }
    echo "PASS spark_ores04_universal_6domains_9backends_3way_spirv_neg"
fi

# 15. Offline QR Field Triage Gate (Grace + x86-64 + RV64GC + WASM + live-IO parity + QR + neg controls)
if [ -x ./bin/resir_qr ] && [ -d programs/triage ]; then
    mkdir -p build/triage
    for tpair in "ecg_anomaly_ssm:ecg:ecg_arrhythmia_fixture.bin:ECG Anomaly Triage QR" "hazard_plume_pde:plume:wildfire_hotspot_fixture.bin:Hazard Plume Triage QR"; do
        tname=$(printf '%s' "$tpair" | cut -d: -f1)
        tshort=$(printf '%s' "$tpair" | cut -d: -f2)
        tfix=$(printf '%s' "$tpair" | cut -d: -f3)
        tlbl=$(printf '%s' "$tpair" | cut -d: -f4)
        trec="programs/triage/${tname}.ores"
        tpfx="build/triage/${tshort}"
        ./bin/resir_cc plan "$trec" | grep -q "ver=ORES04"
        ./bin/resir_cc emit-all "$trec" "$tpfx" | grep -q "RESIR_EMIT_ALL PASS targets=9"
        "$OMC" < "${tpfx}_arm64.om" > "${tpfx}_arm64"
        chmod +x "${tpfx}_arm64"
        gh=$("${tpfx}_arm64" | grep "^COMPUTE_OUT_HASH=" | cut -d= -f2)
        "$OMC" < "${tpfx}_x64.om" > "${tpfx}_x64"
        chmod +x "${tpfx}_x64"
        xh=$(qemu-x86_64 "${tpfx}_x64" | grep "^COMPUTE_OUT_HASH=" | cut -d= -f2)
        chmod +x "${tpfx}_rv64.elf"
        rh=$(qemu-riscv64 "${tpfx}_rv64.elf" | grep "^COMPUTE_OUT_HASH=" | cut -d= -f2)
        [ -n "$gh" ] && [ "$gh" = "$xh" ] && [ "$gh" = "$rh" ] || { echo "FAIL spark triage 3-way parity $tname: $gh/$xh/$rh" >&2; exit 1; }
        if [ -f "receipts/triage-qr-20261211/${tfix}" ]; then
            glh=$("${tpfx}_arm64" "receipts/triage-qr-20261211/${tfix}" 8 "${tpfx}_grace_out.bin" | grep "^COMPUTE_OUT_HASH=" | cut -d= -f2)
            xlh=$(qemu-x86_64 "${tpfx}_x64" "receipts/triage-qr-20261211/${tfix}" 8 "${tpfx}_x64_out.bin" | grep "^COMPUTE_OUT_HASH=" | cut -d= -f2)
            [ -n "$glh" ] && [ "$glh" = "$xlh" ] || { echo "FAIL spark triage live-IO hash $tname: $glh != $xlh" >&2; exit 1; }
            cmp -s "${tpfx}_grace_out.bin" "${tpfx}_x64_out.bin" || { echo "FAIL spark triage live-IO buf $tname" >&2; exit 1; }
        fi
        ./bin/resir_cc audit-wasm "${tpfx}.wasm" | grep -q "WASM_AUDIT PASS"
        ./bin/resir_cc audit-spirv "${tpfx}.spv" | grep -q "SPIRV_AUDIT PASS"
        ./bin/resir_tool seed-pack "$trec" chips.tsv "${tpfx}.seed" | grep -q "ORESSD01_PACK PASS"
        ./bin/resir_tool seed-verify "${tpfx}.seed" | grep -q "ORESSD01_VERIFY PASS"
        [ "$(wc -c < "${tpfx}.seed" | tr -d ' ')" -lt 4096 ]
        ./bin/resir_qr encode "$trec" "${tpfx}-qr.svg" --label "$tlbl" | grep -q "RESIR_QR_ENCODE PASS"
        ./bin/resir_qr verify "${tpfx}-qr.svg" | grep -q "RESIR_QR_VERIFY PASS"
    done
    ./bin/resir_tool flip-byte build/triage/ecg.seed build/triage/ecg_bad.seed 80 01 >/dev/null
    ./bin/resir_tool flip-byte build/triage/ecg.wasm build/triage/ecg_bad.wasm 35 01 >/dev/null
    sed 's/fill="#000000"/fill="#000000"><script>1<\/script><path fill="#000000"/' build/triage/ecg-qr.svg > build/triage/ecg_bad.svg
    set +e
    ./bin/resir_cc check-contract programs/triage/bad_triage_dram_spill.ores grace-x925 >/dev/null 2>&1; rc_t1=$?
    ./bin/resir_tool seed-verify build/triage/ecg_bad.seed >/dev/null 2>&1; rc_t2=$?
    ./bin/resir_cc audit-wasm build/triage/ecg_bad.wasm >/dev/null 2>&1; rc_t3=$?
    ./bin/resir_qr verify build/triage/ecg_bad.svg >/dev/null 2>&1; rc_t4=$?
    set -e
    [ "$rc_t1" = "71" ] && [ "$rc_t2" = "74" ] && [ "$rc_t3" = "81" ] && [ "$rc_t4" = "74" ] || { echo "FAIL spark triage neg $rc_t1/$rc_t2/$rc_t3/$rc_t4" >&2; exit 1; }
    echo "PASS spark_triage_qr_oressd01_3way_live_io_and_neg_71_74_81"
fi

sample_hwmon "AFTER" >> receipts/spark_hwmon_telemetry.txt
echo "SPARK_RESIR_GATE PASS"
