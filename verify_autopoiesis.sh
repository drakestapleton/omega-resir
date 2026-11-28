#!/bin/sh
set -eu

# Pure POSIX /bin/sh unified autopoiesis gate for omega-resir (M1 + M2 + M3 + M4).
# Zero third-party runtimes, zero scratch writes outside build_autopoiesis/m4.

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$ROOT"

UPDATE_RECEIPTS="${AUTOPOIESIS_UPDATE_RECEIPTS:-0}"
while [ "$#" -gt 0 ]; do
    case "$1" in
        --update-receipts)
            UPDATE_RECEIPTS=1
            shift
            ;;
        *)
            echo "FAIL unknown argument: $1" >&2
            exit 2
            ;;
    esac
done

PIN_SPARK_OMC="85b84c6de85083e4d9d2368015c1ddcab3d863aada922be0e63d774dddf23134"
MV_GIT="${OMEGA_MV_GIT:-$HOME/git/omega-mv.git}"
CANON_MV="${OMEGA_MV_CANON:-$HOME/canon/omega-mv}"
TEST_KEY64="0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"

M4_BUILD="${AUTOPOIESIS_BUILD_DIR:-$ROOT/build_autopoiesis/m4}"
BIN_DIR="$M4_BUILD/bin"
SIB_DIR="$M4_BUILD/sib"
MV_DIR="$M4_BUILD/mv"
GATE_RUN="$M4_BUILD/gate_run"
RECEIPTS_OUT="${AUTOPOIESIS_RECEIPTS_DIR:-$M4_BUILD/receipts}"

cleanup_gate_run() {
    chmod -R u+rwX "$GATE_RUN" 2>/dev/null || true
    rm -rf "$GATE_RUN"
}
trap cleanup_gate_run EXIT INT TERM

rm -rf "$GATE_RUN"
mkdir -p "$M4_BUILD" "$BIN_DIR" "$SIB_DIR" "$MV_DIR" "$GATE_RUN" "$RECEIPTS_OUT"
if [ "$UPDATE_RECEIPTS" = "1" ]; then
    mkdir -p "$ROOT/receipts/autopoiesis"
fi

sha256_of() {
    sha256sum "$1" | awk '{print $1}'
}

echo "=== [1/7] Verify Pinned Spark omc, chips.tsv & Allowlisted omega-mv ==="
[ -d "$MV_GIT" ] || { echo "FAIL missing omega-mv git repo: $MV_GIT" >&2; exit 1; }
OMC="$M4_BUILD/omc-resir-pin"
git -C "$MV_GIT" show main:seed/out/omc > "$OMC"
chmod +x "$OMC"
OMC_SHA=$(sha256_of "$OMC")
[ "$OMC_SHA" = "$PIN_SPARK_OMC" ] || {
    echo "FAIL pinned omc sha256 mismatch: $OMC_SHA != $PIN_SPARK_OMC" >&2
    exit 1
}

for _mv_mod in \
    seed/ng/sha256.om \
    seed/ng/target/target_desc.om \
    om/encoder/bw_enc_sm121.om \
    gpu/nvidia/om/codegen/bw_hazard.om \
    seed/helix/hx_dec_ext.om \
    seed/helix/monk_check.om \
    gpu/intel/xe/isa.om \
    seed/ng/target/chips.tsv
do
    git -C "$MV_GIT" cat-file -e "main:$_mv_mod" || {
        echo "FAIL allowlisted module missing in omega-mv: $_mv_mod" >&2
        exit 1
    }
    git -C "$MV_GIT" show "main:$_mv_mod" > "$MV_DIR/$(basename "$_mv_mod")"
done

cmp -s "$ROOT/chips.tsv" "$MV_DIR/chips.tsv" || {
    echo "FAIL chips.tsv differs from pinned omega-mv main:seed/ng/target/chips.tsv" >&2
    exit 1
}
if [ -d "$CANON_MV/.git" ]; then
    _mv_dirty=$(git -C "$CANON_MV" status --porcelain 2>/dev/null || true)
    [ -z "$_mv_dirty" ] || {
        echo "FAIL omega-mv working tree has uncommitted edits" >&2
        exit 1
    }
fi

