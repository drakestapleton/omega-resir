#!/bin/sh
set -eu

ROOT=/Users/drakestapleton/workspace/omega-resir
MV=/Users/drakestapleton/workspace/omega-mv
OMC="$HOME/.local/bin/omc"
PIN_MAC_OMC="68a590c37dfb1ec37a183f0032e02db1570db299266f574f65556edfc70feb9c"

cd "$ROOT"
mkdir -p bin build receipts assets docs/evidence

actual_omc=$(shasum -a 256 "$OMC" | awk '{print $1}')
if [ "$actual_omc" != "$PIN_MAC_OMC" ]; then
    echo "FAIL macOS omc sha256 mismatch: $actual_omc" >&2
    exit 1
fi

# Build pure seeded-OM-2 resir_cc compiler (Apple Silicon Mach-O)
{
    printf 'target a64macos\nom2\n'
    cat "$MV/seed/ng/sha256.om" "$MV/seed/ng/target/target_desc.om" "$MV/om/encoder/bw_enc_sm121.om" resir_cc.om
} > build/resir_cc_mac.om

"$OMC" < build/resir_cc_mac.om > bin/resir_cc.unsigned
cp bin/resir_cc.unsigned bin/resir_cc
chmod 755 bin/resir_cc
codesign -s - -f bin/resir_cc >/dev/null 2>&1
resir_bytes=$(wc -c < bin/resir_cc | tr -d ' ')
echo "PASS mac_resir_cc bytes=$resir_bytes sha256=$(shasum -a 256 bin/resir_cc.unsigned | awk '{print $1}')"

# 1. Print full 24-target physical contract matrix from editable chips.tsv
./bin/resir_cc matrix programs/sovereign_brain.ores > receipts/target_matrix_24.txt
cp receipts/target_matrix_24.txt receipts/target_matrix.txt

# 2. Emit & compile sovereign_brain.ores for Apple Silicon (a64macos) + 5-trial timing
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

# 3. Emit Intel Xe2, RISC-V RV64, Blackwell SM121, and Portable OSC IR v1 on MacBook
./bin/resir_cc emit intel-xe2 programs/sovereign_brain.ores build/mac_intel_xe2.bin > receipts/mac_emit_xe2.txt
./bin/resir_cc emit rv64-rvv programs/sovereign_brain.ores build/mac_brain_rv64.elf > receipts/mac_emit_rv64.txt
./bin/resir_cc emit sm121 programs/sovereign_brain.ores build/mac_sm121.sass build/mac_sm121.hxp1 > receipts/mac_emit_sm121.txt
./bin/resir_cc emit wasm-universal programs/sovereign_brain.ores build/brain_portable.unit.om > receipts/mac_emit_portable.txt
{ printf 'ir\n'; cat build/brain_portable.unit.om; } | "$OMC" > build/brain_portable_mac.ir
echo "PASS mac_multi_target_emit_4_more_backends"

# 4. Negative Control 1: DRAM_LOAD inside resident loop -> compile refusal exit 71
set +e
./bin/resir_cc emit apple-m programs/bad_swap_in_loop.ores build/bad1.om > /dev/null 2> receipts/neg1_swap_loop.txt
rc1=$?
set -e
[ "$rc1" = "71" ] || { echo "FAIL neg1: got $rc1" >&2; exit 1; }
echo "PASS neg1_swap_in_loop_exit=$rc1"

# 5. Negative Control 2: REQ_SMEM 98304 passes sm121 & intel-xe2, refuses amd-strix-halo exit 72
./bin/resir_cc check-contract programs/bad_over_smem.ores sm121 > /dev/null
./bin/resir_cc check-contract programs/bad_over_smem.ores intel-xe2 > /dev/null
set +e
./bin/resir_cc check-contract programs/bad_over_smem.ores amd-strix-halo > /dev/null 2> receipts/neg2_over_smem.txt
rc2=$?
set -e
[ "$rc2" = "72" ] || { echo "FAIL neg2: got $rc2" >&2; exit 1; }
echo "PASS neg2_over_smem_strix_halo_exit=$rc2"

# 6. Negative Control 3: REQ_REGS 48 passes sm121 & intel-xe2, refuses intel-x64 & x64-linux exit 72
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

# 7. Negative Control 4: 1-bit reverse Feistel mutant -> OM-2 Trap 10 ENSURES exit 110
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

# 8. Maintainer Zero-Recompile Control: add future-chip-2030 row to temp TSV without touching resir_cc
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

# 9. If Spark WASM artifact already exists, benchmark it natively on Apple Silicon Node (5 trials)
if [ -f receipts/brain_universal.wasm ] && command -v node >/dev/null 2>&1; then
    node -e '
const fs = require("fs");
const bytes = fs.readFileSync("receipts/brain_universal.wasm");
(async () => {
  const { instance } = await WebAssembly.instantiate(bytes);
  const ex = instance.exports;
  const times = [];
  let revErr = -1n, revAv = -1n;
  const h = [];
  for (let t = 0; t < 5; t++) {
    const t0 = process.hrtime.bigint();
    revErr = ex.rev_err(10000n);
    revAv = ex.rev_av(10000n);
    const cur = [];
    for (let i = 0n; i < 8n; i++) cur.push(Number(ex.f_hdist(i)));
    const t1 = process.hrtime.bigint();
    times.push(Number(t1 - t0));
    if (t === 0) h.push(...cur);
  }
  const exp = [363, 378, 364, 399, 361, 385, 375, 369];
  if (revErr !== 0n) process.exit(2);
  if (JSON.stringify(h) !== JSON.stringify(exp)) process.exit(3);
  console.log("WASM_MAC_VERIFY PASS rev_err=" + revErr + " avalanche_256b=" + revAv + " hdist=" + JSON.stringify(h));
  times.forEach((ns, i) => console.log("trial=" + (i + 1) + " target=wasm-mac-node timing_ns=" + ns));
})();
' > receipts/mac_wasm_run.txt
    echo "PASS mac_wasm_node_5_trials"
fi

echo "MAC_RESIR_GATE PASS"
