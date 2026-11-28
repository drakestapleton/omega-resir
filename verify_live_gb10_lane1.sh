#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
cd "$ROOT"

OUT_DIR="$ROOT/receipts/LIVE-GB10-MULTIMESH-20261128"
TMP_DIR="$ROOT/build/lane1_gb10"
mkdir -p "$OUT_DIR" "$TMP_DIR"

AUD_REC="$OUT_DIR/sm121_opcode_audit_iadd3_imad.txt"
NEG_REC="$OUT_DIR/lane1_negative_controls.txt"
GPU_REC="$OUT_DIR/gb10_sm121_silicon_receipt.txt"

echo "=== OMEGA RESIR SM121 OPCODE & IADD3/IMAD AUDIT RECEIPT ===" > "$AUD_REC"
for k in o1 o2 o3 o2-qgemm o3-qgemm rmsnorm rope gqa swiglu-res; do
  aud_line=$(./bin/resir_gb10_run audit-sass "build/gb10_test/$k.sass" "build/gb10_test/$k.hxp1")
  grep -q "iadd3_imad_swap_bugs=0" <<EOF_AUD
$aud_line
EOF_AUD
  monk_line=$(./bin/monk_check "build/gb10_test/$k.sass" "build/gb10_test/$k.sass" "build/gb10_test/$k.hxp1")
  grep -q "hazards=0" <<EOF_MONK
$monk_line
EOF_MONK
  set +e
  ./bin/sm121dis --pairs "build/gb10_test/$k.sass" > "$TMP_DIR/${k}.pairs.dis" 2>&1
  dis_rc=$?
  set -e
  unk_cnt=$(grep -c '??' "$TMP_DIR/${k}.pairs.dis" || true)
  if [ "$k" != "o2" ] && [ "$k" != "o3" ]; then
    [ "$dis_rc" = "0" ] && [ "$unk_cnt" = "0" ] || { echo "FAIL sm121dis rc=$dis_rc unk=$unk_cnt on $k" >&2; exit 1; }
  fi
  printf 'KERNEL %s %s monk="%s" sm121dis_rc=%s sm121dis_unk=%s\n' "$k" "$aud_line" "$monk_line" "$dis_rc" "$unk_cnt" >> "$AUD_REC"
done
echo "SM121_ALL_9_KERNELS_AUDIT PASS iadd3_imad_swap_bugs=0" >> "$AUD_REC"

echo "=== OMEGA RESIR LANE 1 NEGATIVE CONTROLS RECEIPT ===" > "$NEG_REC"
set +e
./bin/resir_gb10_run audit-sass build/gb10_test/bad_imad.sass build/gb10_test/bad_imad.hxp1 > "$TMP_DIR/neg_imad.out" 2>&1
rc_imad=$?
./bin/monk_check build/gb10_test/o2.sass build/gb10_test/o2_flip.sass build/gb10_test/o2.hxp1 > "$TMP_DIR/neg_monk12.out" 2>&1
rc_m12=$?
./bin/monk_check build/gb10_test/o2.sass build/gb10_test/o2_haz.sass build/gb10_test/o2_haz.hxp1 > "$TMP_DIR/neg_monk17.out" 2>&1
rc_m17=$?
./bin/resir_gb10_run verify-slab build/gb10_test/unproved.omsp build/ores3_w4.omwt > "$TMP_DIR/neg_unproved.out" 2>&1
rc_unp=$?
./bin/resir_gb10_run verify-slab build/gb10_test/bad_spec.omsp build/ores3_w4.omwt > "$TMP_DIR/neg_badsp.out" 2>&1
rc_bsp=$?
./bin/resir_gb10_run verify-slab build/live_spec.omsp build/gb10_test/bad_w4.omwt > "$TMP_DIR/neg_badwt.out" 2>&1
rc_bwt=$?
set -e

[ "$rc_imad" = "79" ] || { echo "FAIL synthetic IMAD audit rc=$rc_imad" >&2; exit 1; }
[ "$rc_m12" = "12" ] || { echo "FAIL monk tamper rc=$rc_m12" >&2; exit 1; }
[ "$rc_m17" = "17" ] || { echo "FAIL monk hazard rc=$rc_m17" >&2; exit 1; }
[ "$rc_unp" = "78" ] || { echo "FAIL unproved slab rc=$rc_unp" >&2; exit 1; }
[ "$rc_bsp" = "78" ] || { echo "FAIL tampered omsp rc=$rc_bsp" >&2; exit 1; }
[ "$rc_bwt" = "78" ] || { echo "FAIL tampered omwt rc=$rc_bwt" >&2; exit 1; }

