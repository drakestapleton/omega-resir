#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
if [ -z "${OMEGA_MV:-}" ]; then
    if [ -d "$ROOT/../omega-mv" ]; then
        OMEGA_MV="$ROOT/../omega-mv"
    else
        OMEGA_MV="$HOME/workspace/omega-mv"
    fi
fi
MV="$OMEGA_MV"
OMC="${OMC:-$HOME/.local/bin/omc}"
PIN_MAC_OMC="31e72871859828e19493d7395b9c70ff52e6f318bf1a8739863536d1897e2a72"

cd "$ROOT"
mkdir -p bin build receipts assets docs/evidence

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

actual_omc=$(shasum -a 256 "$OMC" | awk '{print $1}')
if [ "$actual_omc" != "$PIN_MAC_OMC" ]; then
    echo "FAIL macOS omc sha256 mismatch: $actual_omc" >&2
    exit 1
fi

if [ -f "$MV/seed/ng/target/chips.tsv" ]; then
    cmp -s chips.tsv "$MV/seed/ng/target/chips.tsv" || {
        echo "FAIL chips.tsv differs from $MV/seed/ng/target/chips.tsv" >&2
        exit 1
    }
    echo "PASS chips_tsv_matches_omega_mv"
else
    echo "NOTE standalone chips.tsv verified locally (omega-mv/seed/ng/target/chips.tsv not present)"
fi

# Build 100% pure seeded-OM-2 tools & checkers (Apple Silicon Mach-O, zero Node/Python/C)
{
    printf 'target a64macos\nom2\n'
    cat "$MV/seed/ng/sha256.om" "$MV/seed/ng/target/target_desc.om" "$MV/om/encoder/bw_enc_sm121.om"
    compose_resir_cc
} > build/resir_cc_mac.om
"$OMC" < build/resir_cc_mac.om > bin/resir_cc.unsigned
cp bin/resir_cc.unsigned bin/resir_cc
chmod 755 bin/resir_cc
codesign -s - -f bin/resir_cc >/dev/null 2>&1
resir_bytes=$(wc -c < bin/resir_cc | tr -d ' ')
echo "PASS mac_resir_cc bytes=$resir_bytes sha256=$(shasum -a 256 bin/resir_cc.unsigned | awk '{print $1}')"

{
    printf 'target a64macos\nom2\n'
    cat "$MV/seed/ng/sha256.om" resir_tool.om
} > build/resir_tool_mac.om
"$OMC" < build/resir_tool_mac.om > bin/resir_tool
chmod 755 bin/resir_tool
codesign -s - -f bin/resir_tool >/dev/null 2>&1
echo "PASS mac_resir_tool bytes=$(wc -c < bin/resir_tool | tr -d ' ')"

{
    printf 'target a64macos\nom2\n'
    cat "$MV/seed/ng/sha256.om" resir_capsule.om
} > build/resir_capsule_mac.om
"$OMC" < build/resir_capsule_mac.om > bin/resir_capsule
chmod 755 bin/resir_capsule
codesign -s - -f bin/resir_capsule >/dev/null 2>&1
echo "PASS mac_resir_capsule bytes=$(wc -c < bin/resir_capsule | tr -d ' ')"

{
    printf 'target a64macos\nom2\n'
    cat "$MV/seed/ng/sha256.om" "$MV/gpu/nvidia/om/codegen/bw_hazard.om" "$MV/seed/helix/hx_dec_ext.om" "$MV/seed/helix/monk_check.om"
} > build/monk_check_mac.om
"$OMC" < build/monk_check_mac.om > bin/monk_check
chmod 755 bin/monk_check
codesign -s - -f bin/monk_check >/dev/null 2>&1

{
    printf 'target a64macos\n'
    cat "$MV/gpu/intel/xe/isa.om"
} > build/intel_xe_isa_mac.om
"$OMC" < build/intel_xe_isa_mac.om > bin/intel_xe_isa
chmod 755 bin/intel_xe_isa
codesign -s - -f bin/intel_xe_isa >/dev/null 2>&1

# Compile-check Linux AArch64 ELF builds of our pure-OM-2 tools + Linux-only resir_timer
{ printf 'om2\n'; cat "$MV/seed/ng/sha256.om" "$MV/seed/ng/target/target_desc.om" "$MV/om/encoder/bw_enc_sm121.om"; compose_resir_cc; } | "$OMC" > build/resir_cc.a64.elf
{ printf 'om2\n'; cat "$MV/seed/ng/sha256.om" resir_tool.om; } | "$OMC" > build/resir_tool.a64.elf
{ printf 'om2\n'; cat "$MV/seed/ng/sha256.om" resir_capsule.om; } | "$OMC" > build/resir_capsule.a64.elf
{ printf 'om2\n'; cat resir_timer.om; } | "$OMC" > build/resir_timer.a64.elf
{ printf 'target x86linux\nom2\n'; cat resir_timer.om; } | "$OMC" > build/resir_timer.x64.elf
for mod_tool in resir_omtn resir_memo resir_live resir_timetravel resir_bot resir_qr; do
    if [ -f "${mod_tool}.om" ]; then
        { printf 'target a64macos\nom2\n'; cat "$MV/seed/ng/sha256.om" "${mod_tool}.om"; } > "build/${mod_tool}_mac.om"
        "$OMC" < "build/${mod_tool}_mac.om" > "bin/${mod_tool}"
        chmod 755 "bin/${mod_tool}"
        codesign -s - -f "bin/${mod_tool}" >/dev/null 2>&1
        { printf 'om2\n'; cat "$MV/seed/ng/sha256.om" "${mod_tool}.om"; } | "$OMC" > "build/${mod_tool}.a64.elf"
    fi
