#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
cd "$ROOT"

OUT_DIR="$ROOT/receipts/LIVE-GB10-MULTIMESH-20261128"
TMP_DIR="$ROOT/build/lane2_mesh"
mkdir -p "$OUT_DIR" "$TMP_DIR/mac_srv"

MESH_KEY="00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff"
MAC_IP="100.64.0.1"
SPARK_IP="100.64.0.2"
HUB_IP="100.64.0.3"

MAC_PORT="19483"
SPARK_PORT=$(ssh spark 'for p in 14323 14322 14321 14320 14319 14318; do if ! ss -tna | grep -q ":$p "; then echo $p; exit 0; fi; done; echo 14323')
HUB_PORT=$(ssh hub 'for p in 19482 19484 19485 19486; do if ! ss -tna | grep -q ":$p "; then echo $p; exit 0; fi; done; echo 19482')

MAC_SRV_PID=""

u32_le() {
  v=$1
  printf "\\$(printf '%03o' $((v & 255)))\\$(printf '%03o' $(((v >> 8) & 255)))\\$(printf '%03o' $(((v >> 16) & 255)))\\$(printf '%03o' $(((v >> 24) & 255)))"
}

cleanup() {
  if [ -n "$MAC_SRV_PID" ]; then
    kill "$MAC_SRV_PID" >/dev/null 2>&1 || true
    wait "$MAC_SRV_PID" >/dev/null 2>&1 || true
  fi
  ssh -o ConnectTimeout=5 spark 'pkill -x resir_mesh_linu >/dev/null 2>&1 || true' >/dev/null 2>&1 || true
  ssh -o ConnectTimeout=5 hub 'pkill -x resir_mesh_linu >/dev/null 2>&1 || true' >/dev/null 2>&1 || true
}
trap cleanup EXIT INT TERM

# Clean stale processes and prepare workdirs on Spark and hub
ssh spark '
  set -e
  pkill -x resir_mesh_linu >/dev/null 2>&1 || true
  rm -rf ~/workspace/omega-resir/build/lane2_spk_srv ~/workspace/omega-resir/build/lane2_spk_cli /tmp/omega-resir-mesh-spark.log
  mkdir -p ~/workspace/omega-resir/build/lane2_spk_srv ~/workspace/omega-resir/build/lane2_spk_cli
'
ssh hub '
  set -e
  pkill -x resir_mesh_linu >/dev/null 2>&1 || true
  rm -rf /tmp/omega-resir-mesh/work/srv /tmp/omega-resir-mesh-hub.log
  mkdir -p /tmp/omega-resir-mesh/work/srv
'

# 1. Start live daemons across all 3 hosts (strictly pure OM-2 binaries)
ssh spark "
  cd /home/drakestapleton/workspace/omega-resir && setsid -f /home/drakestapleton/workspace/omega-resir/bin/resir_mesh_linux serve 100.64.0.2 $SPARK_PORT 00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff /home/drakestapleton/workspace/omega-resir/bin /home/drakestapleton/workspace/omega-resir/build/lane2_spk_srv /home/drakestapleton/canon/omega-mv/seed/out/omc grace-x925 24 > /tmp/omega-resir-mesh-spark.log 2>&1 < /dev/null
"
ssh hub "
  cd /tmp/omega-resir-mesh && setsid -f /tmp/omega-resir-mesh/bin/resir_mesh_linux serve 100.64.0.3 $HUB_PORT 00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff /tmp/omega-resir-mesh/bin /tmp/omega-resir-mesh/work/srv /usr/local/lib/omega/omc grace-a725 24 > /tmp/omega-resir-mesh-hub.log 2>&1 < /dev/null
"

MESH_MODE=serve \
MESH_IP="$MAC_IP" \
MESH_PORT="$MAC_PORT" \
MESH_KEY="$MESH_KEY" \
MESH_WORKDIR="$TMP_DIR/mac_srv" \
MESH_OMC="$HOME/.local/bin/omc" \
MESH_MAXR=16 \
  "$ROOT/bin/resir_mesh_mac" > "$TMP_DIR/mac_srv.log" 2>&1 &