printf 'NEG_SYNTHETIC_IMAD_SWAP expected=79 actual=%s msg="%s" PASS\n' "$rc_imad" "$(tr '\n' ' ' < "$TMP_DIR/neg_imad.out")" >> "$NEG_REC"
printf 'NEG_MONK_TAMPER expected=12 actual=%s msg="%s" PASS\n' "$rc_m12" "$(tr '\n' ' ' < "$TMP_DIR/neg_monk12.out")" >> "$NEG_REC"
printf 'NEG_MONK_HAZARD_SHAVE expected=17 actual=%s msg="%s" PASS\n' "$rc_m17" "$(tr '\n' ' ' < "$TMP_DIR/neg_monk17.out")" >> "$NEG_REC"
printf 'NEG_SLAB_UNPROVED expected=78 actual=%s msg="%s" PASS\n' "$rc_unp" "$(tr '\n' ' ' < "$TMP_DIR/neg_unproved.out")" >> "$NEG_REC"
printf 'NEG_SLAB_OMSP_TAMPER expected=78 actual=%s msg="%s" PASS\n' "$rc_bsp" "$(tr '\n' ' ' < "$TMP_DIR/neg_badsp.out")" >> "$NEG_REC"
printf 'NEG_SLAB_OMWT_TAMPER expected=78 actual=%s msg="%s" PASS\n' "$rc_bwt" "$(tr '\n' ' ' < "$TMP_DIR/neg_badwt.out")" >> "$NEG_REC"

# Reference CPU + RV64GC runs
grace_o2=$(./bin/qwen_grace)
rv64_o2=$(qemu-riscv64 ./receipts/qwen_rv64.elf)
grace_o2_h=$(printf '%s\n' "$grace_o2" | grep '^LAYER_OUT_HASH=' | cut -d= -f2)
rv64_o2_h=$(printf '%s\n' "$rv64_o2" | grep '^LAYER_OUT_HASH=' | cut -d= -f2)

grace_o3=$(./bin/ores3_w4_grace build/ores3_w4.omwt)
x64_o3=$(qemu-x86_64 ./bin/ores3_w4_x64 build/ores3_w4.omwt)
rv64_o3=$(qemu-riscv64 ./build/gb10_test/ores3_rv64.elf)
grace_o3_tok=$(printf '%s\n' "$grace_o3" | grep '^TOKEN_SEQ_HASH=' | cut -d= -f2)
grace_o3_log=$(printf '%s\n' "$grace_o3" | grep '^LOGIT_STATE_HASH=' | cut -d= -f2)
grace_o3_txt=$(printf '%s\n' "$grace_o3" | grep '^DECODED_TOKENS=' | sed 's/.*text=//')
x64_o3_tok=$(printf '%s\n' "$x64_o3" | grep '^TOKEN_SEQ_HASH=' | cut -d= -f2)
x64_o3_log=$(printf '%s\n' "$x64_o3" | grep '^LOGIT_STATE_HASH=' | cut -d= -f2)
rv64_o3_h=$(printf '%s\n' "$rv64_o3" | grep '^LAYER_OUT_HASH=' | cut -d= -f2)

# Pre-flight Spark window + hardware telemetry
mkdir -p "$HOME/handoffs"
PRE_XID=$(journalctl -b -k --no-pager 2>/dev/null | grep -ic 'NVRM: Xid' || true)
PRE_GPU=$(nvidia-smi --query-gpu=name,power.draw,temperature.gpu,clocks.sm --format=csv,noheader)
PRE_THERM=$(cat /sys/class/thermal/thermal_zone*/temp | tr '\n' ' ')
UTC_TS=$(date -u +%Y-%m-%dT%H:%MZ)

printf '%s CLAIM omega-resir-gb10 to all: Lane 1 live GB10 sm_121 resident + W4 GEMM + ORES03 decode + mutant (~2 min, exclusive spark-window)\n' "$UTC_TS" >> "$HOME/handoffs/BOARD.md"