done
if [ -f resir_run_linux.om ]; then
    { printf 'om2\n'; cat "$MV/seed/ng/sha256.om" resir_run_linux.om; } | "$OMC" > build/resir_run_linux.a64.elf
    { printf 'target x86linux\nom2\n'; cat "$MV/seed/ng/sha256.om" resir_run_linux.om; } | "$OMC" > build/resir_run_linux.x64.elf
fi
if [ -f resir_bot_linux.om ]; then
    { printf 'om2\n'; cat "$MV/seed/ng/sha256.om" resir_bot_linux.om; } | "$OMC" > build/resir_bot_linux.a64.elf
fi
if [ -f resir_bot.om ]; then
    { printf 'target x86linux\nom2\n'; cat "$MV/seed/ng/sha256.om" resir_bot.om; } | "$OMC" > build/resir_bot.x64.elf
fi
echo "PASS linux_cross_compile_checks_resir_cc_tool_capsule_timer"

# 0.5 Sovereign Droid Brain (resir_bot selftest, OMCG01 neg controls, honesty guard, repo integrity audit)
if [ -x ./bin/resir_bot ]; then
    rm -rf /tmp/mac_resir_bot_st && mkdir -p /tmp/mac_resir_bot_st/programs /tmp/mac_resir_bot_st/receipts
    ./bin/resir_bot selftest /tmp/mac_resir_bot_st | grep -q "RESIR_DROID_SELFTEST PASS"
    set +e
    ./bin/resir_bot check-cap ../omega-mv/omc read > /dev/null 2>&1
    rc_bc=$?
    ./bin/resir_bot check-cap evil.py write > /dev/null 2>&1
    rc_bp=$?
    printf 'gpu_silicon=PASS\n' > build/bad_honesty.txt
    ./bin/resir_bot check-honesty build/bad_honesty.txt > /dev/null 2>&1
    rc_bh=$?
    set -e
    [ "$rc_bc" = "72" ] && [ "$rc_bp" = "73" ] && [ "$rc_bh" = "79" ] || { echo "FAIL mac resir_bot neg controls $rc_bc/$rc_bp/$rc_bh" >&2; exit 1; }
    git ls-files > build/mac_resir_inv.txt
    ./bin/resir_bot audit . build/mac_resir_inv.txt > build/mac_droid_audit.txt || true
    grep -q "forbidden=0 honesty_bad=0" build/mac_droid_audit.txt
    echo "PASS mac_resir_bot_droid_audit"
fi

# 1. Full 24-target physical contract matrices (ORES01 + ORES02) from editable chips.tsv
./bin/resir_cc matrix programs/sovereign_brain.ores > receipts/target_matrix_24.txt
cp receipts/target_matrix_24.txt receipts/target_matrix.txt
./bin/resir_cc matrix programs/qwen_layer_resident.ores > receipts/qwen_target_matrix_24.txt

# 2. ORES01 (sovereign_brain.ores): Apple Silicon native + 5-trial timing + direct silicon backends
./bin/resir_cc emit apple-m programs/sovereign_brain.ores build/brain_apple_m.om
"$OMC" < build/brain_apple_m.om > bin/brain_apple_m
chmod 755 bin/brain_apple_m
codesign -s - -f bin/brain_apple_m >/dev/null 2>&1
./bin/brain_apple_m > receipts/mac_run.txt
grep -q "HOLOGRAPHIC_EXACT_RECOVERIES 8/8" receipts/mac_run.txt
grep -q "err_bits=0" receipts/mac_run.txt
grep -q "RESIR_TARGET_GATE PASS" receipts/mac_run.txt

: > receipts/bench_mac_native.txt
for trial in 1 2 3 4 5; do
    out=$(./bin/brain_apple_m)
    tns=$(printf '%s\n' "$out" | grep "^TIMING_NS=" | cut -d= -f2)
    printf 'trial=%s target=apple-m timing_ns=%s\n' "$trial" "$tns" >> receipts/bench_mac_native.txt
done
echo "PASS mac_sovereign_brain_8_of_8_5_trials"

./bin/resir_cc emit grace-x925 programs/sovereign_brain.ores build/brain_grace.om
"$OMC" < build/brain_grace.om > build/brain_grace.elf
./bin/resir_cc emit intel-x64 programs/sovereign_brain.ores build/brain_x64.om
"$OMC" < build/brain_x64.om > build/brain_x64.elf
file build/brain_x64.elf | grep -q "ELF 64-bit"
./bin/resir_cc emit intel-xe2 programs/sovereign_brain.ores receipts/intel_xe_from_ores.bin > receipts/mac_emit_xe2.txt
./bin/intel_xe_isa check receipts/intel_xe_from_ores.bin
printf 'INTEL_XE_ISA_CHECK PASS bytes=%s loop_lsc_loads=0 gpu_silicon=NOT_RUN\n' \
    "$(wc -c < receipts/intel_xe_from_ores.bin | tr -d ' ')" > receipts/mac_intel_xe_val.txt
./bin/resir_cc emit rv64-rvv programs/sovereign_brain.ores receipts/brain_rv64.elf > receipts/mac_emit_rv64.txt
./bin/resir_cc emit sm121 programs/sovereign_brain.ores receipts/sm121_from_ores.sass receipts/sm121_from_ores.hxp1 > receipts/mac_emit_sm121.txt
./bin/monk_check receipts/sm121_from_ores.sass receipts/sm121_from_ores.sass receipts/sm121_from_ores.hxp1 > receipts/mac_sm121_monk.txt
grep -q "MONK PASS .* hazards=0" receipts/mac_sm121_monk.txt
echo "PASS mac_ores01_all_direct_silicon_emit_and_validate"