echo "=== [2/7] Compile M1-M4 Pure OM-2 Modules & Cross-Target a64macos ==="
compile_td_pair() {
    _src="$1"
    _out_elf="$2"
    _out_mac="$3"
    _base=$(basename "$_src" .om)
    {
        printf 'om2\n'
        cat "$MV_DIR/sha256.om" "$MV_DIR/target_desc.om" "$ROOT/$_src"
    } > "$GATE_RUN/${_base}_spark.om"
    "$OMC" < "$GATE_RUN/${_base}_spark.om" > "${_out_elf}.tmp"
    chmod +x "${_out_elf}.tmp"
    mv -f "${_out_elf}.tmp" "$_out_elf"
    file "$_out_elf" | grep -q "ELF 64-bit.*ARM aarch64"

    {
        printf 'target a64macos\nom2\n'
        cat "$MV_DIR/sha256.om" "$MV_DIR/target_desc.om" "$ROOT/$_src"
    } > "$GATE_RUN/${_base}_mac.om"
    "$OMC" < "$GATE_RUN/${_base}_mac.om" > "${_out_mac}.tmp"
    mv -f "${_out_mac}.tmp" "$_out_mac"
    file "$_out_mac" | grep -q "Mach-O 64-bit arm64"
}

compile_td_pair "resir_capgraph.om" "$BIN_DIR/resir_capgraph" "$M4_BUILD/resir_capgraph.macho"
compile_td_pair "resir_evolve.om" "$BIN_DIR/resir_evolve" "$M4_BUILD/resir_evolve.macho"
compile_td_pair "resir_baremetal.om" "$BIN_DIR/resir_baremetal" "$M4_BUILD/resir_baremetal.macho"
compile_td_pair "resir_r3_proof.om" "$BIN_DIR/resir_r3_proof" "$M4_BUILD/resir_r3_proof.macho"
cp "$BIN_DIR/resir_r3_proof" "$M4_BUILD/resir_r3_proof"
chmod +x "$M4_BUILD/resir_r3_proof"

# Verify resir_r3_proof.om also compiles standalone with sha256.om alone
{
    printf 'om2\n'
    cat "$MV_DIR/sha256.om" "$ROOT/resir_r3_proof.om"
} > "$GATE_RUN/r3_notd.om"
"$OMC" < "$GATE_RUN/r3_notd.om" > "$GATE_RUN/resir_r3_proof_notd"
file "$GATE_RUN/resir_r3_proof_notd" | grep -q "ELF 64-bit.*ARM aarch64"

# Recompile M3 target a64efi payload & verify determinism vs baremetal_artifacts/BOOTAA64.EFI
"$OMC" < "$ROOT/resir_efi_payload.om" > "$BIN_DIR/BOOTAA64.EFI"
"$OMC" < "$ROOT/resir_efi_payload.om" > "$GATE_RUN/BOOTAA64_2.EFI"
cmp -s "$BIN_DIR/BOOTAA64.EFI" "$GATE_RUN/BOOTAA64_2.EFI"
cmp -s "$BIN_DIR/BOOTAA64.EFI" "$ROOT/baremetal_artifacts/BOOTAA64.EFI"

echo "=== [3/7] Compile 5-Pillar Sibling Tools in Isolation ==="
compile_from_main() {
    _out="$1"
    shift
    {
        printf 'om2\n'
        for _part in "$@"; do
            case "$_part" in
                mv:*) cat "$MV_DIR/${_part#mv:}" ;;
                main:*) git -C "$ROOT" show "main:${_part#main:}" ;;
            esac
        done
    } > "$GATE_RUN/$(basename "$_out").om"
    "$OMC" < "$GATE_RUN/$(basename "$_out").om" > "${_out}.tmp"
    chmod +x "${_out}.tmp"
    mv -f "${_out}.tmp" "$_out"
}

compile_from_main "$SIB_DIR/resir_cc" \
    mv:sha256.om mv:target_desc.om mv:bw_enc_sm121.om \
    main:resir_cc.om main:resir_ores3.om main:resir_rv64.om main:resir_xe.om main:resir_sm121.om
compile_from_main "$SIB_DIR/resir_tool" mv:sha256.om main:resir_tool.om
compile_from_main "$SIB_DIR/resir_capsule" mv:sha256.om main:resir_capsule.om
compile_from_main "$SIB_DIR/resir_live" mv:sha256.om main:resir_live.om
compile_from_main "$SIB_DIR/resir_memo" mv:sha256.om main:resir_memo.om
compile_from_main "$SIB_DIR/resir_timetravel" mv:sha256.om main:resir_timetravel.om
compile_from_main "$SIB_DIR/resir_omtn" mv:sha256.om main:resir_omtn.om
compile_from_main "$SIB_DIR/monk_check" mv:sha256.om mv:bw_hazard.om mv:hx_dec_ext.om mv:monk_check.om
"$OMC" < "$MV_DIR/isa.om" > "$SIB_DIR/intel_xe_isa"
chmod +x "$SIB_DIR/intel_xe_isa"