MAC_SRV_PID=$!

# Wait for all 3 listeners to print READY
ready_ok=0
i=0
while [ $i -lt 30 ]; do
  if ssh spark 'grep -q "MESH_SERVE_READY" /tmp/omega-resir-mesh-spark.log 2>/dev/null' \
     && ssh hub 'grep -q "MESH_SERVE_READY" /tmp/omega-resir-mesh-hub.log 2>/dev/null' \
     && grep -q "MESH_MAC_READY" "$TMP_DIR/mac_srv.log" 2>/dev/null; then
    ready_ok=1
    break
  fi
  sleep 1
  i=$((i + 1))
done
ssh spark 'cat /tmp/omega-resir-mesh-spark.log'
ssh hub 'cat /tmp/omega-resir-mesh-hub.log'
cat "$TMP_DIR/mac_srv.log"
[ "$ready_ok" = "1" ] || { echo "FAIL mesh listener not ready" >&2; exit 1; }

REC_POS="$OUT_DIR/multihost_mesh_live_receipt.txt"
REC_NEG="$OUT_DIR/lane2_adversarial_controls.txt"

{
  echo "=== OMEGA RESIR LANE 2 LIVE 3-HOST SILICON MESH RECEIPT ==="
  echo "HOSTS mac=${MAC_IP}:${MAC_PORT}(arm64) spark=${SPARK_IP}:${SPARK_PORT}(aarch64) hub=${HUB_IP}:${HUB_PORT}(aarch64-pi5)"
  echo "TRANSPORT OMTN01(SHA-256-CTR + HMAC-SHA256) WIRE=BINARY_TCP ZERO_HTTP=1 ZERO_WEB=1"
  echo "SPARK_DAEMON=$(ssh spark 'tr -d "\n" < /tmp/omega-resir-mesh-spark.log')"
  echo "HUB_DAEMON=$(ssh hub 'tr -d "\n" < /tmp/omega-resir-mesh-hub.log')"
  echo "MAC_DAEMON=$(tr -d '\n' < "$TMP_DIR/mac_srv.log")"
} > "$REC_POS"

{
  echo "=== OMEGA RESIR LANE 2 OVER-THE-WIRE ADVERSARIAL CONTROLS RECEIPT ==="
  echo "HOSTS mac=${MAC_IP}:${MAC_PORT} spark=${SPARK_IP}:${SPARK_PORT} hub=${HUB_IP}:${HUB_PORT}"
} > "$REC_NEG"

CAP_QWEN="$ROOT/receipts/qwen_layer_resident.omcaps"
SEED_QWEN="$ROOT/receipts/qwen_layer_resident.seed"
CAP_SHA=$(shasum -a 256 "$CAP_QWEN" | awk '{print $1}')
SEED_SHA=$(shasum -a 256 "$SEED_QWEN" | awk '{print $1}')
SEED_LEN=$(wc -c < "$SEED_QWEN" | tr -d ' ')
WT_SEED="$ROOT/build/ores3_w4_wt.seed"
WT_SEED_SHA=$(shasum -a 256 "$WT_SEED" | awk '{print $1}')
WT_SEED_LEN=$(wc -c < "$WT_SEED" | tr -d ' ')
WT_GOOD="$ROOT/build/ores3_w4.omwt"
WT_BAD="$ROOT/build/ores3_w4_bad.omwt"
CG_VALID="$ROOT/programs/cap_valid_pipeline.omcg"
CG_VALID_SHA=$(shasum -a 256 "$CG_VALID" | awk '{print $1}')
CG_BAD="$ROOT/programs/cap_neg_cap_escalation.omcg"

mac_send() {
  dst_ip="$1"
  dst_port="$2"
  rtype="$3"
  in_f="$4"
  out_f="$5"
  MESH_MODE=send MESH_IP="$dst_ip" MESH_PORT="$dst_port" MESH_TYPE="$rtype" MESH_IN="$in_f" MESH_OUT="$out_f" \
    "$ROOT/bin/resir_mesh_mac"
}