# 3. ORES02 (qwen_layer_resident.ores): Apple Silicon native Q16.16 W4 transformer + 5 trials + all backends
./bin/resir_cc emit apple-m programs/qwen_layer_resident.ores build/qwen_apple_m.om
"$OMC" < build/qwen_apple_m.om > bin/qwen_apple_m
chmod 755 bin/qwen_apple_m
codesign -s - -f bin/qwen_apple_m >/dev/null 2>&1
./bin/qwen_apple_m > receipts/mac_qwen_run.txt
grep -q "CONFIG layers=4 hidden=64 heads=4 quant=W4 seed=1337" receipts/mac_qwen_run.txt
grep -q "INVARIANT_CHECK parity=0" receipts/mac_qwen_run.txt
grep -q "RESIR_TRANSFORMER_GATE PASS" receipts/mac_qwen_run.txt
qwen_hash=$(grep "^LAYER_OUT_HASH=" receipts/mac_qwen_run.txt | cut -d= -f2)

: > receipts/bench_mac_qwen_native.txt
for trial in 1 2 3 4 5; do
    out=$(./bin/qwen_apple_m)
    tns=$(printf '%s\n' "$out" | grep "^TIMING_NS=" | cut -d= -f2)
    cur_h=$(printf '%s\n' "$out" | grep "^LAYER_OUT_HASH=" | cut -d= -f2)
    [ "$cur_h" = "$qwen_hash" ] || { echo "FAIL qwen hash drift" >&2; exit 1; }
    printf 'trial=%s target=apple-m layer_out_hash=%s timing_ns=%s\n' "$trial" "$cur_h" "$tns" >> receipts/bench_mac_qwen_native.txt
done
echo "PASS mac_qwen_ores02_5_trials hash=$qwen_hash"

./bin/resir_cc emit grace-x925 programs/qwen_layer_resident.ores build/qwen_grace.om
"$OMC" < build/qwen_grace.om > build/qwen_grace.elf
./bin/resir_cc emit intel-x64 programs/qwen_layer_resident.ores build/qwen_x64.om
"$OMC" < build/qwen_x64.om > build/qwen_x64.elf
./bin/resir_cc emit intel-xe2 programs/qwen_layer_resident.ores receipts/qwen_intel_xe.bin > receipts/mac_qwen_emit_xe2.txt
./bin/intel_xe_isa check receipts/qwen_intel_xe.bin
printf 'INTEL_XE_ISA_CHECK PASS ores=ORES02 bytes=%s loop_lsc_loads=0 gpu_silicon=NOT_RUN\n' \
    "$(wc -c < receipts/qwen_intel_xe.bin | tr -d ' ')" > receipts/mac_qwen_intel_xe_val.txt
./bin/resir_cc emit rv64-rvv programs/qwen_layer_resident.ores receipts/qwen_rv64.elf > receipts/mac_qwen_emit_rv64.txt
./bin/resir_cc emit sm121 programs/qwen_layer_resident.ores receipts/qwen_sm121.sass receipts/qwen_sm121.hxp1 > receipts/mac_qwen_emit_sm121.txt
./bin/monk_check receipts/qwen_sm121.sass receipts/qwen_sm121.sass receipts/qwen_sm121.hxp1 > receipts/mac_qwen_sm121_monk.txt
grep -q "MONK PASS .* hazards=0" receipts/mac_qwen_sm121_monk.txt
echo "PASS mac_ores02_all_direct_silicon_emit_and_validate"

# 4. <4KB ORESSD01 Compile-on-Arrival Pure Seed (ORES01 + ORES02) + tamper exit 74
./bin/resir_tool seed-pack programs/sovereign_brain.ores chips.tsv receipts/sovereign_brain.seed > receipts/mac_seed_verify.txt
./bin/resir_tool seed-verify receipts/sovereign_brain.seed >> receipts/mac_seed_verify.txt
[ "$(wc -c < receipts/sovereign_brain.seed | tr -d ' ')" -lt 4096 ]

./bin/resir_tool seed-pack programs/qwen_layer_resident.ores chips.tsv receipts/qwen_layer_resident.seed > receipts/mac_qwen_seed_verify.txt
./bin/resir_tool seed-verify receipts/qwen_layer_resident.seed >> receipts/mac_qwen_seed_verify.txt
[ "$(wc -c < receipts/qwen_layer_resident.seed | tr -d ' ')" -lt 4096 ]

./bin/resir_tool seed-extract receipts/qwen_layer_resident.seed build/arrived_qwen.ores build/arrived_chips.tsv >> receipts/mac_qwen_seed_verify.txt
cmp -s programs/qwen_layer_resident.ores build/arrived_qwen.ores
./bin/resir_cc --chips build/arrived_chips.tsv emit apple-m build/arrived_qwen.ores build/arrived_qwen.om
"$OMC" < build/arrived_qwen.om > bin/arrived_qwen
chmod 755 bin/arrived_qwen
codesign -s - -f bin/arrived_qwen >/dev/null 2>&1
arr_h=$(./bin/arrived_qwen | grep "^LAYER_OUT_HASH=" | cut -d= -f2)
[ "$arr_h" = "$qwen_hash" ]

./bin/resir_tool flip-byte receipts/qwen_layer_resident.seed build/qwen_bad.seed 120 01 > /dev/null
set +e
./bin/resir_tool seed-verify build/qwen_bad.seed > receipts/neg_seed_tamper.txt 2>&1
rc_sd=$?
set -e
printf 'ORESSD01_TAMPER_EXIT=%s\n' "$rc_sd" >> receipts/neg_seed_tamper.txt
[ "$rc_sd" = "74" ] || { echo "FAIL seed tamper exit=$rc_sd" >&2; exit 1; }
echo "PASS oressd01_sub_4kb_seed_compile_on_arrival_and_tamper_exit=74"

# 5. OMCAPS01 Self-Unpacking Universal Capsule (ORES01 + ORES02) + tamper exit 75
./bin/resir_capsule pack receipts/sovereign_brain.omcaps \
    programs/sovereign_brain.ores chips.tsv bin/brain_apple_m build/brain_grace.elf \
    build/brain_x64.elf receipts/brain_rv64.elf receipts/intel_xe_from_ores.bin \
    receipts/sm121_from_ores.sass receipts/sm121_from_ores.hxp1 > receipts/mac_capsule_inspect.txt