echo "=== [4/7] M1 OMCG01 & R3 Capability Composition Gate ==="
"$BIN_DIR/resir_capgraph" compose "$ROOT/programs/cap_valid_pipeline.omcg" "$GATE_RUN/cap_valid.proof" > "$GATE_RUN/m1_ok.log"
"$BIN_DIR/resir_capgraph" verify "$GATE_RUN/cap_valid.proof" > "$GATE_RUN/m1_ok_v.log"
"$BIN_DIR/resir_capgraph" compose "$ROOT/programs/r3_pipeline.omcg" "$GATE_RUN/r3_pipe.proof" > "$GATE_RUN/r3_cg.log"
"$BIN_DIR/resir_capgraph" verify "$GATE_RUN/r3_pipe.proof" > "$GATE_RUN/r3_cg_v.log"

for _neg in \
    programs/cap_neg_power_budget.omcg \
    programs/cap_neg_ram_budget.omcg \
    programs/cap_neg_sem_mismatch.omcg \
    programs/cap_neg_domain_overlap.omcg
do
    set +e
    "$BIN_DIR/resir_capgraph" compose "$ROOT/$_neg" "$GATE_RUN/neg.proof" > "$GATE_RUN/neg.log" 2>&1
    _nrc=$?
    set -e
    [ "$_nrc" -ne 0 ] || { echo "FAIL M1 negative control succeeded unexpectedly: $_neg" >&2; exit 1; }
done

echo "=== [5/7] M2 OMEV01 Selftest & 5-Pillar Sibling Interop ==="
"$BIN_DIR/resir_evolve" selftest "$GATE_RUN/ev_st" > "$GATE_RUN/m2_st.log"
grep -q "OMEV01_SELFTEST PASS" "$GATE_RUN/m2_st.log"

mkdir -p "$GATE_RUN/interop"
"$BIN_DIR/resir_evolve" synth-fault power "$GATE_RUN/interop/pw.omef" > "$GATE_RUN/interop/sy.log"
"$SIB_DIR/resir_timetravel" replay "$GATE_RUN/interop/pw.omef" > "$GATE_RUN/interop/tt.log"
"$BIN_DIR/resir_evolve" evolve "$GATE_RUN/interop/pw.omef" "$ROOT/programs/evolve_base.ores" \
    "$GATE_RUN/interop/memo.omem" "$TEST_KEY64" "$GATE_RUN/interop/out" > "$GATE_RUN/interop/ev.log"
"$SIB_DIR/resir_live" verify-proof "$GATE_RUN/interop/out.omsp" > "$GATE_RUN/interop/lv.log"
"$SIB_DIR/resir_memo" verify "$GATE_RUN/interop/memo.omem" > "$GATE_RUN/interop/mm.log"
"$SIB_DIR/resir_tool" seed-verify "$GATE_RUN/interop/out.seed" > "$GATE_RUN/interop/sd.log"
"$SIB_DIR/resir_omtn" inspect "$GATE_RUN/interop/out.omtn" > "$GATE_RUN/interop/ot.log"
"$SIB_DIR/resir_cc" --chips "$ROOT/chips.tsv" emit sm121 "$GATE_RUN/interop/out_guarded.ores" \
    "$GATE_RUN/interop/sm.sass" "$GATE_RUN/interop/sm.hxp1" > "$GATE_RUN/interop/cc_sm.log"
"$SIB_DIR/monk_check" "$GATE_RUN/interop/sm.sass" "$GATE_RUN/interop/sm.sass" "$GATE_RUN/interop/sm.hxp1" > "$GATE_RUN/interop/mk.log"
grep -q "MONK PASS .* hazards=0" "$GATE_RUN/interop/mk.log"
"$SIB_DIR/resir_cc" --chips "$ROOT/chips.tsv" emit intel-xe2 "$GATE_RUN/interop/out_guarded.ores" \
    "$GATE_RUN/interop/xe.bin" > "$GATE_RUN/interop/cc_xe.log"
"$SIB_DIR/intel_xe_isa" check "$GATE_RUN/interop/xe.bin" > "$GATE_RUN/interop/xe_chk.log"

echo "=== [6/7] M3 Bare-Metal Honesty & M4 Real-World R3 Proof ==="
"$BIN_DIR/resir_baremetal" verify-efi "$ROOT/baremetal_artifacts/BOOTAA64.EFI" > "$GATE_RUN/m3_vefi.log"
mkdir -p "$GATE_RUN/bm_bundle"
"$BIN_DIR/resir_baremetal" emit-bundle "$GATE_RUN/bm_bundle" "$ROOT/programs/evolve_base.ores" > "$GATE_RUN/m3_bun.log"
"$BIN_DIR/resir_baremetal" verify-efi "$GATE_RUN/bm_bundle/BOOTAA64.EFI" > "$GATE_RUN/m3_bvefi.log"
"$SIB_DIR/resir_capsule" inspect "$GATE_RUN/bm_bundle/capsule.omcaps" > "$GATE_RUN/m3_cap.log"
if [ -d /sys/bus/pci/devices/000f:01:00.0 ]; then
    "$BIN_DIR/resir_baremetal" check-gpu-honesty /sys/bus/pci/devices/000f:01:00.0 > "$GATE_RUN/m3_pci.log"
    grep -q "gpu_silicon=NOT_RUN" "$GATE_RUN/m3_pci.log"