run_pos_mac() {
  label="$1"; dst_ip="$2"; dst_port="$3"; rtype="$4"; ep="$5"; seq="$6"; frm="$7"; exp_sha="$8"; expect_pat="$9"
  reply="$TMP_DIR/${label}.reply.omtn"
  pay="$TMP_DIR/${label}.pay.txt"
  send_out=$(mac_send "$dst_ip" "$dst_port" "$rtype" "$frm" "$reply")
  ./bin/resir_omtn mesh-verify-receipt "$MESH_KEY" "$ep" "$seq" "$exp_sha" "$exp_sha" "$reply" "$pay" > "$TMP_DIR/${label}.ver.txt"
  grep -q "$expect_pat" "$pay" || { echo "FAIL $label missing '$expect_pat'"; cat "$pay"; exit 1; }
  hash_val=$(grep -E "^(LAYER_OUT_HASH|OMCG01_COMPOSE|ORESSD01_VERIFY|RESIR_SEED_VERIFY)" "$pay" | head -n 1 | tr '\n' ' ')
  echo "POS ${label} dst=${dst_ip}:${dst_port} type=${rtype} ep=${ep} seq=${seq} ${send_out} omrc01=VERIFIED out=\"${hash_val}\"" >> "$REC_POS"
}

# Build bundles on Mac
{ u32_le "$WT_SEED_LEN"; cat "$WT_SEED" "$WT_GOOD"; } > "$TMP_DIR/wt_good.bnd"
{ u32_le "$WT_SEED_LEN"; cat "$WT_SEED" "$WT_BAD"; } > "$TMP_DIR/wt_bad.bnd"

# Seal Mac -> Spark frames (ep=1, seq=1..5)
./bin/resir_omtn seal "$MESH_KEY" caps 1 1 "$CAP_QWEN" "$TMP_DIR/m2s_1_pre.omtn" >/dev/null
./bin/resir_omtn seal "$MESH_KEY" caps 1 2 "$CAP_QWEN" "$TMP_DIR/m2s_2_coa.omtn" >/dev/null
./bin/resir_omtn mesh-pack-job "$MESH_KEY" 1 3 "$SEED_QWEN" "$SEED_SHA" "grace-x925" "$TMP_DIR/m2s_3_job.omtn" >/dev/null
./bin/resir_omtn seal "$MESH_KEY" raw 1 4 "$TMP_DIR/wt_good.bnd" "$TMP_DIR/m2s_4_wt.omtn" >/dev/null
./bin/resir_omtn seal "$MESH_KEY" raw 1 5 "$CG_VALID" "$TMP_DIR/m2s_5_cg.omtn" >/dev/null

echo "--- Running MacBook -> Spark positive transfers ---"
run_pos_mac "mac_to_spark_prebuilt"  "$SPARK_IP" "$SPARK_PORT" 1 1 1 "$TMP_DIR/m2s_1_pre.omtn" "$CAP_SHA" "LAYER_OUT_HASH=11707745888376377915"
run_pos_mac "mac_to_spark_coa"       "$SPARK_IP" "$SPARK_PORT" 2 1 2 "$TMP_DIR/m2s_2_coa.omtn" "$CAP_SHA" "LAYER_OUT_HASH=11707745888376377915"
run_pos_mac "mac_to_spark_seed_job"  "$SPARK_IP" "$SPARK_PORT" 3 1 3 "$TMP_DIR/m2s_3_job.omtn" "$SEED_SHA" "LAYER_OUT_HASH=11707745888376377915"
run_pos_mac "mac_to_spark_seed_omwt" "$SPARK_IP" "$SPARK_PORT" 5 1 4 "$TMP_DIR/m2s_4_wt.omtn"  "$WT_SEED_SHA" "ORESSD01_VERIFY PASS"
run_pos_mac "mac_to_spark_capgraph"  "$SPARK_IP" "$SPARK_PORT" 4 1 5 "$TMP_DIR/m2s_5_cg.omtn"  "$CG_VALID_SHA" "OMCG01_COMPOSE PASS"