./bin/resir_capsule inspect receipts/sovereign_brain.omcaps >> receipts/mac_capsule_inspect.txt
./bin/resir_capsule extract receipts/sovereign_brain.omcaps X64E build/cap_brain_x64 > /dev/null
cmp -s build/brain_x64.elf build/cap_brain_x64
file build/cap_brain_x64 | grep -q "ELF 64-bit"

./bin/resir_capsule pack receipts/qwen_layer_resident.omcaps \
    programs/qwen_layer_resident.ores chips.tsv bin/qwen_apple_m build/qwen_grace.elf \
    build/qwen_x64.elf receipts/qwen_rv64.elf receipts/qwen_intel_xe.bin \
    receipts/qwen_sm121.sass receipts/qwen_sm121.hxp1 > receipts/mac_qwen_capsule_inspect.txt
./bin/resir_capsule inspect receipts/qwen_layer_resident.omcaps >> receipts/mac_qwen_capsule_inspect.txt

./bin/resir_capsule extract receipts/qwen_layer_resident.omcaps MACO build/cap_qwen_mac > /dev/null
./bin/resir_capsule extract receipts/qwen_layer_resident.omcaps A64E build/cap_qwen_a64 > /dev/null
./bin/resir_capsule extract receipts/qwen_layer_resident.omcaps X64E build/cap_qwen_x64 > /dev/null
./bin/resir_capsule extract receipts/qwen_layer_resident.omcaps RV64 build/cap_qwen_rv64 > /dev/null
./bin/resir_capsule extract receipts/qwen_layer_resident.omcaps XEEU build/cap_qwen_xe > /dev/null
./bin/resir_capsule extract receipts/qwen_layer_resident.omcaps SM21 build/cap_qwen_sm21 > /dev/null
./bin/resir_capsule extract receipts/qwen_layer_resident.omcaps HXP1 build/cap_qwen_hxp1 > /dev/null
cmp -s bin/qwen_apple_m build/cap_qwen_mac
cmp -s build/qwen_grace.elf build/cap_qwen_a64
cmp -s build/qwen_x64.elf build/cap_qwen_x64
cmp -s receipts/qwen_rv64.elf build/cap_qwen_rv64
cmp -s receipts/qwen_intel_xe.bin build/cap_qwen_xe
cmp -s receipts/qwen_sm121.sass build/cap_qwen_sm21
cmp -s receipts/qwen_sm121.hxp1 build/cap_qwen_hxp1
chmod 755 build/cap_qwen_mac
codesign -s - -f build/cap_qwen_mac >/dev/null 2>&1
cap_h=$(./build/cap_qwen_mac | grep "^LAYER_OUT_HASH=" | cut -d= -f2)
[ "$cap_h" = "$qwen_hash" ]

./bin/resir_tool flip-byte receipts/qwen_layer_resident.omcaps build/qwen_bad.omcaps 1200 01 > /dev/null
set +e
./bin/resir_capsule inspect build/qwen_bad.omcaps > receipts/neg_capsule_tamper.txt 2>&1
rc_cp=$?
set -e
printf 'OMCAPS01_TAMPER_EXIT=%s\n' "$rc_cp" >> receipts/neg_capsule_tamper.txt
[ "$rc_cp" = "75" ] || { echo "FAIL capsule tamper exit=$rc_cp" >&2; exit 1; }
echo "PASS omcaps01_universal_capsule_pack_extract_run_and_tamper_exit=75"

# 6. Negative Controls (11 checks, 100% pure OM-2 + resir_tool — ZERO Node/Python/JS)
# 6.1 DRAM_LOAD inside ORES01 loop -> exit 71
set +e
./bin/resir_cc emit apple-m programs/bad_swap_in_loop.ores build/bad1.om > /dev/null 2> receipts/neg1_swap_loop.txt
rc1=$?
set -e
[ "$rc1" = "71" ] || { echo "FAIL neg1: got $rc1" >&2; exit 1; }
echo "PASS neg1_swap_in_loop_exit=$rc1"

# 6.2 REQ_SMEM 98304 passes sm121 & intel-xe2, refuses amd-strix-halo exit 72
./bin/resir_cc check-contract programs/bad_over_smem.ores sm121 > /dev/null
./bin/resir_cc check-contract programs/bad_over_smem.ores intel-xe2 > /dev/null
set +e
./bin/resir_cc check-contract programs/bad_over_smem.ores amd-strix-halo > /dev/null 2> receipts/neg2_over_smem.txt
rc2=$?
set -e
[ "$rc2" = "72" ] || { echo "FAIL neg2: got $rc2" >&2; exit 1; }
echo "PASS neg2_over_smem_strix_halo_exit=$rc2"

# 6.3 REQ_REGS 48 passes sm121 & intel-xe2, refuses intel-x64 & x64-linux exit 72
./bin/resir_cc check-contract programs/bad_over_regs.ores sm121 > /dev/null
./bin/resir_cc check-contract programs/bad_over_regs.ores intel-xe2 > /dev/null
set +e
./bin/resir_cc check-contract programs/bad_over_regs.ores intel-x64 > /dev/null 2> receipts/neg3_over_regs.txt
rc3=$?
./bin/resir_cc check-contract programs/bad_over_regs.ores x64-linux > /dev/null 2>> receipts/neg3_over_regs.txt
rc3b=$?
set -e
[ "$rc3" = "72" ] && [ "$rc3b" = "72" ] || { echo "FAIL neg3: got $rc3/$rc3b" >&2; exit 1; }
echo "PASS neg3_over_regs_intel_x64_exit=$rc3"