fi

mkdir -p "$GATE_RUN/r3_cold" "$GATE_RUN/r3_warm" "$GATE_RUN/r3_hot" "$GATE_RUN/r3_ev"
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/r3_memo.omem" "$GATE_RUN/r3_cold" > "$GATE_RUN/r3_cold.log"
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/r3_memo.omem" "$GATE_RUN/r3_warm" > "$GATE_RUN/r3_warm.log"
printf '91500\n' > "$GATE_RUN/hot.temp"
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/r3_memo.omem" "$GATE_RUN/r3_hot" --thermal-file "$GATE_RUN/hot.temp" > "$GATE_RUN/r3_hot.log"

grep -q "gpu_silicon=NOT_RUN" "$GATE_RUN/r3_cold/r3_proof_receipt.txt"
grep -q "0\.00 ms" "$GATE_RUN/r3_warm/r3_proof_receipt.txt"
grep -q "omem_cache_hit=1" "$GATE_RUN/r3_warm/r3_proof_receipt.txt"
grep -q "thermal_mc=91500" "$GATE_RUN/r3_hot/r3_proof_receipt.txt"
grep -q "adapted_power_mw=12000" "$GATE_RUN/r3_hot/r3_proof_receipt.txt"
grep -q "adapted_quant=BIT1" "$GATE_RUN/r3_hot/r3_proof_receipt.txt"

"$BIN_DIR/resir_baremetal" check-gpu-honesty "$GATE_RUN/r3_cold/r3_proof_receipt.txt" > "$GATE_RUN/r3_gh.log"
sed 's/gpu_silicon=NOT_RUN/gpu_silicon=PASS/g' "$GATE_RUN/r3_cold/r3_proof_receipt.txt" > "$GATE_RUN/r3_forged.txt"
set +e
"$BIN_DIR/resir_baremetal" check-gpu-honesty "$GATE_RUN/r3_forged.txt" > "$GATE_RUN/r3_gh_bad.log" 2>&1
_rc_gh=$?
set -e
[ "$_rc_gh" -ne 0 ] || { echo "FAIL forged gpu_silicon=PASS was not rejected" >&2; exit 1; }

# Cross-pillar verification on M4 outputs
"$BIN_DIR/resir_evolve" verify-proof "$GATE_RUN/r3_cold/r3_proof.omsp" > "$GATE_RUN/r3_vsp.log"
"$BIN_DIR/resir_evolve" verify-omef "$GATE_RUN/r3_cold/r3_trace.omef" > "$GATE_RUN/r3_vef.log"
"$BIN_DIR/resir_evolve" verify-vaccine "$GATE_RUN/r3_cold/r3_vaccine.omtn" "$TEST_KEY64" "$GATE_RUN/r3_memo.omem" > "$GATE_RUN/r3_vv.log"
"$SIB_DIR/resir_tool" seed-verify "$GATE_RUN/r3_cold/r3_vaccine.seed" > "$GATE_RUN/r3_vsd.log"
"$SIB_DIR/resir_cc" --chips "$ROOT/chips.tsv" verify-weights "$GATE_RUN/r3_cold/r3_weights.omwt" > "$GATE_RUN/r3_vwt_cold.log"
"$SIB_DIR/resir_cc" --chips "$ROOT/chips.tsv" verify-weights "$GATE_RUN/r3_warm/r3_weights.omwt" > "$GATE_RUN/r3_vwt_warm.log"
"$SIB_DIR/resir_cc" --chips "$ROOT/chips.tsv" verify-weights "$GATE_RUN/r3_hot/r3_weights.omwt" > "$GATE_RUN/r3_vwt_hot.log"
"$BIN_DIR/resir_evolve" evolve "$GATE_RUN/r3_cold/r3_trace.omef" "$ROOT/programs/evolve_base.ores" \
    "$GATE_RUN/r3_ev/memo.omem" "$TEST_KEY64" "$GATE_RUN/r3_ev/res" > "$GATE_RUN/r3_ev.log"