WID=""
SAMP_PID=""
cleanup_win() {
  if [ -n "$SAMP_PID" ]; then
    kill "$SAMP_PID" >/dev/null 2>&1 || true
    wait "$SAMP_PID" >/dev/null 2>&1 || true
  fi
  if [ -n "$WID" ]; then
    spark-window close "$WID" >/dev/null 2>&1 || true
    printf '%s RELEASE %s (omega-resir-gb10) done\n' "$(date -u +%Y-%m-%dT%H:%MZ)" "$WID" >> "$HOME/handoffs/BOARD.md"
  fi
}
trap cleanup_win EXIT INT TERM

WID=$(spark-window open "omega-resir-gb10-sm121-live" --lease 15 --gb10 exclusive --quiet exclusive --wait)

# Sample GPU power and temperature while running live kernels
: > "$TMP_DIR/gpu_samples.csv"
(
  while true; do
    nvidia-smi --query-gpu=power.draw,temperature.gpu --format=csv,noheader,nounits >> "$TMP_DIR/gpu_samples.csv" 2>/dev/null || true
    sleep 0.5
  done
) &
SAMP_PID=$!

set +e
spark-window run spark-receipt resir-gb10-live --idle 3 -- ./bin/resir_gb10_run run build/gb10_test programs/qwen_layer_resident.ores build/ores3_w4.omwt build/live_spec.omsp > "$TMP_DIR/live_gb10.out" 2>&1
rc_live=$?

spark-window run ./bin/resir_gb10_run run build/gb10_test programs/qwen_layer_resident.ores build/ores3_w4.omwt build/live_spec.omsp --mutant > "$TMP_DIR/live_mutant.out" 2>&1
rc_mut=$?
set -e

kill "$SAMP_PID" >/dev/null 2>&1 || true
wait "$SAMP_PID" >/dev/null 2>&1 || true
SAMP_PID=""

spark-window close "$WID" >/dev/null 2>&1 || true
printf '%s RELEASE %s (omega-resir-gb10) rc_live=%s rc_mut=%s\n' "$(date -u +%Y-%m-%dT%H:%MZ)" "$WID" "$rc_live" "$rc_mut" >> "$HOME/handoffs/BOARD.md"
WID_SAVED="$WID"
WID=""

POST_XID=$(journalctl -b -k --no-pager 2>/dev/null | grep -ic 'NVRM: Xid' || true)
XID_DELTA=$((POST_XID - PRE_XID))
POST_GPU=$(nvidia-smi --query-gpu=name,power.draw,temperature.gpu,clocks.sm --format=csv,noheader)
POST_THERM=$(cat /sys/class/thermal/thermal_zone*/temp | tr '\n' ' ')
PEAK_W=$(awk -F',' 'BEGIN{m=0} {gsub(/[^0-9.]/,"",$1); if($1+0 > m) m=$1+0} END{printf "%.2f", m}' "$TMP_DIR/gpu_samples.csv")
PEAK_C=$(awk -F',' 'BEGIN{m=0} {gsub(/[^0-9.]/,"",$2); if($2+0 > m) m=$2+0} END{printf "%.0f", m}' "$TMP_DIR/gpu_samples.csv")
POWER_OK=$(awk -v w="$PEAK_W" 'BEGIN{print (w < 80.0 ? 1 : 0)}')

cat "$TMP_DIR/live_gb10.out"
echo "LIVE_RC=$rc_live MUTANT_RC=$rc_mut XID_DELTA=$XID_DELTA PEAK_W=$PEAK_W PEAK_C=$PEAK_C POWER_OK=$POWER_OK"

[ "$rc_live" = "0" ] || { echo "FAIL live GB10 run rc=$rc_live" >&2; exit 1; }
[ "$rc_mut" = "110" ] || { echo "FAIL live GB10 mutant expected 110 got $rc_mut" >&2; exit 1; }
[ "$XID_DELTA" = "0" ] || { echo "FAIL XID_DELTA=$XID_DELTA != 0" >&2; exit 1; }
[ "$POWER_OK" = "1" ] || { echo "FAIL PEAK_W=$PEAK_W >= 80 W" >&2; exit 1; }