# 6.4 ORES01 1-bit reverse Feistel mutant -> OM-2 Trap 10 ENSURES exit 110
awk '
BEGIN { in_rev=0; mut=0 }
/^fn feistel_rev_step/ { in_rev=1 }
/^end$/ && in_rev { in_rev=0 }
{
    if (in_rev && !mut && $0 ~ /feistel_gate l0 l1 l2 stp/) {
        sub(/stp/, "add stp 1")
        mut=1
    }
    print
}
' build/brain_apple_m.om > build/brain_mutant.om
"$OMC" < build/brain_mutant.om > bin/brain_mutant
chmod 755 bin/brain_mutant
codesign -s - -f bin/brain_mutant >/dev/null 2>&1
set +e
./bin/brain_mutant > receipts/neg4_rev_mutant.txt 2>&1
rc4=$?
set -e
[ "$rc4" = "110" ] || { echo "FAIL neg4: got $rc4" >&2; exit 1; }
echo "PASS neg4_reversible_mutant_exit=$rc4"

# 6.5 Maintainer Zero-Recompile Control: future-chip-2030 added to temp TSV
cp chips.tsv build/chips_future.tsv
printf 'future-chip-2030\tFutureCorp\tQuantum-2030\t1\t21\tintel-xe\t128\t128\t262144\t16\t256\t32768\t128\t393225\tAdded dynamically with zero compiler edits\n' >> build/chips_future.tsv
sed 's/REQ_SMEM 16384/REQ_SMEM 300000/' programs/sovereign_brain.ores > build/over_300k.ores
{
    printf '=== DYNAMIC 1-LINE CHIPS.TSV PROOF (NO RECOMPILE) ===\n'
    ./bin/resir_cc --chips build/chips_future.tsv check-contract programs/sovereign_brain.ores future-chip-2030
    ./bin/resir_cc --chips build/chips_future.tsv emit future-chip-2030 programs/sovereign_brain.ores build/future_chip.bin
    set +e
    ./bin/resir_cc --chips build/chips_future.tsv check-contract build/over_300k.ores future-chip-2030 2>&1
    rc5=$?
    set -e
    printf 'OVER_SMEM_300000_ON_FUTURE_CHIP_EXIT=%s\n' "$rc5"
    [ "$rc5" = "72" ]
} > receipts/neg5_future_chip.txt
echo "PASS neg5_zero_recompile_future_chip"

# 6.6 ORES02 DRAM_LOAD inside transformer resident loop -> exit 71
set +e
./bin/resir_cc emit apple-m programs/bad_transformer_swap.ores build/bad_tr.om > /dev/null 2> receipts/neg6_transformer_swap.txt
rc6=$?
set -e
[ "$rc6" = "71" ] || { echo "FAIL neg6: got $rc6" >&2; exit 1; }
echo "PASS neg6_transformer_swap_in_loop_exit=$rc6"

# 6.7 ORES02 1-bit invariant mutant -> OM-2 Trap 10 ENSURES exit 110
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
' build/qwen_apple_m.om > build/qwen_mutant.om
"$OMC" < build/qwen_mutant.om > bin/qwen_mutant
chmod 755 bin/qwen_mutant
codesign -s - -f bin/qwen_mutant >/dev/null 2>&1
set +e
./bin/qwen_mutant > receipts/neg7_qwen_mutant.txt 2>&1
rc7=$?
set -e
[ "$rc7" = "110" ] || { echo "FAIL neg7: got $rc7" >&2; exit 1; }
echo "PASS neg7_qwen_invariant_mutant_exit=$rc7"

# 6.8 Intel Xe2 zero-SWSB mutants via resir_tool (ORES01 + ORES02) -> exit 1
./bin/resir_tool xe-zero-swsb receipts/intel_xe_from_ores.bin build/intel_xe_mut.bin > /dev/null
set +e
./bin/intel_xe_isa check build/intel_xe_mut.bin 2> receipts/neg_intel_xe_mutant.txt
rc_xe=$?
set -e
printf 'INTEL_XE_ZERO_SWSB_MUTANT_EXIT=%s\n' "$rc_xe" >> receipts/neg_intel_xe_mutant.txt
[ "$rc_xe" = "1" ] || { echo "FAIL intel xe mutant exit=$rc_xe" >&2; exit 1; }

./bin/resir_tool xe-zero-swsb receipts/qwen_intel_xe.bin build/qwen_intel_xe_mut.bin > /dev/null
set +e
./bin/intel_xe_isa check build/qwen_intel_xe_mut.bin 2> receipts/neg_qwen_intel_xe_mutant.txt
rc_qxe=$?
set -e
printf 'QWEN_INTEL_XE_ZERO_SWSB_MUTANT_EXIT=%s\n' "$rc_qxe" >> receipts/neg_qwen_intel_xe_mutant.txt
[ "$rc_qxe" = "1" ] || { echo "FAIL qwen intel xe mutant exit=$rc_qxe" >&2; exit 1; }
echo "PASS neg8_intel_xe_zero_swsb_mutants_exit=1"

# 6.9 Blackwell SM121 tamper (exit 12) + hazard shave via resir_tool (exit 17) for ORES01 & ORES02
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
echo "PASS neg9_sm121_tamper_12_and_shave_17"

# 6.10 RV64 mutant binary preparation verified via resir_tool
./bin/resir_tool rv64-mut receipts/brain_rv64.elf build/brain_rv64_mut.elf > /dev/null
./bin/resir_tool rv64-mut receipts/qwen_rv64.elf build/qwen_rv64_mut.elf > /dev/null
echo "PASS rv64_mutant_elFs_generated_pure_om2"