# M4 negative controls
mkdir -p "$GATE_RUN/r3_neg_out" "$GATE_RUN/r3_preval_out"
printf 'BADMEM\000\000' > "$GATE_RUN/bad.omem"
dd if=/dev/zero bs=1 count=72 >> "$GATE_RUN/bad.omem" 2>/dev/null
printf 'not_a_temp\n' > "$GATE_RUN/bad.temp"
: > "$GATE_RUN/empty_chips.tsv"
dd if=/dev/zero bs=1024 count=65 2>/dev/null | tr '\0' 'a' > "$GATE_RUN/big_chips.tsv"
printf '# comment only\nid\tvendor\tname\n' > "$GATE_RUN/zero_row_chips.tsv"
printf 'grace-x925\tNV\000IDIA\tGrace-X925\t0\t1\tarm64-linux\t30\t32\t0\t4\t64\t2048\t4\t399\ts\n' > "$GATE_RUN/nul_row_chips.tsv"
printf '# comment\000pad\ngrace-x925\tNVIDIA\tGrace-X925\t0\t1\tarm64-linux\t30\t32\t0\t4\t64\t2048\t4\t399\ts\n' > "$GATE_RUN/nul_cmt_chips.tsv"
set +e
"$BIN_DIR/resir_r3_proof" run > "$GATE_RUN/n1.log" 2>&1; _n1=$?
"$BIN_DIR/resir_r3_proof" badsub "$GATE_RUN/m.omem" "$GATE_RUN/r3_neg_out" > "$GATE_RUN/n2.log" 2>&1; _n2=$?
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/bad.omem" "$GATE_RUN/r3_neg_out" > "$GATE_RUN/n3.log" 2>&1; _n3=$?
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/m.omem" "$GATE_RUN/missing_dir/sub" > "$GATE_RUN/n4.log" 2>&1; _n4=$?
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/m.omem" "$GATE_RUN/r3_neg_out" --thermal-file "$GATE_RUN/bad.temp" > "$GATE_RUN/n5.log" 2>&1; _n5=$?
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/m_ch1.omem" "$GATE_RUN/r3_neg_out" --chips "$GATE_RUN/no_such_chips.tsv" > "$GATE_RUN/n6.log" 2>&1; _n6=$?
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/m_ch2.omem" "$GATE_RUN/r3_neg_out" --chips "$GATE_RUN/empty_chips.tsv" > "$GATE_RUN/n7.log" 2>&1; _n7=$?
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/m_ch3.omem" "$GATE_RUN/r3_neg_out" --chips "$GATE_RUN/big_chips.tsv" > "$GATE_RUN/n8.log" 2>&1; _n8=$?
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/m_ch4.omem" "$GATE_RUN/r3_neg_out" --chips "$GATE_RUN/zero_row_chips.tsv" > "$GATE_RUN/n9.log" 2>&1; _n9=$?
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/m_ch5.omem" "$GATE_RUN/r3_neg_out" --chips "$GATE_RUN/nul_row_chips.tsv" > "$GATE_RUN/n10.log" 2>&1; _n10=$?
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/m_ch6.omem" "$GATE_RUN/r3_neg_out" --chips "$GATE_RUN/nul_cmt_chips.tsv" > "$GATE_RUN/n11.log" 2>&1; _n11=$?
set -e
[ "$_n1" -ne 0 ] && [ "$_n2" -ne 0 ] && [ "$_n3" -ne 0 ] && [ "$_n4" -ne 0 ] && [ "$_n5" -ne 0 ] && \
[ "$_n6" -ne 0 ] && [ "$_n7" -ne 0 ] && [ "$_n8" -ne 0 ] && [ "$_n9" -ne 0 ] && [ "$_n10" -ne 0 ] && [ "$_n11" -ne 0 ] || {
    echo "FAIL M4 negative control returned 0 ($_n1,$_n2,$_n3,$_n4,$_n5,$_n6,$_n7,$_n8,$_n9,$_n10,$_n11)" >&2
    exit 1
}

# Regression: pre-validation & failure-atomicity probes must not mutate memo.omem or any of the 7 output files
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/preval.omem" "$GATE_RUN/r3_preval_out" --chips "$ROOT/chips.tsv" > "$GATE_RUN/preval_ok.log"
cp "$GATE_RUN/preval.omem" "$GATE_RUN/preval_before.omem"
mkdir -p "$GATE_RUN/r3_preval_bak"
cp "$GATE_RUN/r3_preval_out/"* "$GATE_RUN/r3_preval_bak/"

