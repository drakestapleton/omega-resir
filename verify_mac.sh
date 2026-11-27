#!/bin/sh
set -eu

ROOT=/Users/drakestapleton/workspace/omega-resir
MV=/Users/drakestapleton/workspace/omega-mv
OMC="$HOME/.local/bin/omc"
PIN_MAC_OMC="68a590c37dfb1ec37a183f0032e02db1570db299266f574f65556edfc70feb9c"

cd "$ROOT"
mkdir -p bin build receipts

actual_omc=$(shasum -a 256 "$OMC" | awk '{print $1}')
if [ "$actual_omc" != "$PIN_MAC_OMC" ]; then
    echo "FAIL macOS omc sha256 mismatch: $actual_omc" >&2
    exit 1
fi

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

# 1. Print full 16-target physical contract matrix
./bin/resir_cc matrix programs/sovereign_brain.ores > receipts/target_matrix.txt

# 2. Emit & compile sovereign_brain.ores for Apple Silicon (a64macos)
./bin/resir_cc emit-apple-m programs/sovereign_brain.ores build/brain_apple_m.om
"$OMC" < build/brain_apple_m.om > bin/brain_apple_m
chmod 755 bin/brain_apple_m
codesign -s - -f bin/brain_apple_m >/dev/null 2>&1
./bin/brain_apple_m > receipts/mac_run.txt
grep -q "HOLOGRAPHIC_EXACT_RECOVERIES 8/8" receipts/mac_run.txt
grep -q "err_bits=0" receipts/mac_run.txt
grep -q "RESIR_TARGET_GATE PASS" receipts/mac_run.txt
echo "PASS mac_sovereign_brain_8_of_8"

# 3. Hostile Negative Control 1: DRAM_LOAD inside resident loop -> compile refusal exit 71
set +e
./bin/resir_cc emit-apple-m programs/bad_swap_in_loop.ores build/bad1.om > /dev/null 2> receipts/neg1_swap_loop.txt
rc1=$?
set -e
if [ "$rc1" != "71" ]; then
    echo "FAIL neg1: expected exit 71, got $rc1" >&2
    exit 1
fi
echo "PASS neg1_swap_in_loop_exit=$rc1"

# 4. Hostile Negative Control 2: REQ_SMEM 98304 passes sm121, refuses strix-halo & mi300x exit 72
./bin/resir_cc check-contract programs/bad_over_smem.ores sm121 > /dev/null
set +e
./bin/resir_cc check-contract programs/bad_over_smem.ores strix-halo > /dev/null 2> receipts/neg2_over_smem.txt
rc2=$?
set -e
if [ "$rc2" != "72" ]; then
    echo "FAIL neg2: expected exit 72, got $rc2" >&2
    exit 1
fi
echo "PASS neg2_over_smem_strix_halo_exit=$rc2"

# 5. Hostile Negative Control 3: REQ_REGS 48 passes sm121, refuses x64-linux (15 GPRs) exit 72
./bin/resir_cc check-contract programs/bad_over_regs.ores sm121 > /dev/null
set +e
./bin/resir_cc check-contract programs/bad_over_regs.ores x64-linux > /dev/null 2> receipts/neg3_over_regs.txt
rc3=$?
set -e
if [ "$rc3" != "72" ]; then
    echo "FAIL neg3: expected exit 72, got $rc3" >&2
    exit 1
fi
echo "PASS neg3_over_regs_x64_exit=$rc3"

# 6. Hostile Negative Control 4: 1-bit reverse Feistel mutant -> OM-2 Trap 10 ENSURES exit 110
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
if [ "$rc4" != "110" ]; then
    echo "FAIL neg4: expected exit 110, got $rc4" >&2
    exit 1
fi
echo "PASS neg4_reversible_mutant_exit=$rc4"
echo "MAC_RESIR_GATE PASS"