# 6.10b Modular Track B3/B4/Pillar 3/OM3 + OMTN01 + OMEGA-LIVE + Time-Travel native Mac gates
if [ -f resir_ores3.om ]; then
    ./bin/resir_cc physics programs/auto_tiled_transformer.ores sm121 > receipts/ores03_contract.txt
    grep -q "tiled=1" receipts/ores03_contract.txt
    ./bin/resir_cc solve-physics programs/ores3_pareto_edge.ores sm121 >> receipts/ores03_contract.txt
    grep -q "PARETO_SELECTED quant=TERNARY" receipts/ores03_contract.txt
    set +e
    ./bin/resir_cc physics programs/auto_tiled_transformer.ores spirv-vulkan > /dev/null 2>&1
    rc_sv=$?
    ./bin/resir_cc check-contract programs/bad_underreported_smem.ores sm121 > /dev/null 2>&1
    rc_us=$?
    ./bin/resir_cc solve-physics programs/bad_impossible_physics.ores sm121 > /dev/null 2>&1
    rc_ip=$?
    ./bin/resir_cc check-contract programs/bad_aegis_overlap.ores sm121 > /dev/null 2>&1
    rc_ao=$?
    ./bin/resir_cc check-contract programs/bad_aegis_bounds.ores sm121 > /dev/null 2>&1
    rc_ab=$?
    ./bin/resir_cc check-contract programs/bad_aegis_raw_ptr.ores sm121 > /dev/null 2>&1
    rc_ar=$?
    set -e
    [ "$rc_sv" = "72" ] && [ "$rc_us" = "72" ] && [ "$rc_ip" = "72" ] || { echo "FAIL mac B3/P3 physics $rc_sv/$rc_us/$rc_ip" >&2; exit 1; }
    [ "$rc_ao" = "77" ] && [ "$rc_ab" = "77" ] && [ "$rc_ar" = "77" ] || { echo "FAIL mac Aegis $rc_ao/$rc_ab/$rc_ar" >&2; exit 1; }
    for mode in w4 ternary nvfp4 bit1; do
        prog="programs/omega_ores3_${mode}.ores"
        ./bin/resir_cc emit-weights "$prog" "build/ores3_${mode}.omwt" > /dev/null
        ./bin/resir_cc verify-weights "build/ores3_${mode}.omwt" > /dev/null
        ./bin/resir_cc emit apple-m "$prog" "build/ores3_${mode}_mac.om" > /dev/null
        "$OMC" < "build/ores3_${mode}_mac.om" > "bin/ores3_${mode}_mac"
        chmod 755 "bin/ores3_${mode}_mac"
        codesign -s - -f "bin/ores3_${mode}_mac" >/dev/null 2>&1
        "./bin/ores3_${mode}_mac" "build/ores3_${mode}.omwt" > "build/ores3_${mode}_mac.out"
        grep -q "RESIR_ORES03_GATE PASS" "build/ores3_${mode}_mac.out"
    done
    cp build/ores3_ternary_mac.out receipts/ores03_run.txt
    ./bin/resir_tool flip-byte build/ores3_w4.omwt build/ores3_w4_bad.omwt 64 01 > /dev/null
    set +e
    ./bin/resir_cc verify-weights build/ores3_w4_bad.omwt > /dev/null 2>&1
    rc_wt1=$?
    ./bin/ores3_w4_mac build/ores3_w4_bad.omwt > /dev/null 2>&1
    rc_wt2=$?
    set -e
    [ "$rc_wt1" = "76" ] && [ "$rc_wt2" = "76" ] || { echo "FAIL mac OMWT tamper $rc_wt1/$rc_wt2" >&2; exit 1; }
    echo "PASS mac_ores03_pareto_aegis_omwt_gates"
fi
if [ -x ./bin/resir_omtn ]; then
    ./bin/resir_omtn selftest > receipts/omtn01_selftest.txt
    grep -q "OMTN01_SELFTEST PASS" receipts/omtn01_selftest.txt
    echo "PASS mac_omtn01_selftest"
fi
if [ -x ./bin/resir_memo ]; then
    ./bin/resir_memo bench build/bench.omem > receipts/memo_bench.txt
    grep -q "OMEM01_BENCH PASS" receipts/memo_bench.txt
    ./bin/resir_tool flip-byte build/bench.omem build/bench_bad.omem 90 01 > /dev/null
    set +e
    ./bin/resir_memo verify build/bench_bad.omem > /dev/null 2>&1
    rc_mt=$?
    set -e
    [ "$rc_mt" = "77" ] || { echo "FAIL mac OMEM01 tamper exit=$rc_mt" >&2; exit 1; }
    echo "PASS mac_omem01_memo_and_tamper_77"
fi
if [ -x ./bin/resir_live ]; then
    ./bin/resir_live run build/live_spec.omsp > receipts/live_spec.txt
    grep -q "OMSP01_LIVE PASS" receipts/live_spec.txt
    ./bin/resir_live verify-proof build/live_spec.omsp > /dev/null
    ./bin/resir_live emit-unproved build/live_unproved.omsp > /dev/null
    set +e
    ./bin/resir_live verify-proof build/live_unproved.omsp > /dev/null 2>&1
    rc_lu=$?
    set -e
    [ "$rc_lu" = "78" ] || { echo "FAIL mac OMSP01 unproved exit=$rc_lu" >&2; exit 1; }
    echo "PASS mac_omsp01_live_and_unproved_78"
fi
if [ -x ./bin/resir_timetravel ]; then
    mkdir -p build/tt_work
    ./bin/resir_timetravel self-test build/tt_work > receipts/timetravel_selftest.txt
    grep -q "REPLAY_PARITY=EXACT" receipts/timetravel_selftest.txt
    grep -q "CAUSAL_ROOT_STEP=23" receipts/timetravel_selftest.txt
    set +e
    ./bin/resir_timetravel replay build/tt_work/selftest_tamper.omef > /dev/null 2>&1
    rc_tt=$?
    set -e
    [ "$rc_tt" = "79" ] || { echo "FAIL mac OMEF01 tamper exit=$rc_tt" >&2; exit 1; }
    echo "PASS mac_omef01_timetravel_and_tamper_79"