assert_preval_unchanged() {
    _tag="$1"
    cmp -s "$GATE_RUN/preval.omem" "$GATE_RUN/preval_before.omem" || {
        echo "FAIL $_tag mutated pre-existing memo.omem" >&2
        exit 1
    }
    for _af in r3_trace.omef r3_proof.omsp r3_guarded.ores r3_weights.omwt r3_vaccine.seed r3_vaccine.omtn r3_proof_receipt.txt; do
        cmp -s "$GATE_RUN/r3_preval_out/$_af" "$GATE_RUN/r3_preval_bak/$_af" || {
            echo "FAIL $_tag truncated or mutated pre-existing $_af" >&2
            exit 1
        }
    done
    _left_tmp=$(ls -A "$GATE_RUN/r3_preval_out" | grep '\.r3tmp$' || true)
    [ -z "$_left_tmp" ] || {
        echo "FAIL $_tag left temporary staging file(s): $_left_tmp" >&2
        exit 1
    }
    [ ! -e "$GATE_RUN/preval.omem.r3tmp" ] || {
        echo "FAIL $_tag left preval.omem.r3tmp" >&2
        exit 1
    }
}

set +e
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/preval.omem" "$GATE_RUN/r3_preval_out" --chips "$GATE_RUN/no_such_chips.tsv" --thermal-file "$GATE_RUN/hot.temp" > "$GATE_RUN/preval_f1.log" 2>&1
_pf1=$?
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/preval.omem" "$GATE_RUN/r3_preval_out" --chips "$GATE_RUN/nul_row_chips.tsv" --thermal-file "$GATE_RUN/hot.temp" > "$GATE_RUN/preval_f2.log" 2>&1
_pf2=$?
set -e
[ "$_pf1" -ne 0 ] && [ "$_pf2" -ne 0 ] || {
    echo "FAIL pre-validation failure check returned 0 ($_pf1,$_pf2)" >&2
    exit 1
}
assert_preval_unchanged "_pf1/_pf2"

chmod 444 "$GATE_RUN/preval.omem"
set +e
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/preval.omem" "$GATE_RUN/r3_preval_out" --thermal-file "$GATE_RUN/hot.temp" > "$GATE_RUN/preval_f3.log" 2>&1
_pf3=$?
set -e
chmod 644 "$GATE_RUN/preval.omem"
[ "$_pf3" -ne 0 ] || { echo "FAIL _pf3 (chmod 444 memo.omem cache miss) returned 0" >&2; exit 1; }
assert_preval_unchanged "_pf3"

set +e
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/no_such_dir/memo.omem" "$GATE_RUN/r3_preval_out" --thermal-file "$GATE_RUN/hot.temp" > "$GATE_RUN/preval_f4.log" 2>&1
_pf4=$?
set -e
[ "$_pf4" -ne 0 ] || { echo "FAIL _pf4 (missing memo parent dir) returned 0" >&2; exit 1; }
[ ! -e "$GATE_RUN/no_such_dir" ] || { echo "FAIL _pf4 created no_such_dir" >&2; exit 1; }
assert_preval_unchanged "_pf4"

chmod 444 "$GATE_RUN/r3_preval_out/r3_trace.omef"
set +e
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/preval.omem" "$GATE_RUN/r3_preval_out" --thermal-file "$GATE_RUN/hot.temp" > "$GATE_RUN/preval_f5.log" 2>&1
_pf5=$?
set -e
chmod 644 "$GATE_RUN/r3_preval_out/r3_trace.omef"
[ "$_pf5" -ne 0 ] || { echo "FAIL _pf5 (chmod 444 r3_trace.omef) returned 0" >&2; exit 1; }
assert_preval_unchanged "_pf5"

chmod 555 "$GATE_RUN/r3_preval_out"
set +e
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/preval.omem" "$GATE_RUN/r3_preval_out" --thermal-file "$GATE_RUN/hot.temp" > "$GATE_RUN/preval_f6.log" 2>&1
_pf6=$?
set -e
chmod 755 "$GATE_RUN/r3_preval_out"
[ "$_pf6" -ne 0 ] || { echo "FAIL _pf6 (chmod 555 out_dir) returned 0" >&2; exit 1; }
assert_preval_unchanged "_pf6"

chmod 200 "$GATE_RUN/preval.omem"
set +e
"$BIN_DIR/resir_r3_proof" run "$GATE_RUN/preval.omem" "$GATE_RUN/r3_preval_out" --thermal-file "$GATE_RUN/hot.temp" > "$GATE_RUN/preval_f7.log" 2>&1
_pf7=$?
set -e
chmod 644 "$GATE_RUN/preval.omem"
[ "$_pf7" -ne 0 ] || { echo "FAIL _pf7 (chmod 200 memo.omem) returned 0" >&2; exit 1; }
assert_preval_unchanged "_pf7"