# Seal Mac -> Pi 5 hub frames (ep=1, seq=1..3)
./bin/resir_omtn seal "$MESH_KEY" caps 1 1 "$CAP_QWEN" "$TMP_DIR/m2h_1_pre.omtn" >/dev/null
./bin/resir_omtn seal "$MESH_KEY" caps 1 2 "$CAP_QWEN" "$TMP_DIR/m2h_2_coa.omtn" >/dev/null
./bin/resir_omtn mesh-pack-job "$MESH_KEY" 1 3 "$SEED_QWEN" "$SEED_SHA" "grace-a725" "$TMP_DIR/m2h_3_job.omtn" >/dev/null

echo "--- Running MacBook -> Pi 5 hub positive transfers ---"
run_pos_mac "mac_to_hub_prebuilt" "$HUB_IP" "$HUB_PORT" 1 1 1 "$TMP_DIR/m2h_1_pre.omtn" "$CAP_SHA" "LAYER_OUT_HASH=11707745888376377915"
run_pos_mac "mac_to_hub_coa"      "$HUB_IP" "$HUB_PORT" 2 1 2 "$TMP_DIR/m2h_2_coa.omtn" "$CAP_SHA" "LAYER_OUT_HASH=11707745888376377915"
run_pos_mac "mac_to_hub_seed_job" "$HUB_IP" "$HUB_PORT" 3 1 3 "$TMP_DIR/m2h_3_job.omtn" "$SEED_SHA" "LAYER_OUT_HASH=11707745888376377915"