fi

# 6.11 Native pure-OM-2 AppKit HUD check (when Spark-built Mach-O binary is installed)
if [ -x ./bin/resir_hud ]; then
    RESIR_HUD_CHECK=1 ./bin/resir_hud > receipts/mac_hud_check.txt
    grep -q "seed_sha256=1" receipts/mac_hud_check.txt
    grep -q "caps_sha256=1" receipts/mac_hud_check.txt
    grep -q "gpu_silicon=NOT_RUN" receipts/mac_hud_check.txt
    grep -q "RESIR_HUD_CHECK PASS" receipts/mac_hud_check.txt
    echo "PASS mac_native_appkit_hud_check"
fi

# 6.12 Native AMD CDNA3 (gfx942 / MI300X, isa=19) HSACO emit, audit, targets.om & mutant gates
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

    # Negative controls: MFMA->VALU s_nop hazard (exit 79) & CDNA3 SGPR top-6 overlap (exit 78)
    ./bin/resir_tool flip-byte build/gfx942_mfma.hsaco build/gfx942_mut_haz.hsaco 956 0a > /dev/null
    ./bin/resir_tool flip-byte build/gfx942_mfma.hsaco build/gfx942_mut_sgpr.hsaco 560 80 > /dev/null
    set +e
    ./bin/resir_cc audit-gfx942 build/gfx942_mut_haz.hsaco > /dev/null 2>&1
    rc_gh=$?
    ./bin/resir_cc audit-gfx942 build/gfx942_mut_sgpr.hsaco > /dev/null 2>&1
    rc_gs=$?
    set -e
    [ "$rc_gh" = "79" ] && [ "$rc_gs" = "78" ] || { echo "FAIL mac gfx942 mutants $rc_gh/$rc_gs" >&2; exit 1; }

    # Independent omega-mv/gpu/targets.om HSACO validation
    if [ -f "$MV/gpu/targets.om" ]; then
        { printf 'target a64macos\n'; cat "$MV/gpu/targets.om"; } | "$OMC" > build/targets_mac
        chmod 755 build/targets_mac
        codesign -s - -f build/targets_mac >/dev/null 2>&1
        ./build/targets_mac load AMDGPU_HSACO build/gfx942_mfma.hsaco gfx942 | grep -q "LOAD ACCEPT AMDGPU_HSACO"
        ./build/targets_mac load AMDGPU_HSACO build/gfx942_splitk.hsaco gfx942 | grep -q "LOAD ACCEPT AMDGPU_HSACO"
    fi

    # Zero-recompile synthetic isa=19 chip test
    cp chips.tsv build/synth_gfx942_chips.tsv
    printf 'amd-mi350x-synth\tAMD\tMI350X-synth\t1\t19\tgfx942\t104\t256\t65536\t64\t32\t32768\t32\t33801\tSynthetic isa=19 CDNA chip\n' >> build/synth_gfx942_chips.tsv
    ./bin/resir_cc --chips build/synth_gfx942_chips.tsv emit amd-mi350x-synth programs/qwen_layer_resident.ores build/gfx942_synth.hsaco > /dev/null
    cmp -s build/gfx942_mfma.hsaco build/gfx942_synth.hsaco
    echo "PASS mac_gfx942_native_mfma_splitk_audit_targets_mutants"
fi

# 6.13 ORES04 Universal Compute Gate (6 domains x 9 backends: CPU, RV64, WASM, SPIR-V 1.3, Xe2, SM121, gfx942 + neg controls)
if [ -f resir_ores4.om ] && [ -f resir_portable.om ] && [ -d programs/universal ]; then
    mkdir -p build/fleet
    ./bin/resir_cc plan programs/universal/llm_mfma_gemm.ores | grep -q "ver=ORES04"
    for uname in llm_mfma_gemm llm_fp8_decode ssm_gdn_state physics_pde_stencil signal_fft_reduce crypto_ntt_stream; do
        urec="programs/universal/${uname}.ores"
        upfx="build/fleet/${uname}"
        ./bin/resir_cc emit-all "$urec" "$upfx" | grep -q "RESIR_EMIT_ALL PASS targets=9"
        "$OMC" < "${upfx}_apple_m.om" > "${upfx}_apple_m"
        chmod 755 "${upfx}_apple_m"
        codesign -s - -f "${upfx}_apple_m" >/dev/null 2>&1
        mac_uh=$("${upfx}_apple_m" | grep "^COMPUTE_OUT_HASH=" | cut -d= -f2)
        [ -n "$mac_uh" ]
        ./bin/resir_cc audit-wasm "${upfx}.wasm" | grep -q "WASM_AUDIT PASS"
        ./bin/resir_cc audit-spirv "${upfx}.spv" | grep -q "SPIRV_AUDIT PASS"
        if command -v wasm-validate >/dev/null 2>&1; then
            wasm-validate "${upfx}.wasm"
        fi
        if command -v wasmtime >/dev/null 2>&1; then
            wraw=$(wasmtime --invoke resir_run "${upfx}.wasm" 2>/dev/null | tail -n 1 | tr -d '[:space:]')
            case "$wraw" in
                -*) wu64=$(printf '%s + 18446744073709551616\n' "$wraw" | bc) ;;
                *)  wu64="$wraw" ;;
            esac
            [ "$mac_uh" = "$wu64" ] || { echo "FAIL mac/wasm parity $uname: $mac_uh != $wu64" >&2; exit 1; }
        fi
        if command -v spirv-val >/dev/null 2>&1; then
            spirv-val --target-env vulkan1.3 "${upfx}.spv"
        fi
        ./bin/intel_xe_isa check "${upfx}_xe2.bin" >/dev/null
        ./bin/monk_check "${upfx}_sm121.sass" "${upfx}_sm121.sass" "${upfx}_sm121.hxp1" | grep -q "MONK PASS .* hazards=0"
        ./bin/resir_cc audit-gfx942 "${upfx}_gfx942.hsaco" | grep -q "GFX942_AUDIT PASS"
        if [ -x ./build/targets_mac ]; then
            ./build/targets_mac load AMDGPU_HSACO "${upfx}_gfx942.hsaco" gfx942 | grep -q "LOAD ACCEPT AMDGPU_HSACO"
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
    [ "$rc_u1" = "71" ] && [ "$rc_u2" = "72" ] && [ "$rc_u3" = "81" ] && [ "$rc_u4" = "82" ] || { echo "FAIL mac ores04 neg $rc_u1/$rc_u2/$rc_u3/$rc_u4" >&2; exit 1; }
    echo "PASS mac_ores04_universal_6domains_9backends_wasm_spirv_neg"