cp "$GATE_RUN/r3_cold/r3_proof_receipt.txt" "$RECEIPTS_OUT/r3_proof_receipt.txt"
cp "$GATE_RUN/r3_warm/r3_proof_receipt.txt" "$RECEIPTS_OUT/r3_warm_receipt.txt"
cp "$GATE_RUN/r3_hot/r3_proof_receipt.txt" "$RECEIPTS_OUT/r3_brownout_receipt.txt"
if [ "$UPDATE_RECEIPTS" = "1" ]; then
    cp "$RECEIPTS_OUT/r3_proof_receipt.txt" "$ROOT/receipts/autopoiesis/r3_proof_receipt.txt"
    cp "$RECEIPTS_OUT/r3_warm_receipt.txt" "$ROOT/receipts/autopoiesis/r3_warm_receipt.txt"
    cp "$RECEIPTS_OUT/r3_brownout_receipt.txt" "$ROOT/receipts/autopoiesis/r3_brownout_receipt.txt"
fi

echo "=== [7/7] Purity, Zero-Scratch-Prefix, & Zero-Collision Checks ==="
_b01=$(printf 'py%s' 'thon')
_b02=$(printf 'py%s3' 'thon')
_b03=$(printf 'no%sjs' 'de')
_b04=$(printf 'n%s' 'pm')
_b05=$(printf '<scr%s' 'ipt')
_b06=$(printf '<ht%s' 'ml')
_b07=$(printf 'javas%s' 'cript')
_b08=$(printf 'types%s' 'cript')
_b09=$(printf 'elec%s' 'tron')
_b10=$(printf 'chrom%s' 'ium')
_b11=$(printf 'web%s' 'view')
_b12=$(printf 'WebAssem%s' 'bly')
_b13=$(printf 'ht%ss?://' 'tp')
_b14=$(printf 'local%s:' 'host')
_b15=$(printf 'cu%s' 'rl')
_b16=$(printf 'JSON-%s' 'RPC')
_b17=$(printf 'fas%s' 'tapi')
_b18=$(printf 'fl%sk' 'as')
_b19=$(printf 'g%s' 'cc')
_b20=$(printf 'g%s' '\+\+')
_b21=$(printf 'cla%s' 'ng')
_b22=$(printf 'rus%s' 'tc')
_b23=$(printf 'car%s' 'go')
_b24=$(printf 'll%s' 'vm')
_b25=$(printf 'ml%s' 'ir')
_b26=$(printf 'nv%s' 'cc')
_b27=$(printf 'ptx%s' 'as')
_b28=$(printf 'doc%s' 'ker')
_b29=$(printf '#inc%s <' 'lude')
_b30=$(printf 'Anthro%s' 'pic')
_b31=$(printf 'Clau%s' 'de')
_b32=$(printf 'Opus %s' '5\.5')
_b33=$(printf 'git%s\.com' 'hub')
_purity_re="($_b02|$_b01|$_b03|\<$_b04\>|$_b05|$_b06|$_b07|$_b08|$_b09|$_b10|$_b11|$_b12|$_b13|$_b14|\<$_b15\>|$_b16|$_b17|$_b18|\<$_b19\>|$_b20|\<$_b21\>|\<$_b22\>|\<$_b23\>|$_b24|$_b25|$_b26|$_b27|\<$_b28\>|$_b29|$_b30|$_b31|$_b32|$_b33)"
_tmp_lit=$(printf '/tm%s' 'p')