echo "--- Running Spark -> Pi 5 hub positive transfers ---"
SPK_H_OUT=$(ssh spark "set -e
cd ~/workspace/omega-resir
K=$MESH_KEY
./bin/resir_omtn seal \"\$K\" caps 1 4 receipts/qwen_layer_resident.omcaps build/lane2_spk_cli/s2h_4.omtn >/dev/null
./bin/resir_omtn seal \"\$K\" caps 1 5 receipts/qwen_layer_resident.omcaps build/lane2_spk_cli/s2h_5.omtn >/dev/null
o1=\$(./bin/resir_mesh_linux send $HUB_IP $HUB_PORT 1 build/lane2_spk_cli/s2h_4.omtn build/lane2_spk_cli/s2h_4.rcpt)
./bin/resir_omtn mesh-verify-receipt \"\$K\" 1 4 $CAP_SHA $CAP_SHA build/lane2_spk_cli/s2h_4.rcpt build/lane2_spk_cli/s2h_4.pay >/dev/null
grep -q 'LAYER_OUT_HASH=11707745888376377915' build/lane2_spk_cli/s2h_4.pay
o2=\$(./bin/resir_mesh_linux send $HUB_IP $HUB_PORT 2 build/lane2_spk_cli/s2h_5.omtn build/lane2_spk_cli/s2h_5.rcpt)
./bin/resir_omtn mesh-verify-receipt \"\$K\" 1 5 $CAP_SHA $CAP_SHA build/lane2_spk_cli/s2h_5.rcpt build/lane2_spk_cli/s2h_5.pay >/dev/null
grep -q 'LAYER_OUT_HASH=11707745888376377915' build/lane2_spk_cli/s2h_5.pay
echo \"POS spark_to_hub_prebuilt dst=${HUB_IP}:${HUB_PORT} type=1 ep=1 seq=4 \${o1} omrc01=VERIFIED LAYER_OUT_HASH=11707745888376377915\"
echo \"POS spark_to_hub_coa dst=${HUB_IP}:${HUB_PORT} type=2 ep=1 seq=5 \${o2} omrc01=VERIFIED LAYER_OUT_HASH=11707745888376377915\"
")
printf "%s\n" "$SPK_H_OUT" >> "$REC_POS"

echo "--- Running Spark -> MacBook positive transfers ---"
SPK_M_OUT=$(ssh spark "set -e
cd ~/workspace/omega-resir
K=$MESH_KEY
./bin/resir_omtn seal \"\$K\" caps 1 1 receipts/qwen_layer_resident.omcaps build/lane2_spk_cli/s2m_1.omtn >/dev/null
./bin/resir_omtn seal \"\$K\" caps 1 2 receipts/qwen_layer_resident.omcaps build/lane2_spk_cli/s2m_2.omtn >/dev/null
o1=\$(./bin/resir_mesh_linux send $MAC_IP $MAC_PORT 1 build/lane2_spk_cli/s2m_1.omtn build/lane2_spk_cli/s2m_1.rcpt)
./bin/resir_omtn mesh-verify-receipt \"\$K\" 1 1 $CAP_SHA $CAP_SHA build/lane2_spk_cli/s2m_1.rcpt build/lane2_spk_cli/s2m_1.pay >/dev/null
grep -q 'LAYER_OUT_HASH=11707745888376377915' build/lane2_spk_cli/s2m_1.pay
o2=\$(./bin/resir_mesh_linux send $MAC_IP $MAC_PORT 2 build/lane2_spk_cli/s2m_2.omtn build/lane2_spk_cli/s2m_2.rcpt)
./bin/resir_omtn mesh-verify-receipt \"\$K\" 1 2 $CAP_SHA $CAP_SHA build/lane2_spk_cli/s2m_2.rcpt build/lane2_spk_cli/s2m_2.pay >/dev/null
grep -q 'LAYER_OUT_HASH=11707745888376377915' build/lane2_spk_cli/s2m_2.pay
echo \"POS spark_to_mac_prebuilt dst=${MAC_IP}:${MAC_PORT} type=1 ep=1 seq=1 \${o1} omrc01=VERIFIED LAYER_OUT_HASH=11707745888376377915\"
echo \"POS spark_to_mac_coa dst=${MAC_IP}:${MAC_PORT} type=2 ep=1 seq=2 \${o2} omrc01=VERIFIED LAYER_OUT_HASH=11707745888376377915\"
")
printf "%s\n" "$SPK_M_OUT" >> "$REC_POS"

echo "=== Running 4 Over-the-Wire Adversarial Controls ==="

# 1. 1-byte OMCAPS01 header/TOC flip -> exit 75
./bin/resir_tool flip-byte "$CAP_QWEN" "$TMP_DIR/qwen_toc_bad.omcaps" 40 01 >/dev/null
./bin/resir_omtn seal "$MESH_KEY" caps 1 6 "$TMP_DIR/qwen_toc_bad.omcaps" "$TMP_DIR/neg1_caps.omtn" >/dev/null
set +e
n1=$(mac_send "$SPARK_IP" "$SPARK_PORT" 1 "$TMP_DIR/neg1_caps.omtn" "$TMP_DIR/neg1.reply")
rc_n1=$?
set -e
[ "$rc_n1" = "75" ] || { echo "FAIL neg1 expected 75 got $rc_n1 ($n1)"; exit 1; }
echo "NEG1_OMCAPS_1BYTE_FLIP dst=${SPARK_IP}:${SPARK_PORT} expected=75 actual=${rc_n1} wire=\"${n1}\" PASS" >> "$REC_NEG"

# Also Spark -> MacBook 1-byte OMCAPS01 flip -> exit 75
rc_n1m=$(ssh spark "
cd ~/workspace/omega-resir
./bin/resir_tool flip-byte receipts/qwen_layer_resident.omcaps build/lane2_spk_cli/bad_toc.omcaps 40 01 >/dev/null
./bin/resir_omtn seal $MESH_KEY caps 1 3 build/lane2_spk_cli/bad_toc.omcaps build/lane2_spk_cli/neg1m.omtn >/dev/null
set +e
./bin/resir_mesh_linux send $MAC_IP $MAC_PORT 1 build/lane2_spk_cli/neg1m.omtn build/lane2_spk_cli/neg1m.reply >/dev/null
echo \$?
")
[ "$rc_n1m" = "75" ] || { echo "FAIL neg1_mac expected 75 got $rc_n1m"; exit 1; }
echo "NEG1_OMCAPS_1BYTE_FLIP_TOMAC dst=${MAC_IP}:${MAC_PORT} expected=75 actual=${rc_n1m} PASS" >> "$REC_NEG"

# 2. OMWT weight mismatch -> exit 74
./bin/resir_omtn seal "$MESH_KEY" raw 1 7 "$TMP_DIR/wt_bad.bnd" "$TMP_DIR/neg2_wt.omtn" >/dev/null
set +e
n2=$(mac_send "$SPARK_IP" "$SPARK_PORT" 5 "$TMP_DIR/neg2_wt.omtn" "$TMP_DIR/neg2.reply")
rc_n2=$?
set -e
[ "$rc_n2" = "74" ] || { echo "FAIL neg2 expected 74 got $rc_n2 ($n2)"; exit 1; }
echo "NEG2_OMWT_WEIGHT_MISMATCH dst=${SPARK_IP}:${SPARK_PORT} expected=74 actual=${rc_n2} wire=\"${n2}\" PASS" >> "$REC_NEG"

# 3. Replayed (epoch, nonce_seq) frame -> exit 77 across all 3 hosts
set +e
n3s=$(mac_send "$SPARK_IP" "$SPARK_PORT" 1 "$TMP_DIR/m2s_1_pre.omtn" "$TMP_DIR/neg3s.reply")
rc_n3s=$?
n3h=$(mac_send "$HUB_IP" "$HUB_PORT" 1 "$TMP_DIR/m2h_1_pre.omtn" "$TMP_DIR/neg3h.reply")
rc_n3h=$?
set -e
rc_n3m=$(ssh spark "
cd ~/workspace/omega-resir
set +e
./bin/resir_mesh_linux send $MAC_IP $MAC_PORT 1 build/lane2_spk_cli/s2m_1.omtn build/lane2_spk_cli/neg3m.reply >/dev/null
echo \$?
")
[ "$rc_n3s" = "77" ] && [ "$rc_n3h" = "77" ] && [ "$rc_n3m" = "77" ] || { echo "FAIL neg3 replay spark=$rc_n3s hub=$rc_n3h mac=$rc_n3m"; exit 1; }
echo "NEG3_REPLAY_EPOCH_SEQ spark=${rc_n3s} hub=${rc_n3h} mac=${rc_n3m} expected=77 PASS" >> "$REC_NEG"

# 4. Rogue capability escalation rejected by OMCG01 -> exit 72
./bin/resir_omtn seal "$MESH_KEY" raw 1 9 "$CG_BAD" "$TMP_DIR/neg4_cg_spk.omtn" >/dev/null
./bin/resir_omtn seal "$MESH_KEY" raw 1 7 "$CG_BAD" "$TMP_DIR/neg4_cg_hub.omtn" >/dev/null
set +e
n4s=$(mac_send "$SPARK_IP" "$SPARK_PORT" 4 "$TMP_DIR/neg4_cg_spk.omtn" "$TMP_DIR/neg4s.reply")
rc_n4s=$?
n4h=$(mac_send "$HUB_IP" "$HUB_PORT" 4 "$TMP_DIR/neg4_cg_hub.omtn" "$TMP_DIR/neg4h.reply")
rc_n4h=$?
set -e
rc_n4m=$(ssh spark "
cd ~/workspace/omega-resir
./bin/resir_omtn seal $MESH_KEY raw 1 5 programs/cap_neg_cap_escalation.omcg build/lane2_spk_cli/neg4m.omtn >/dev/null
set +e
./bin/resir_mesh_linux send $MAC_IP $MAC_PORT 4 build/lane2_spk_cli/neg4m.omtn build/lane2_spk_cli/neg4m.reply >/dev/null
echo \$?
")
[ "$rc_n4s" = "72" ] && [ "$rc_n4h" = "72" ] && [ "$rc_n4m" = "72" ] || { echo "FAIL neg4 cap_esc spark=$rc_n4s hub=$rc_n4h mac=$rc_n4m"; exit 1; }
echo "NEG4_OMCG01_CAP_ESCALATION spark=${rc_n4s} hub=${rc_n4h} mac=${rc_n4m} expected=72 reason=ERR_CAP_MONOTONICITY PASS" >> "$REC_NEG"

echo "LANE2_ALL_CONTROLS_PASS=1" >> "$REC_NEG"
echo "LANE2_LIVE_MULTIMESH PASS" >> "$REC_POS"
cat "$REC_POS"
cat "$REC_NEG"