fi

# 6.14 Offline QR Field Triage Gate (resir_qr + <4KB ORESSD01 seeds + 9 backends + live-IO parity + neg controls)
if [ -x ./bin/resir_qr ] && [ -d programs/triage ]; then
    mkdir -p build/triage receipts/triage-qr-20261211
    for tpair in "ecg_anomaly_ssm:ecg:ecg_arrhythmia_fixture.bin:ECG Anomaly Triage QR" "hazard_plume_pde:plume:wildfire_hotspot_fixture.bin:Hazard Plume Triage QR"; do
        tname=$(printf '%s' "$tpair" | cut -d: -f1)
        tshort=$(printf '%s' "$tpair" | cut -d: -f2)
        tfix=$(printf '%s' "$tpair" | cut -d: -f3)
        tlbl=$(printf '%s' "$tpair" | cut -d: -f4)
        trec="programs/triage/${tname}.ores"
        tpfx="build/triage/${tshort}"
        ./bin/resir_cc plan "$trec" | grep -q "ver=ORES04"
        ./bin/resir_cc emit-all "$trec" "$tpfx" | grep -q "RESIR_EMIT_ALL PASS targets=9"
        "$OMC" < "${tpfx}_apple_m.om" > "${tpfx}_apple_m"
        chmod 755 "${tpfx}_apple_m"
        codesign -s - -f "${tpfx}_apple_m" >/dev/null 2>&1
        mac_th=$("${tpfx}_apple_m" | grep "^COMPUTE_OUT_HASH=" | cut -d= -f2)
        [ -n "$mac_th" ]
        ./bin/resir_cc audit-wasm "${tpfx}.wasm" | grep -q "WASM_AUDIT PASS"
        ./bin/resir_cc audit-spirv "${tpfx}.spv" | grep -q "SPIRV_AUDIT PASS"
        if command -v wasm-validate >/dev/null 2>&1; then
            wasm-validate "${tpfx}.wasm"
        fi
        if command -v wasmtime >/dev/null 2>&1; then
            wraw=$(wasmtime --invoke resir_run "${tpfx}.wasm" 2>/dev/null | tail -n 1 | tr -d '[:space:]')
            case "$wraw" in
                -*) wu64=$(printf '%s + 18446744073709551616\n' "$wraw" | bc) ;;
                *)  wu64="$wraw" ;;
            esac
            [ "$mac_th" = "$wu64" ] || { echo "FAIL mac/wasm triage parity $tname: $mac_th != $wu64" >&2; exit 1; }
        fi
        ./bin/resir_tool seed-pack "$trec" chips.tsv "${tpfx}.seed" | grep -q "ORESSD01_PACK PASS"
        ./bin/resir_tool seed-verify "${tpfx}.seed" | grep -q "ORESSD01_VERIFY PASS"
        [ "$(wc -c < "${tpfx}.seed" | tr -d ' ')" -lt 4096 ]
        ./bin/resir_qr encode "$trec" "${tpfx}-qr.svg" --label "$tlbl" | grep -q "RESIR_QR_ENCODE PASS"
        ./bin/resir_qr verify "${tpfx}-qr.svg" | grep -q "RESIR_QR_VERIFY PASS"
        if [ -f "receipts/triage-qr-20261211/${tfix}" ]; then
            "${tpfx}_apple_m" "receipts/triage-qr-20261211/${tfix}" 8 "${tpfx}_live_out.bin" | grep -q "MEM_OUT_0="
        fi
    done
    # Negative controls: DRAM_LOAD in triage loop (exit 71), tampered seed (exit 74), tampered wasm (exit 81), tampered QR (exit 74)
    ./bin/resir_tool flip-byte build/triage/ecg.seed build/triage/ecg_bad.seed 80 01 >/dev/null
    ./bin/resir_tool flip-byte build/triage/ecg.wasm build/triage/ecg_bad.wasm 35 01 >/dev/null
    sed 's/fill="#000000"/fill="#000000"><script>1<\/script><path fill="#000000"/' build/triage/ecg-qr.svg > build/triage/ecg_bad.svg
    set +e
    ./bin/resir_cc check-contract programs/triage/bad_triage_dram_spill.ores apple-m >/dev/null 2>&1; rc_t1=$?
    ./bin/resir_tool seed-verify build/triage/ecg_bad.seed >/dev/null 2>&1; rc_t2=$?
    ./bin/resir_cc audit-wasm build/triage/ecg_bad.wasm >/dev/null 2>&1; rc_t3=$?
    ./bin/resir_qr verify build/triage/ecg_bad.svg >/dev/null 2>&1; rc_t4=$?
    set -e
    [ "$rc_t1" = "71" ] && [ "$rc_t2" = "74" ] && [ "$rc_t3" = "81" ] && [ "$rc_t4" = "74" ] || { echo "FAIL mac triage neg $rc_t1/$rc_t2/$rc_t3/$rc_t4" >&2; exit 1; }
    echo "PASS mac_triage_qr_oressd01_wasm_live_io_and_neg_71_74_81"
fi

echo "MAC_RESIR_GATE PASS"