for _f in \
    "$ROOT/resir_capgraph.om" "$ROOT/resir_evolve.om" \
    "$ROOT/resir_baremetal.om" "$ROOT/resir_efi_payload.om" \
    "$ROOT/resir_r3_proof.om" "$ROOT/verify_autopoiesis.sh" \
    "$ROOT"/programs/cap_*.ores "$ROOT"/programs/cap_*.omcg \
    "$ROOT"/programs/evolve_*.ores "$ROOT"/programs/r3_*.ores "$ROOT"/programs/r3_*.omcg \
    "$ROOT"/receipts/autopoiesis/*.txt \
    "$RECEIPTS_OUT"/*.txt
do
    [ -f "$_f" ] || continue
    if grep -En "(^|[^[:alnum:]_-])${_tmp_lit}(/|[\"'\''[:space:]]|$)" "$_f" >/dev/null 2>&1; then
        echo "FAIL forbidden scratch prefix in $_f" >&2
        exit 1
    fi
    if grep -Eni "$_purity_re" "$_f" >/dev/null 2>&1; then
        _hit=$(awk -v expat="($_b13|$_b14|$_b05|#inc)" '
            {
                is_c = ($0 ~ /^[[:space:]]*(#|note )/ && $0 !~ /^#!/)
                is_d = ($0 ~ /(Zero|zero|No |NO |never|banned|prohibit|forbid)/)
                if (!(is_c && is_d && tolower($0) !~ expat && $0 !~ /^#\!\//)) print NR ":" $0
            }' "$_f" | grep -Ei "$_purity_re" | head -n 1 || true)
        [ -z "$_hit" ] || { echo "FAIL banned tech token in $_f: $_hit" >&2; exit 1; }
    fi
done

# Zero file collisions against main and all sibling swarm-* worktrees
_mb=$(git -C "$ROOT" merge-base HEAD main 2>/dev/null || git -C "$ROOT" rev-parse HEAD)
_ours=$( {
    git -C "$ROOT" diff --name-only "$_mb"
    git -C "$ROOT" diff --name-only
    git -C "$ROOT" diff --name-only --cached
    git -C "$ROOT" ls-files --others --exclude-standard
} | sort -u )

_main_files=$(git -C "$ROOT" diff --name-only "$_mb"..main 2>/dev/null || true)
_wt_paths=$(git -C "$ROOT" worktree list --porcelain | sed -n 's/^worktree //p')

for _p in $_ours; do
    case "$_p" in
        AGENTS.md|README.md|SOVEREIGNTY.md|chips.tsv|.gitignore|\
        resir_cc.om|resir_ores3.om|resir_bk_legacy.om|resir_live.om|\
        resir_memo.om|resir_timetravel.om|resir_omtn.om|resir_run_linux.om|\
        resir_capsule.om|resir_tool.om|resir_rv64.om|resir_sm121.om|\
        resir_xe.om|resir_hud.om|resir_timer.om|verify_mac.sh|verify_spark.sh|\
        docs/*|assets/*|proofs/*)
            echo "FAIL protected path modified/created: $_p" >&2
            exit 1
            ;;
        receipts/autopoiesis/*) ;;
        receipts/*)
            echo "FAIL protected receipt path modified/created: $_p" >&2
            exit 1
            ;;
    esac
    for _mp in $_main_files; do
        if [ "$_p" = "$_mp" ]; then
            echo "FAIL collision with main branch file: $_p" >&2
            exit 1
        fi
    done
    for _wt in $_wt_paths; do
        case "$_wt" in
            */swarm-*)
                _sf=$(git -C "$_wt" diff --name-only "$_mb"..HEAD 2>/dev/null || true)
                for _sp in $_sf; do
                    if [ "$_p" = "$_sp" ]; then
                        echo "FAIL collision with sibling worktree $_wt: $_p" >&2
                        exit 1
                    fi
                done
                ;;
        esac
    done
done

{
    printf 'OMEGA_RESIR_UNIFIED_AUTOPOIESIS_GATE_RECEIPT_V1\n'
    printf 'pinned_omc_sha256=%s\n' "$OMC_SHA"
    printf 'chips_tsv_sha256=%s\n' "$(sha256_of "$ROOT/chips.tsv")"
    printf 'resir_capgraph_sha256=%s\n' "$(sha256_of "$BIN_DIR/resir_capgraph")"
    printf 'resir_evolve_sha256=%s\n' "$(sha256_of "$BIN_DIR/resir_evolve")"
    printf 'resir_baremetal_sha256=%s\n' "$(sha256_of "$BIN_DIR/resir_baremetal")"
    printf 'resir_r3_proof_sha256=%s\n' "$(sha256_of "$M4_BUILD/resir_r3_proof")"
    printf 'bootaa64_efi_sha256=%s\n' "$(sha256_of "$BIN_DIR/BOOTAA64.EFI")"
    printf 'resir_capgraph_macho_sha256=%s\n' "$(sha256_of "$M4_BUILD/resir_capgraph.macho")"
    printf 'resir_evolve_macho_sha256=%s\n' "$(sha256_of "$M4_BUILD/resir_evolve.macho")"
    printf 'resir_baremetal_macho_sha256=%s\n' "$(sha256_of "$M4_BUILD/resir_baremetal.macho")"
    printf 'resir_r3_proof_macho_sha256=%s\n' "$(sha256_of "$M4_BUILD/resir_r3_proof.macho")"
    printf 'a64macos_exec=NOT_RUN_ON_LINUX_HOST\n'
    printf 'm1_capgraph=PASS\n'
    printf 'm2_evolve_and_5pillar_interop=PASS\n'
    printf 'm3_baremetal_efi_and_honesty=PASS\n'
    printf 'm4_r3_proof_cold_warm_brownout=PASS\n'
    printf 'purity_and_zero_collision=PASS\n'
    printf 'gpu_silicon=NOT_RUN\n'
    printf 'AUTOPOIESIS_GATE=PASS\n'
} > "$RECEIPTS_OUT/unified_gate_receipt.txt"
if [ "$UPDATE_RECEIPTS" = "1" ]; then
    cp "$RECEIPTS_OUT/unified_gate_receipt.txt" "$ROOT/receipts/autopoiesis/unified_gate_receipt.txt"
fi

echo "AUTOPOIESIS_GATE PASS"