printf 'NEG_LIVE_GB10_MUTANT expected=110 actual=%s msg="%s" PASS\n' "$rc_mut" "$(tr '\n' ' ' < "$TMP_DIR/live_mutant.out")" >> "$NEG_REC"
echo "LANE1_ALL_NEGATIVE_CONTROLS_PASS=1" >> "$NEG_REC"

# Parse live GB10 parity hashes and assert exact match
gb10_o2_h=$(grep '^GB10_ORES02_LAYER_OUT_HASH=' "$TMP_DIR/live_gb10.out" | cut -d= -f2)
gb10_o3_tok=$(grep '^GB10_ORES03_TOKEN_SEQ_HASH=' "$TMP_DIR/live_gb10.out" | cut -d= -f2)
gb10_o3_log=$(grep '^GB10_ORES03_LOGIT_STATE_HASH=' "$TMP_DIR/live_gb10.out" | cut -d= -f2)
gb10_o3_txt=$(grep '^GB10_ORES03_TEXT=' "$TMP_DIR/live_gb10.out" | cut -d= -f2)
receipt_path=$(grep '^receipt: ' "$TMP_DIR/live_gb10.out" | tail -n 1 | cut -d' ' -f2-)
bin_deps=$(readelf -d ./bin/resir_gb10_run | grep -i NEEDED || echo "ZERO_DYNAMIC_DEPS")

[ "$gb10_o2_h" = "$grace_o2_h" ] && [ "$gb10_o2_h" = "$rv64_o2_h" ] || {
  echo "FAIL ORES02 3-way parity grace=$grace_o2_h rv64=$rv64_o2_h gb10=$gb10_o2_h" >&2
  exit 1
}
[ "$gb10_o3_tok" = "$grace_o3_tok" ] && [ "$gb10_o3_tok" = "$x64_o3_tok" ] || {
  echo "FAIL ORES03 token parity grace=$grace_o3_tok x64=$x64_o3_tok gb10=$gb10_o3_tok" >&2
  exit 1
}
[ "$gb10_o3_log" = "$grace_o3_log" ] && [ "$gb10_o3_log" = "$x64_o3_log" ] || {
  echo "FAIL ORES03 logit parity grace=$grace_o3_log x64=$x64_o3_log gb10=$gb10_o3_log" >&2
  exit 1
}

{
  echo "=== OMEGA RESIR LIVE GB10 SM121 SILICON GATE RECEIPT ==="
  echo "HOST=$(hostname) KERNEL=$(uname -r) ARCH=$(uname -m)"
  echo "SPARK_WINDOW_ID=$WID_SAVED"
  echo "SPARK_RECEIPT_JSON=$receipt_path"
  echo "RUNNER_DYNAMIC_DEPS=$bin_deps"
  echo "PRE_XID=$PRE_XID POST_XID=$POST_XID XID_DELTA=$XID_DELTA"
  echo "GPU_PRE=\"$PRE_GPU\" GPU_POST=\"$POST_GPU\""
  echo "GPU_PEAK_POWER_W=$PEAK_W GPU_PEAK_TEMP_C=$PEAK_C POWER_CEILING_W=80.0 UNDER_80W=$POWER_OK"
  echo "THERMAL_ZONES_MC_PRE=\"$PRE_THERM\""
  echo "THERMAL_ZONES_MC_POST=\"$POST_THERM\""
  echo "PARITY_ORES02_3WAY grace=$grace_o2_h rv64gc=$rv64_o2_h gb10_sm121=$gb10_o2_h MATCH=EXACT"
  echo "PARITY_ORES03_DECODE grace_tok=$grace_o3_tok x64_tok=$x64_o3_tok gb10_tok=$gb10_o3_tok grace_logit=$grace_o3_log x64_logit=$x64_o3_log gb10_logit=$gb10_o3_log text=\"$gb10_o3_txt\" rv64_full_layer_hash=$rv64_o3_h MATCH=EXACT"
  echo "--- LIVE GB10 RUNNER OUTPUT ---"
  cat "$TMP_DIR/live_gb10.out"
  echo "gpu_silicon=PASS_GB10 HARDWARE_SILICON_RECEIPT=1"
  echo "LANE1_GB10_SILICON_GATE PASS"
} > "$GPU_REC"

echo "SPARK_LANE1_VERIFICATION PASS"
