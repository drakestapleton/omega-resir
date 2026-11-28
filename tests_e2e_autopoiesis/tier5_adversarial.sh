#!/bin/sh
# tier5_adversarial.sh — 29 Tier-5 White-Box Adversarial Hardening Cases

register_tier5() {
    e2e_reg "T5-ADV-01" "5" "F3" "case_t5_adv_01" "Regression BUG-01: chmod 200 memo.omem fails closed (exit 77) without wiping"
    e2e_reg "T5-ADV-02" "5" "F3" "case_t5_adv_02" "Regression BUG-02: evolve leaves memo.omem byte-identical on chips/outdir/oversize failures"
    e2e_reg "T5-ADV-03" "5" "F3" "case_t5_adv_03" "Regression BUG-03: evolve rejects embedded NUL bytes in chips TSV rows and comments (exit 74)"
    e2e_reg "T5-ADV-04" "5" "F5,F6" "case_t5_adv_04" "Regression BUG-04: capgraph rejects 0-op loop, dup loop, ACCESS outside loop, REGION inside loop (exit 70)"
    e2e_reg "T5-ADV-05" "5" "F5" "case_t5_adv_05" "capgraph NODE_FILE composition via init-node and post-mutated .ores tamper refusal (exit 77)"
    e2e_reg "T5-ADV-06" "5" "F6" "case_t5_adv_06" "capgraph cycle, cap escalation, Aegis crossing, u64 wrap, pure effect, edge mismatch, dup power"
    e2e_reg "T5-ADV-07" "5" "F6" "case_t5_adv_07" "capgraph rejects internal .ores POWER_MW/REQ_SMEM > node budget (73) & <144B proof (77)"
    e2e_reg "T5-ADV-08" "5" "F1,F2,F3" "case_t5_adv_08" "resir_evolve verify-omef, verify-proof, verify-memo pass valid and refuse 1-bit tamper (79/78/77)"
    e2e_reg "T5-ADV-09" "5" "F3,F4" "case_t5_adv_09" "OMTN01 kind=5 OMJB01 vaccine interop via resir_omtn mesh-pack-job + tamper refusal"
    e2e_reg "T5-ADV-10" "5" "F2" "case_t5_adv_10" "resir_evolve ORES03 with SEED passes and conflicting POWER_MW 12000 + MAX_ERR_Q16 4096 fails (72)"
    e2e_reg "T5-ADV-11" "5" "F8" "case_t5_adv_11" "resir_baremetal emit-manifest + OMCAPS01 A64E cross-check mismatch refusal (exit 75)"
    e2e_reg "T5-ADV-12" "5" "F8" "case_t5_adv_12" "verify-efi wrong subsystem=2, non-512-aligned +1B (75) & emit-bundle >=3500B .ores (74)"
    e2e_reg "T5-ADV-13" "5" "F9" "case_t5_adv_13" "check-gpu-honesty traversal (78), missing/NUL (78), missing/dual/suffix-smuggled gpu_silicon (79)"
    e2e_reg "T5-ADV-14" "5" "F7" "case_t5_adv_14" "resir_r3_proof 3-tier thermal adaptation (55000/75000/91500) & invalid bounds (70)"
    e2e_reg "T5-ADV-15" "5" "F3,F7" "case_t5_adv_15" "resir_r3_proof custom --key + verify-vaccine, bad --key (70), HOME fallback, warm chmod 444"
    e2e_reg "T5-ADV-16" "5" "F7" "case_t5_adv_16" "resir_r3_proof failure-atomicity on regular-file & chmod 555 empty out_dir (exit 70, no .r3tmp)"
    e2e_reg "T5-ADV-17" "5" "F8" "case_t5_adv_17" "Regression BUG-05: emit-bundle preflight/atomic commit on chmod 444 manifest.txt & capsule.omcaps (exit 70)"
    e2e_reg "T5-ADV-18" "5" "F8" "case_t5_adv_18" "Regression BUG-06: verify-efi rejects .text VirtualSize overlapping .bss (0x10000) & >SizeOfImage (0xffffffff) (exit 75)"
    e2e_reg "T5-ADV-19" "5" "F5,F6" "case_t5_adv_19" "Regression BUG-07: capgraph rejects in-loop metadata, zero dimensions, & ORES01/ORES02 OP mismatch (exit 70/74)"
    e2e_reg "T5-ADV-20" "5" "F4,F8" "case_t5_adv_20" "Regression BUG-08: baremetal accepts OMCAPS01 v2 (88B hdr) & OMWT01-bound ORESSD01 (flags=1, mlen=32); rejects tamper/mismatch"
    e2e_reg "T5-ADV-21" "5" "F8" "case_t5_adv_21" "Regression BUG-09: verify-efi rejects nsec=3 PE32+ extra section overlapping .text/.bss/.text-raw (exit 75)"
    e2e_reg "T5-ADV-22" "5" "F4,F7" "case_t5_adv_22" "Regression BUG-10: r3_weights.omwt passes resir_cc verify-weights across W4, TERNARY, and BIT1 regimes"
    e2e_reg "T5-ADV-23" "5" "F5,F6" "case_t5_adv_23" "Regression BUG-11: capgraph rejects o1_min, o1_dim512, o1_badfact, o2_cross, o3_bad_kvs, o2_h15_noheads (exit 70/72)"
    e2e_reg "T5-ADV-24" "5" "F8" "case_t5_adv_24" "Regression BUG-12: emit-bundle packs 4194304B PE32+ EFI + <4KB ORES/ORESSD01 without trapping (exit 0)"
    e2e_reg "T5-ADV-25" "5" "F1,F2" "case_t5_adv_25" "Regression BUG-13: resir_evolve evolve accepts # comment lines before header, between directives, indented, and in-loop"
    e2e_reg "T5-ADV-26" "5" "F2,F4" "case_t5_adv_26" "Regression BUG-14: resir_evolve accepts no-SEED ORES02/ORES03 and r3_thermal_adapter.ores defaulting SEED 1337, rejects dup SEED"
    e2e_reg "T5-ADV-27" "5" "F2,F4" "case_t5_adv_27" "Regression BUG-15: resir_evolve accepts ORES02 Aegis REGION/ACCESS (exit 0), rejects OOB/overlap (77) and ORES03-only dir (70)"
    e2e_reg "T5-ADV-28" "5" "F4,F5,F7" "case_t5_adv_28" "Regression BUG-16/17: r3_guarded.ores (ORES02 + GEMM_QUANT) passes resir_cc, capgraph compose/verify (0x0e), and evolve/verify-vaccine"
    e2e_reg "T5-ADV-29" "5" "F2,F4,F5" "case_t5_adv_29" "Regression BUG-16/17: ORES02 QUANT TERNARY/NVFP4/AUTO pass resir_cc, capgraph, evolve; ORES02 OP TOKEN_EMBED fails (70)"
}

case_t5_adv_01() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_ev" synth-fault power "$CASE_DIR/pw.omef" > "$CASE_DIR/s1.log" 2>&1 || return 1
    "$_ev" synth-fault packet "$CASE_DIR/pk.omef" > "$CASE_DIR/s2.log" 2>&1 || return 1
    "$_ev" evolve "$CASE_DIR/pw.omef" "$E2E_ROOT/programs/evolve_base.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out1" > "$CASE_DIR/e1.log" 2>&1 || return 1
    cp "$CASE_DIR/memo.omem" "$CASE_DIR/memo.bak"
    chmod 200 "$CASE_DIR/memo.omem"
    set +e
    "$_ev" evolve "$CASE_DIR/pk.omef" "$E2E_ROOT/programs/evolve_base.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out2" > "$CASE_DIR/e2.log" 2>&1
    _rc=$?
    set -e
    chmod 644 "$CASE_DIR/memo.omem"
    assert_exit 77 "$_rc" "evolve on chmod 200 memo.omem" || return 1
    assert_cmp "$CASE_DIR/memo.omem" "$CASE_DIR/memo.bak" || return 1
    if [ -e "$CASE_DIR/out2.seed" ] || [ -e "$CASE_DIR/out2.omtn" ] || [ -e "$CASE_DIR/memo.omem.evtmp" ]; then
        e2e_fail "unexpected output or staging artifact created on chmod 200 failure"
        return 1
    fi
    "$_ev" verify-vaccine "$CASE_DIR/out1.omtn" "$E2E_TEST_KEY64" "$CASE_DIR/memo.omem" > "$CASE_DIR/vv.log" 2>&1 || return 1
}

case_t5_adv_02() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_ev" synth-fault power "$CASE_DIR/pw.omef" > "$CASE_DIR/s1.log" 2>&1 || return 1
    "$_ev" synth-fault packet "$CASE_DIR/pk.omef" > "$CASE_DIR/s2.log" 2>&1 || return 1
    "$_ev" evolve "$CASE_DIR/pw.omef" "$E2E_ROOT/programs/evolve_base.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out1" > "$CASE_DIR/e1.log" 2>&1 || return 1
    cp "$CASE_DIR/memo.omem" "$CASE_DIR/memo.bak"

    # (a) missing --chips TSV
    set +e
    "$_ev" --chips "$CASE_DIR/missing.tsv" evolve "$CASE_DIR/pk.omef" "$E2E_ROOT/programs/evolve_base.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out2a" > "$CASE_DIR/ea.log" 2>&1
    _rca=$?
    set -e
    assert_nonzero "$_rca" "evolve with missing --chips" || return 1
    assert_cmp "$CASE_DIR/memo.omem" "$CASE_DIR/memo.bak" || return 1

    # (b) nonexistent output parent directory
    set +e
    "$_ev" evolve "$CASE_DIR/pk.omef" "$E2E_ROOT/programs/evolve_base.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/no_such_dir/out2b" > "$CASE_DIR/eb.log" 2>&1
    _rcb=$?
    set -e
    assert_exit 70 "$_rcb" "evolve with nonexistent out_dir" || return 1
    assert_cmp "$CASE_DIR/memo.omem" "$CASE_DIR/memo.bak" || return 1

    # (c) 56-row oversize --chips (ORESSD01 >= 4096 bytes)
    awk 'BEGIN{
        for (i=1; i<=56; i++) {
            printf "grace-x925-node-%02d\tNVIDIA\tGrace-X925-Family-%02d\t0\t1\tarm64-linux\t30\t32\t0\t4\t64\t2048\t4\t399\ts\n", i, i
        }
    }' > "$CASE_DIR/chips56.tsv"
    set +e
    "$_ev" --chips "$CASE_DIR/chips56.tsv" evolve "$CASE_DIR/pk.omef" "$E2E_ROOT/programs/evolve_base.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out2c" > "$CASE_DIR/ec.log" 2>&1
    _rcc=$?
    set -e
    assert_exit 74 "$_rcc" "evolve with 56-row oversize --chips" || return 1
    assert_cmp "$CASE_DIR/memo.omem" "$CASE_DIR/memo.bak" || return 1
    if [ -e "$CASE_DIR/out2c.seed" ] || [ -e "$CASE_DIR/out2c.omtn" ] || [ -e "$CASE_DIR/memo.omem.evtmp" ]; then
        e2e_fail "unexpected output or staging file after oversize chips failure"
        return 1
    fi
}

case_t5_adv_03() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_ev" synth-fault power "$CASE_DIR/pw.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    printf 'grace-x925\tNV\000IDIA\tGrace-X925\t0\t1\tarm64-linux\t30\t32\t0\t4\t64\t2048\t4\t399\ts\n' \
        > "$CASE_DIR/nul_row.tsv"
    printf '# comment\000pad\ngrace-x925\tNVIDIA\tGrace-X925\t0\t1\tarm64-linux\t30\t32\t0\t4\t64\t2048\t4\t399\ts\n' \
        > "$CASE_DIR/nul_cmt.tsv"

    set +e
    "$_ev" --chips "$CASE_DIR/nul_row.tsv" evolve "$CASE_DIR/pw.omef" "$E2E_ROOT/programs/evolve_base.ores" \
        "$CASE_DIR/memo_r.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out_r" > "$CASE_DIR/er.log" 2>&1
    _rc1=$?
    "$_ev" --chips "$CASE_DIR/nul_cmt.tsv" evolve "$CASE_DIR/pw.omef" "$E2E_ROOT/programs/evolve_base.ores" \
        "$CASE_DIR/memo_c.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out_c" > "$CASE_DIR/ec.log" 2>&1
    _rc2=$?
    set -e
    assert_exit 74 "$_rc1" "evolve NUL byte in chip row" || return 1
    assert_exit 74 "$_rc2" "evolve NUL byte in comment row" || return 1
    for _p in "$CASE_DIR/out_r.seed" "$CASE_DIR/out_r.omtn" "$CASE_DIR/memo_r.omem" \
              "$CASE_DIR/out_c.seed" "$CASE_DIR/out_c.omtn" "$CASE_DIR/memo_c.omem"; do
        if [ -e "$_p" ]; then
            e2e_fail "NUL TSV failure emitted artifact: $_p"
            return 1
        fi
    done
}

case_t5_adv_04() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    cat > "$CASE_DIR/zero_op.ores" << 'EOF'
ORES02
NAME zero_op
LAYERS 2
HIDDEN 64
HEADS 4
QUANT W4
SEED 1337
REGION 0 1 4096 4096
BEGIN_RESIDENT_LOOP
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/dup_loop.ores" << 'EOF'
ORES02
NAME dup_loop
LAYERS 2
HIDDEN 64
HEADS 4
QUANT W4
SEED 1337
REGION 0 1 4096 4096
BEGIN_RESIDENT_LOOP
ACCESS 0 0 256
OP RMSNORM
END_RESIDENT_LOOP
BEGIN_RESIDENT_LOOP
OP ROPE
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/acc_out.ores" << 'EOF'
ORES02
NAME acc_out
LAYERS 2
HIDDEN 64
HEADS 4
QUANT W4
SEED 1337
REGION 0 1 4096 4096
ACCESS 0 0 256
BEGIN_RESIDENT_LOOP
OP RMSNORM
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/reg_in.ores" << 'EOF'
ORES02
NAME reg_in
LAYERS 2
HIDDEN 64
HEADS 4
QUANT W4
SEED 1337
REGION 0 1 4096 2048
BEGIN_RESIDENT_LOOP
REGION 1 1 6144 2048
ACCESS 0 0 256
OP RMSNORM
END_RESIDENT_LOOP
EOF
    for _k in zero_op dup_loop acc_out reg_in; do
        _sha=$(e2e_sha256 "$CASE_DIR/${_k}.ores")
        e2e_write_omcg_spec "$CASE_DIR/${_k}.omcg" 20000 65536 \
            "NODE n0 $CASE_DIR/${_k}.ores $_sha 0x1f 5000 16384 1 4096 4096"
        set +e
        "$_cg" compose "$CASE_DIR/${_k}.omcg" "$CASE_DIR/${_k}.proof" > "$CASE_DIR/${_k}.log" 2>&1
        _rc=$?
        set -e
        assert_exit 70 "$_rc" "capgraph compose ${_k}" || return 1
    done
}

case_t5_adv_05() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    cp "$E2E_FIXTURES/valid_cap_pure_a.ores" "$CASE_DIR/mod_a.ores"
    "$_cg" init-node "$CASE_DIR/mod_a.ores" 0x1f 5000 16384 1 4096 4096 "$CASE_DIR/n1.omcg_node" > "$CASE_DIR/in.log" 2>&1 || return 1
    assert_grep '^OMCG_NODE01' "$CASE_DIR/n1.omcg_node" || return 1
    e2e_write_omcg_spec "$CASE_DIR/nf.omcg" 20000 65536 \
        "NODE_FILE n1 $CASE_DIR/n1.omcg_node"
    "$_cg" compose "$CASE_DIR/nf.omcg" "$CASE_DIR/nf.proof" > "$CASE_DIR/c1.log" 2>&1 || return 1
    "$_cg" verify "$CASE_DIR/nf.proof" > "$CASE_DIR/v1.log" 2>&1 || return 1
    e2e_flip_byte "$CASE_DIR/mod_a.ores" "$CASE_DIR/mod_a_mut.ores" 12 32 || return 1
    mv -f "$CASE_DIR/mod_a_mut.ores" "$CASE_DIR/mod_a.ores"
    set +e
    "$_cg" compose "$CASE_DIR/nf.omcg" "$CASE_DIR/nf2.proof" > "$CASE_DIR/c2.log" 2>&1
    _rc=$?
    set -e
    assert_exit 77 "$_rc" "NODE_FILE mutated .ores" || return 1
}

case_t5_adv_06() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    for _pair in \
        "cap_neg_cycle.omcg:78" \
        "cap_neg_cap_escalation.omcg:72" \
        "cap_neg_bridge_kernel.omcg:76" \
        "cap_neg_kernel_gpu_alien.omcg:76" \
        "cap_neg_u64_wrap.omcg:75" \
        "cap_neg_pure.omcg:74" \
        "cap_neg_edge_mismatch.omcg:79" \
        "cap_neg_dup_omcg_power.omcg:70" \
        "cap_neg_dup_ores_power.omcg:70"
    do
        _file="${_pair%:*}"
        _exp="${_pair#*:}"
        set +e
        (cd "$E2E_ROOT" && "$_cg" compose "programs/$_file" "$CASE_DIR/${_file}.proof" > "$CASE_DIR/${_file}.log" 2>&1)
        _rc=$?
        set -e
        assert_exit "$_exp" "$_rc" "capgraph compose $_file" || return 1
    done
}

case_t5_adv_07() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    cat > "$CASE_DIR/high_pwr.ores" << 'EOF'
ORES03
NAME high_pwr
LAYERS 2
HIDDEN 64
HEADS 4
QUANT W4
SEED 1337
POWER_MW 9000
REGION 0 1 4096 4096
BEGIN_RESIDENT_LOOP
ACCESS 0 0 256
OP RMSNORM
END_RESIDENT_LOOP
EOF
    _sp=$(e2e_sha256 "$CASE_DIR/high_pwr.ores")
    e2e_write_omcg_spec "$CASE_DIR/hp.omcg" 20000 65536 \
        "NODE hp $CASE_DIR/high_pwr.ores $_sp 0x1f 5000 16384 1 4096 4096"
    set +e
    "$_cg" compose "$CASE_DIR/hp.omcg" "$CASE_DIR/hp.proof" > "$CASE_DIR/hp.log" 2>&1
    _rc1=$?
    set -e
    assert_exit 73 "$_rc1" "capgraph .ores POWER_MW > node budget" || return 1

    cat > "$CASE_DIR/high_smem.ores" << 'EOF'
ORES02
NAME high_smem
LAYERS 2
HIDDEN 64
HEADS 4
QUANT W4
SEED 1337
REQ_SMEM 32768
REGION 0 1 4096 4096
BEGIN_RESIDENT_LOOP
ACCESS 0 0 256
OP RMSNORM
END_RESIDENT_LOOP
EOF
    _ss=$(e2e_sha256 "$CASE_DIR/high_smem.ores")
    e2e_write_omcg_spec "$CASE_DIR/hs.omcg" 20000 65536 \
        "NODE hs $CASE_DIR/high_smem.ores $_ss 0x1f 5000 16384 1 4096 4096"
    set +e
    "$_cg" compose "$CASE_DIR/hs.omcg" "$CASE_DIR/hs.proof" > "$CASE_DIR/hs.log" 2>&1
    _rc2=$?
    set -e
    assert_exit 73 "$_rc2" "capgraph .ores REQ_SMEM > node ram_bytes" || return 1

    (cd "$E2E_ROOT" && "$_cg" compose "$E2E_FIXTURES/valid_cap_1node.omcg" "$CASE_DIR/ok.proof" > "$CASE_DIR/ok.log" 2>&1) || return 1
    dd if="$CASE_DIR/ok.proof" of="$CASE_DIR/trunc.proof" bs=1 count=143 2>/dev/null
    set +e
    "$_cg" verify "$CASE_DIR/trunc.proof" > "$CASE_DIR/tv.log" 2>&1
    _rc3=$?
    set -e
    assert_exit 77 "$_rc3" "capgraph verify <144B truncated proof" || return 1
}

case_t5_adv_08() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_ev" synth-fault power "$CASE_DIR/ok.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    "$_ev" evolve "$CASE_DIR/ok.omef" "$E2E_ROOT/programs/evolve_base.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out" > "$CASE_DIR/e.log" 2>&1 || return 1

    "$_ev" verify-omef "$CASE_DIR/ok.omef" > "$CASE_DIR/ve_ok.log" 2>&1 || return 1
    "$_ev" verify-proof "$CASE_DIR/out.omsp" > "$CASE_DIR/vp_ok.log" 2>&1 || return 1
    "$_ev" verify-memo "$CASE_DIR/memo.omem" > "$CASE_DIR/vm_ok.log" 2>&1 || return 1

    e2e_flip_byte "$CASE_DIR/ok.omef" "$CASE_DIR/bad.omef" 120 1 || return 1
    e2e_flip_byte "$CASE_DIR/out.omsp" "$CASE_DIR/bad.omsp" 200 1 || return 1
    e2e_flip_byte "$CASE_DIR/memo.omem" "$CASE_DIR/bad.omem" 88 1 || return 1

    set +e
    "$_ev" verify-omef "$CASE_DIR/bad.omef" > "$CASE_DIR/ve_bad.log" 2>&1; _r1=$?
    "$_ev" verify-proof "$CASE_DIR/bad.omsp" > "$CASE_DIR/vp_bad.log" 2>&1; _r2=$?
    "$_ev" verify-memo "$CASE_DIR/bad.omem" > "$CASE_DIR/vm_bad.log" 2>&1; _r3=$?
    set -e
    assert_exit 79 "$_r1" "verify-omef 1-bit tamper" || return 1
    assert_exit 78 "$_r2" "verify-proof 1-bit tamper" || return 1
    assert_exit 77 "$_r3" "verify-memo 1-bit tamper" || return 1
}

case_t5_adv_09() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _ot=$(e2e_require_bin resir_omtn RESIR_OMTN_BIN) || return 1
    "$_ev" synth-fault power "$CASE_DIR/pw.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    "$_ev" evolve "$CASE_DIR/pw.omef" "$E2E_ROOT/programs/evolve_base.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out" > "$CASE_DIR/e.log" 2>&1 || return 1
    _insha=$(e2e_sha256 "$CASE_DIR/pw.omef")

    "$_ot" mesh-pack-job "$E2E_TEST_KEY64" 1 1 "$CASE_DIR/out.seed" "$_insha" "allow_bit1" "$CASE_DIR/jb.omtn" > "$CASE_DIR/mp.log" 2>&1 || return 1
    "$_ev" verify-vaccine "$CASE_DIR/jb.omtn" "$E2E_TEST_KEY64" "$CASE_DIR/memo.omem" > "$CASE_DIR/vv_ok.log" 2>&1 || return 1
    assert_grep 'kind=5' "$CASE_DIR/vv_ok.log" || return 1

    # Tamper 1 byte in packed OMTN01 frame (policy/ciphertext)
    e2e_flip_byte "$CASE_DIR/jb.omtn" "$CASE_DIR/jb_bad_mac.omtn" 100 1 || return 1
    set +e
    "$_ev" verify-vaccine "$CASE_DIR/jb_bad_mac.omtn" "$E2E_TEST_KEY64" "$CASE_DIR/memo.omem" > "$CASE_DIR/vv_b1.log" 2>&1
    _rc1=$?
    set -e
    assert_nonzero "$_rc1" "verify-vaccine kind=5 frame tamper" || return 1

    # Pack a 1-byte tampered inner ORESSD01 payload inside valid OMJB01/OMTN01 MAC
    e2e_flip_byte "$CASE_DIR/out.seed" "$CASE_DIR/bad.seed" 100 1 || return 1
    "$_ot" mesh-pack-job "$E2E_TEST_KEY64" 1 1 "$CASE_DIR/bad.seed" "$_insha" "allow_bit1" "$CASE_DIR/jb_bad_sd.omtn" > "$CASE_DIR/mp2.log" 2>&1 || return 1
    set +e
    "$_ev" verify-vaccine "$CASE_DIR/jb_bad_sd.omtn" "$E2E_TEST_KEY64" "$CASE_DIR/memo.omem" > "$CASE_DIR/vv_b2.log" 2>&1
    _rc2=$?
    set -e
    assert_nonzero "$_rc2" "verify-vaccine kind=5 inner ORESSD01 tamper" || return 1
}

case_t5_adv_10() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_ev" synth-fault power "$CASE_DIR/pw.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    cat > "$CASE_DIR/o3_ok.ores" << 'EOF'
ORES03
NAME o3_valid
LAYERS 2
HIDDEN 64
HEADS 4
QUANT AUTO
KV_SLOTS 16
VOCAB 64
MAX_TOKENS 8
SEED 1337
REGION 0 1 0 32768
CONTRACT_EXACT
BEGIN_RESIDENT_LOOP
ACCESS 0 0 8192
OP TOKEN_EMBED
OP RMSNORM
OP ROPE
OP GEMM_QUANT
OP ATTENTION_GQA
OP KV_CACHE_STEP
OP SWIGLU
OP RESIDUAL_ADD
OP LM_HEAD_ARGMAX
END_RESIDENT_LOOP
EOF
    "$_ev" evolve "$CASE_DIR/pw.omef" "$CASE_DIR/o3_ok.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/ok" > "$CASE_DIR/e_ok.log" 2>&1 || return 1
    assert_magic "$CASE_DIR/ok.omsp" OMSP01 || return 1

    cat > "$CASE_DIR/o3_conflict.ores" << 'EOF'
ORES03
NAME o3_conflict
LAYERS 2
HIDDEN 64
HEADS 4
QUANT AUTO
KV_SLOTS 16
VOCAB 64
MAX_TOKENS 8
SEED 1337
POWER_MW 12000
MAX_ERR_Q16 4096
REGION 0 1 0 32768
CONTRACT_EXACT
BEGIN_RESIDENT_LOOP
ACCESS 0 0 8192
OP GEMM_QUANT
END_RESIDENT_LOOP
EOF
    set +e
    "$_ev" evolve "$CASE_DIR/pw.omef" "$CASE_DIR/o3_conflict.ores" \
        "$CASE_DIR/memo2.omem" "$E2E_TEST_KEY64" "$CASE_DIR/bad" > "$CASE_DIR/e_bad.log" 2>&1
    _rc=$?
    set -e
    assert_exit 72 "$_rc" "evolve ORES03 POWER_MW 12000 + MAX_ERR_Q16 4096" || return 1
}

case_t5_adv_11() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    "$_bm" emit-manifest "$E2E_ROOT/baremetal_artifacts/BOOTAA64.EFI" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/man.txt" > "$CASE_DIR/em.log" 2>&1 || return 1
    assert_grep 'gpu_silicon=NOT_RUN' "$CASE_DIR/man.txt" || return 1

    mkdir -p "$CASE_DIR/bun" "$CASE_DIR/bun2"
    "$_bm" emit-bundle "$CASE_DIR/bun" "$E2E_FIXTURES/valid_ores02.ores" > "$CASE_DIR/eb.log" 2>&1 || return 1
    e2e_flip_byte "$CASE_DIR/bun/BOOTAA64.EFI" "$CASE_DIR/mod.efi" 512 1 || return 1
    "$_bm" verify-efi "$CASE_DIR/mod.efi" > "$CASE_DIR/ve.log" 2>&1 || return 1

    set +e
    "$_bm" emit-manifest "$CASE_DIR/mod.efi" "$CASE_DIR/bun/capsule.omcaps" "$CASE_DIR/man_bad.txt" > "$CASE_DIR/em_bad.log" 2>&1
    _rc1=$?
    "$_bm" emit-bundle "$CASE_DIR/bun2" "$CASE_DIR/bun/capsule.omcaps" "$CASE_DIR/mod.efi" > "$CASE_DIR/eb_bad.log" 2>&1
    _rc2=$?
    set -e
    assert_exit 75 "$_rc1" "emit-manifest OMCAPS01 A64E mismatch" || return 1
    assert_exit 75 "$_rc2" "emit-bundle OMCAPS01 A64E mismatch" || return 1
}

case_t5_adv_12() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    cp "$E2E_ROOT/baremetal_artifacts/BOOTAA64.EFI" "$CASE_DIR/bad_subsys.efi"
    _pe=$(e2e_read_u32_le "$CASE_DIR/bad_subsys.efi" 60)
    _sub_off=$(( _pe + 92 ))
    e2e_patch_byte_octal "$CASE_DIR/bad_subsys.efi" "$_sub_off" 002 || return 1
    e2e_patch_byte_octal "$CASE_DIR/bad_subsys.efi" "$(( _sub_off + 1 ))" 000 || return 1

    cp "$E2E_ROOT/baremetal_artifacts/BOOTAA64.EFI" "$CASE_DIR/non512.efi"
    printf 'A' >> "$CASE_DIR/non512.efi"

    _pad=$(awk 'BEGIN{s=""; for(i=0;i<3400;i++) s=s "A"; print s}')
    awk -v line="FACT PAD=${_pad}" '/^BEGIN_RESIDENT_LOOP/{print line} {print}' \
        "$E2E_FIXTURES/valid_ores02.ores" > "$CASE_DIR/oversize.ores"
    assert_file_size_ge "$CASE_DIR/oversize.ores" 3500 || return 1

    mkdir -p "$CASE_DIR/bun_os"
    set +e
    "$_bm" verify-efi "$CASE_DIR/bad_subsys.efi" > "$CASE_DIR/v1.log" 2>&1; _rc1=$?
    "$_bm" verify-efi "$CASE_DIR/non512.efi" > "$CASE_DIR/v2.log" 2>&1; _rc2=$?
    "$_bm" emit-bundle "$CASE_DIR/bun_os" "$CASE_DIR/oversize.ores" > "$CASE_DIR/eb.log" 2>&1; _rc3=$?
    set -e
    assert_exit 75 "$_rc1" "verify-efi wrong subsystem=2" || return 1
    assert_exit 75 "$_rc2" "verify-efi non-512-aligned +1B" || return 1
    assert_exit 74 "$_rc3" "emit-bundle >=3500B .ores" || return 1
}

case_t5_adv_13() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    printf 'gpu_silicon=NOT_RUN\000\n' > "$CASE_DIR/nul.txt"
    printf 'status=OK\n' > "$CASE_DIR/missing_gs.txt"
    printf 'gpu_silicon=NOT_RUN\ngpu_silicon=PASS\n' > "$CASE_DIR/dual_gs.txt"
    printf 'gpu_silicon=NOT_RUN_FAKE\n' > "$CASE_DIR/fake_gs.txt"

    set +e
    "$_bm" check-gpu-honesty "/sys/bus/pci/devices/../000f:01:00.0" > "$CASE_DIR/h1.log" 2>&1; _r1=$?
    "$_bm" check-gpu-honesty "$CASE_DIR/no_such_receipt.txt" > "$CASE_DIR/h2.log" 2>&1; _r2=$?
    "$_bm" check-gpu-honesty "$CASE_DIR/nul.txt" > "$CASE_DIR/h3.log" 2>&1; _r3=$?
    "$_bm" check-gpu-honesty "$CASE_DIR/missing_gs.txt" > "$CASE_DIR/h4.log" 2>&1; _r4=$?
    "$_bm" check-gpu-honesty "$CASE_DIR/dual_gs.txt" > "$CASE_DIR/h5.log" 2>&1; _r5=$?
    "$_bm" check-gpu-honesty "$CASE_DIR/fake_gs.txt" > "$CASE_DIR/h6.log" 2>&1; _r6=$?
    set -e
    assert_exit 78 "$_r1" "check-gpu-honesty PCI traversal" || return 1
    assert_exit 78 "$_r2" "check-gpu-honesty missing receipt" || return 1
    assert_exit 78 "$_r3" "check-gpu-honesty NUL byte" || return 1
    assert_exit 79 "$_r4" "check-gpu-honesty missing gpu_silicon" || return 1
    assert_exit 79 "$_r5" "check-gpu-honesty dual gpu_silicon" || return 1
    assert_exit 79 "$_r6" "check-gpu-honesty suffix-smuggled NOT_RUN_FAKE" || return 1
}

case_t5_adv_14() {
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    printf '55000\n' > "$CASE_DIR/t55.txt"
    printf '75000\n' > "$CASE_DIR/t75.txt"
    printf '91500\n' > "$CASE_DIR/t91.txt"
    mkdir -p "$CASE_DIR/o55" "$CASE_DIR/o75" "$CASE_DIR/o91" "$CASE_DIR/obad"

    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/o55" --thermal-file "$CASE_DIR/t55.txt" > "$CASE_DIR/l55.log" 2>&1 || return 1
    assert_grep 'adapted_quant=W4' "$CASE_DIR/o55/r3_proof_receipt.txt" || return 1
    assert_grep 'adapted_power_mw=25000' "$CASE_DIR/o55/r3_proof_receipt.txt" || return 1

    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/o75" --thermal-file "$CASE_DIR/t75.txt" > "$CASE_DIR/l75.log" 2>&1 || return 1
    assert_grep 'adapted_quant=TERNARY' "$CASE_DIR/o75/r3_proof_receipt.txt" || return 1
    assert_grep 'adapted_power_mw=18000' "$CASE_DIR/o75/r3_proof_receipt.txt" || return 1

    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/o91" --thermal-file "$CASE_DIR/t91.txt" > "$CASE_DIR/l91.log" 2>&1 || return 1
    assert_grep 'adapted_quant=BIT1' "$CASE_DIR/o91/r3_proof_receipt.txt" || return 1
    assert_grep 'adapted_power_mw=12000' "$CASE_DIR/o91/r3_proof_receipt.txt" || return 1

    printf '999\n' > "$CASE_DIR/t_low.txt"
    printf '200001\n' > "$CASE_DIR/t_high.txt"
    printf '75000 extra\n' > "$CASE_DIR/t_extra.txt"
    set +e
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/obad" --thermal-file "$CASE_DIR/t_low.txt" > "$CASE_DIR/bl1.log" 2>&1; _b1=$?
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/obad" --thermal-file "$CASE_DIR/t_high.txt" > "$CASE_DIR/bl2.log" 2>&1; _b2=$?
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/obad" --thermal-file "$CASE_DIR/t_extra.txt" > "$CASE_DIR/bl3.log" 2>&1; _b3=$?
    set -e
    assert_exit 70 "$_b1" "thermal 999 rejected" || return 1
    assert_exit 70 "$_b2" "thermal 200001 rejected" || return 1
    assert_exit 70 "$_b3" "thermal trailing text rejected" || return 1
}

case_t5_adv_15() {
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _ckey="fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210"
    mkdir -p "$CASE_DIR/out1" "$CASE_DIR/out2" "$CASE_DIR/out3" "$CASE_DIR/out_bad"

    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/out1" --key "$_ckey" > "$CASE_DIR/l1.log" 2>&1 || return 1
    "$_ev" verify-vaccine "$CASE_DIR/out1/r3_vaccine.omtn" "$_ckey" "$CASE_DIR/memo.omem" > "$CASE_DIR/vv.log" 2>&1 || return 1

    set +e
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/out_bad" --key "deadbeef" > "$CASE_DIR/bk1.log" 2>&1; _bk1=$?
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/out_bad" --key "zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz" > "$CASE_DIR/bk2.log" 2>&1; _bk2=$?
    set -e
    assert_exit 70 "$_bk1" "short --key rejected" || return 1
    assert_exit 70 "$_bk2" "non-hex --key rejected" || return 1

    HOME=/nonexistent "$_r3" run "$CASE_DIR/memo2.omem" "$CASE_DIR/out2" > "$CASE_DIR/l2.log" 2>&1 || return 1
    assert_grep 'golden_bpe_probed=NO' "$CASE_DIR/out2/r3_proof_receipt.txt" || return 1
    assert_grep 'golden_ckpt_probed=NO' "$CASE_DIR/out2/r3_proof_receipt.txt" || return 1
    assert_grep 'gpu_silicon=NOT_RUN' "$CASE_DIR/out2/r3_proof_receipt.txt" || return 1

    chmod 444 "$CASE_DIR/memo.omem"
    set +e
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/out3" --key "$_ckey" > "$CASE_DIR/l3.log" 2>&1
    _rw=$?
    set -e
    chmod 644 "$CASE_DIR/memo.omem"
    assert_exit 0 "$_rw" "warm hit on chmod 444 memo.omem" || return 1
    assert_grep 'omem_cache_hit=1' "$CASE_DIR/out3/r3_proof_receipt.txt" || return 1
}

case_t5_adv_16() {
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    mkdir -p "$CASE_DIR/seed_out" "$CASE_DIR/ro_dir"
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/seed_out" > "$CASE_DIR/l1.log" 2>&1 || return 1
    cp "$CASE_DIR/memo.omem" "$CASE_DIR/memo.bak"

    : > "$CASE_DIR/reg_file"
    set +e
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/reg_file" > "$CASE_DIR/f1.log" 2>&1
    _rc1=$?
    set -e
    assert_exit 70 "$_rc1" "out_dir is a regular file" || return 1
    assert_cmp "$CASE_DIR/memo.omem" "$CASE_DIR/memo.bak" || return 1

    chmod 555 "$CASE_DIR/ro_dir"
    set +e
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/ro_dir" > "$CASE_DIR/f2.log" 2>&1
    _rc2=$?
    set -e
    chmod 755 "$CASE_DIR/ro_dir"
    assert_exit 70 "$_rc2" "out_dir is chmod 555 empty dir" || return 1
    assert_cmp "$CASE_DIR/memo.omem" "$CASE_DIR/memo.bak" || return 1
    _left=$(ls -A "$CASE_DIR/ro_dir" || true)
    if [ -n "$_left" ] || [ -e "$CASE_DIR/memo.omem.r3tmp" ]; then
        e2e_fail "unexpected files or .r3tmp leftovers after failure"
        return 1
    fi
}

case_t5_adv_17() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    mkdir -p "$CASE_DIR/bun" "$CASE_DIR/bak"
    "$_bm" emit-bundle "$CASE_DIR/bun" "$E2E_ROOT/programs/evolve_base.ores" > "$CASE_DIR/seed.log" 2>&1 || return 1
    cp "$CASE_DIR/bun/BOOTAA64.EFI" "$CASE_DIR/bak/BOOTAA64.EFI"
    cp "$CASE_DIR/bun/payload.seed" "$CASE_DIR/bak/payload.seed"
    cp "$CASE_DIR/bun/capsule.omcaps" "$CASE_DIR/bak/capsule.omcaps"
    cp "$CASE_DIR/bun/manifest.txt" "$CASE_DIR/bak/manifest.txt"

    chmod 444 "$CASE_DIR/bun/manifest.txt"
    set +e
    "$_bm" emit-bundle "$CASE_DIR/bun" "$E2E_ROOT/programs/cap_host_pure.ores" > "$CASE_DIR/m444.log" 2>&1
    _rc1=$?
    set -e
    chmod 644 "$CASE_DIR/bun/manifest.txt"
    assert_exit 70 "$_rc1" "emit-bundle chmod 444 manifest.txt" || return 1
    for _f in BOOTAA64.EFI payload.seed capsule.omcaps manifest.txt; do
        assert_cmp "$CASE_DIR/bun/$_f" "$CASE_DIR/bak/$_f" || return 1
    done
    _tmp1=$(ls -A "$CASE_DIR/bun" | grep '\.bmtmp$' || true)
    if [ -n "$_tmp1" ]; then
        e2e_fail "leftover .bmtmp after chmod 444 manifest.txt: $_tmp1"
        return 1
    fi

    chmod 444 "$CASE_DIR/bun/capsule.omcaps"
    set +e
    "$_bm" emit-bundle "$CASE_DIR/bun" "$E2E_ROOT/programs/cap_host_pure.ores" > "$CASE_DIR/c444.log" 2>&1
    _rc2=$?
    set -e
    chmod 644 "$CASE_DIR/bun/capsule.omcaps"
    assert_exit 70 "$_rc2" "emit-bundle chmod 444 capsule.omcaps" || return 1
    for _f in BOOTAA64.EFI payload.seed capsule.omcaps manifest.txt; do
        assert_cmp "$CASE_DIR/bun/$_f" "$CASE_DIR/bak/$_f" || return 1
    done
    _tmp2=$(ls -A "$CASE_DIR/bun" | grep '\.bmtmp$' || true)
    if [ -n "$_tmp2" ]; then
        e2e_fail "leftover .bmtmp after chmod 444 capsule.omcaps: $_tmp2"
        return 1
    fi
}

case_t5_adv_18() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    "$_bm" verify-efi "$E2E_ROOT/baremetal_artifacts/BOOTAA64.EFI" > "$CASE_DIR/ok.log" 2>&1 || return 1
    _pe=$(e2e_read_u32_le "$E2E_ROOT/baremetal_artifacts/BOOTAA64.EFI" 60)
    _vs0_off=$(( _pe + 24 + 240 + 8 ))

    cp "$E2E_ROOT/baremetal_artifacts/BOOTAA64.EFI" "$CASE_DIR/ovl_bss.efi"
    e2e_patch_byte_octal "$CASE_DIR/ovl_bss.efi" "$_vs0_off" 000 || return 1
    e2e_patch_byte_octal "$CASE_DIR/ovl_bss.efi" "$(( _vs0_off + 1 ))" 000 || return 1
    e2e_patch_byte_octal "$CASE_DIR/ovl_bss.efi" "$(( _vs0_off + 2 ))" 001 || return 1
    e2e_patch_byte_octal "$CASE_DIR/ovl_bss.efi" "$(( _vs0_off + 3 ))" 000 || return 1

    cp "$E2E_ROOT/baremetal_artifacts/BOOTAA64.EFI" "$CASE_DIR/ovl_img.efi"
    e2e_patch_byte_octal "$CASE_DIR/ovl_img.efi" "$_vs0_off" 377 || return 1
    e2e_patch_byte_octal "$CASE_DIR/ovl_img.efi" "$(( _vs0_off + 1 ))" 377 || return 1
    e2e_patch_byte_octal "$CASE_DIR/ovl_img.efi" "$(( _vs0_off + 2 ))" 377 || return 1
    e2e_patch_byte_octal "$CASE_DIR/ovl_img.efi" "$(( _vs0_off + 3 ))" 377 || return 1

    set +e
    "$_bm" verify-efi "$CASE_DIR/ovl_bss.efi" > "$CASE_DIR/v1.log" 2>&1; _rc1=$?
    "$_bm" verify-efi "$CASE_DIR/ovl_img.efi" > "$CASE_DIR/v2.log" 2>&1; _rc2=$?
    set -e
    assert_exit 75 "$_rc1" "verify-efi .text VirtualSize 0x10000 overlapping .bss" || return 1
    assert_exit 75 "$_rc2" "verify-efi .text VirtualSize 0xffffffff exceeding SizeOfImage" || return 1
}

case_t5_adv_19() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    cat > "$CASE_DIR/inloop_meta.ores" << 'EOF'
ORES03
NAME inloop_meta
LAYERS 1
HIDDEN 64
HEADS 4
QUANT W4
POWER_MW 5000
REGION 0 1 0 4096
BEGIN_RESIDENT_LOOP
REQ_SMEM 1024
LAYERS 99
ACCESS 0 0 256
OP RMSNORM
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/zero_dims.ores" << 'EOF'
ORES02
NAME zero_dims
LAYERS 0
HIDDEN 0
HEADS 0
QUANT W4
REGION 0 1 0 4096
BEGIN_RESIDENT_LOOP
ACCESS 0 0 256
OP RMSNORM
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/o1_o2op.ores" << 'EOF'
ORES01
NAME o1_o2op
DIM 1024
CYCLES 16
REV_STEPS 1000
REQ_SMEM 4096
FACT PROOF=ZERO_SWAP
REGION 0 1 0 4096
BEGIN_RESIDENT_LOOP
ACCESS 0 0 256
OP RMSNORM
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/inloop_pwr.ores" << 'EOF'
ORES03
NAME inloop_pwr
LAYERS 1
HIDDEN 64
HEADS 4
QUANT W4
REGION 0 1 0 4096
BEGIN_RESIDENT_LOOP
POWER_MW 5000
ACCESS 0 0 256
OP RMSNORM
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/zero_heads.ores" << 'EOF'
ORES02
NAME zero_heads
LAYERS 1
HIDDEN 64
HEADS 0
QUANT W4
REGION 0 1 0 4096
BEGIN_RESIDENT_LOOP
ACCESS 0 0 256
OP RMSNORM
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/o2_o3op.ores" << 'EOF'
ORES02
NAME o2_o3op
LAYERS 1
HIDDEN 64
HEADS 4
QUANT W4
REGION 0 1 0 4096
BEGIN_RESIDENT_LOOP
ACCESS 0 0 256
OP TOKEN_EMBED
END_RESIDENT_LOOP
EOF
    for _k in inloop_meta zero_dims o1_o2op inloop_pwr zero_heads o2_o3op; do
        _sha=$(e2e_sha256 "$CASE_DIR/${_k}.ores")
        e2e_write_omcg_spec "$CASE_DIR/${_k}.omcg" 20000 65536 \
            "NODE n0 $CASE_DIR/${_k}.ores $_sha 0x1f 5000 16384 1 0 4096"
        set +e
        "$_cg" compose "$CASE_DIR/${_k}.omcg" "$CASE_DIR/${_k}.proof" > "$CASE_DIR/${_k}.log" 2>&1
        _rc=$?
        set -e
        if [ "$_rc" -ne 70 ] && [ "$_rc" -ne 74 ]; then
            e2e_fail "capgraph compose ${_k} expected exit 70 or 74, got $_rc"
            return 1
        fi
    done
}

case_t5_adv_20() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    _cp="$E2E_ROOT/build_autopoiesis/m4/sib/resir_capsule"
    if [ ! -x "$_cp" ]; then
        _cp=$(e2e_require_bin resir_capsule RESIR_CAPSULE_BIN) || return 1
    fi
    _rt="$E2E_ROOT/build_autopoiesis/m4/sib/resir_tool"
    if [ ! -x "$_rt" ]; then
        _rt=$(e2e_require_bin resir_tool RESIR_TOOL_BIN) || return 1
    fi
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1

    # (a) OMCAPS01 v2 (88B header) from main:resir_capsule accepted by emit-manifest & emit-bundle
    "$_cp" pack "$CASE_DIR/v2_a64e.omcaps" "$E2E_ROOT/programs/evolve_base.ores" \
        "$E2E_ROOT/chips.tsv" - "$E2E_ROOT/baremetal_artifacts/BOOTAA64.EFI" > "$CASE_DIR/pk_v2.log" 2>&1 || return 1
    assert_grep 'version=2' "$CASE_DIR/pk_v2.log" || return 1

    "$_bm" emit-manifest "$E2E_ROOT/baremetal_artifacts/BOOTAA64.EFI" "$CASE_DIR/v2_a64e.omcaps" \
        "$CASE_DIR/man_v2.txt" > "$CASE_DIR/em_v2.log" 2>&1 || return 1
    assert_grep 'PAYLOAD_KIND=OMCAPS01' "$CASE_DIR/man_v2.txt" || return 1
    assert_grep 'gpu_silicon=NOT_RUN' "$CASE_DIR/man_v2.txt" || return 1

    mkdir -p "$CASE_DIR/bun_v2" "$CASE_DIR/bun_bad" "$CASE_DIR/bun_mis" "$CASE_DIR/bun_sd" "$CASE_DIR/r3d"
    "$_bm" emit-bundle "$CASE_DIR/bun_v2" "$CASE_DIR/v2_a64e.omcaps" \
        "$E2E_ROOT/baremetal_artifacts/BOOTAA64.EFI" > "$CASE_DIR/eb_v2.log" 2>&1 || return 1
    "$_cp" inspect "$CASE_DIR/bun_v2/capsule.omcaps" > "$CASE_DIR/ins_v2.log" 2>&1 || return 1

    # Tampered v2 capsule & A64E mismatch still rejected with exit 75
    e2e_flip_byte "$CASE_DIR/v2_a64e.omcaps" "$CASE_DIR/v2_bad.omcaps" 60 1 || return 1
    e2e_flip_byte "$E2E_ROOT/baremetal_artifacts/BOOTAA64.EFI" "$CASE_DIR/mod.efi" 512 1 || return 1
    set +e
    "$_bm" emit-manifest "$E2E_ROOT/baremetal_artifacts/BOOTAA64.EFI" "$CASE_DIR/v2_bad.omcaps" \
        "$CASE_DIR/man_bad.txt" > "$CASE_DIR/em_bad.log" 2>&1; _rc1=$?
    "$_bm" emit-bundle "$CASE_DIR/bun_bad" "$CASE_DIR/v2_bad.omcaps" \
        "$E2E_ROOT/baremetal_artifacts/BOOTAA64.EFI" > "$CASE_DIR/eb_bad.log" 2>&1; _rc2=$?
    "$_bm" emit-manifest "$CASE_DIR/mod.efi" "$CASE_DIR/v2_a64e.omcaps" \
        "$CASE_DIR/man_mis.txt" > "$CASE_DIR/em_mis.log" 2>&1; _rc3=$?
    "$_bm" emit-bundle "$CASE_DIR/bun_mis" "$CASE_DIR/v2_a64e.omcaps" \
        "$CASE_DIR/mod.efi" > "$CASE_DIR/eb_mis.log" 2>&1; _rc4=$?
    set -e
    assert_exit 75 "$_rc1" "emit-manifest tampered OMCAPS01 v2" || return 1
    assert_exit 75 "$_rc2" "emit-bundle tampered OMCAPS01 v2" || return 1
    assert_exit 75 "$_rc3" "emit-manifest OMCAPS01 v2 A64E mismatch" || return 1
    assert_exit 75 "$_rc4" "emit-bundle OMCAPS01 v2 A64E mismatch" || return 1

    # (b) OMWT01-bound ORESSD01 (flags=1, mlen=32) from main:resir_tool accepted by baremetal
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/r3d" > "$CASE_DIR/r3.log" 2>&1 || return 1
    "$_rt" seed-pack "$E2E_ROOT/programs/evolve_base.ores" "$E2E_ROOT/chips.tsv" \
        "$CASE_DIR/wt.seed" "$CASE_DIR/r3d/r3_weights.omwt" > "$CASE_DIR/pk_sd.log" 2>&1 || return 1
    "$_bm" emit-manifest "$E2E_ROOT/baremetal_artifacts/BOOTAA64.EFI" "$CASE_DIR/wt.seed" \
        "$CASE_DIR/man_sd.txt" > "$CASE_DIR/em_sd.log" 2>&1 || return 1
    assert_grep 'PAYLOAD_KIND=ORESSD01' "$CASE_DIR/man_sd.txt" || return 1
    "$_bm" emit-bundle "$CASE_DIR/bun_sd" "$CASE_DIR/wt.seed" > "$CASE_DIR/eb_sd.log" 2>&1 || return 1
    "$_rt" seed-verify "$CASE_DIR/bun_sd/payload.seed" "$CASE_DIR/r3d/r3_weights.omwt" > "$CASE_DIR/sv_sd.log" 2>&1 || return 1

    # Tampered flags=1 seed rejected with exit 74
    e2e_flip_byte "$CASE_DIR/wt.seed" "$CASE_DIR/wt_bad.seed" 100 1 || return 1
    set +e
    "$_bm" emit-bundle "$CASE_DIR/bun_sd" "$CASE_DIR/wt_bad.seed" > "$CASE_DIR/eb_sd_bad.log" 2>&1
    _rc5=$?
    set -e
    assert_exit 74 "$_rc5" "emit-bundle tampered flags=1 ORESSD01" || return 1
}

t5_patch_u32_le() {
    _pu_file="$1"
    _pu_off="$2"
    _pu_val="$3"
    _pu_b0=$(( _pu_val % 256 ))
    _pu_b1=$(( ( _pu_val / 256 ) % 256 ))
    _pu_b2=$(( ( _pu_val / 65536 ) % 256 ))
    _pu_b3=$(( ( _pu_val / 16777216 ) % 256 ))
    e2e_patch_byte_octal "$_pu_file" "$_pu_off" "$(printf '%03o' "$_pu_b0")" || return 1
    e2e_patch_byte_octal "$_pu_file" "$(( _pu_off + 1 ))" "$(printf '%03o' "$_pu_b1")" || return 1
    e2e_patch_byte_octal "$_pu_file" "$(( _pu_off + 2 ))" "$(printf '%03o' "$_pu_b2")" || return 1
    e2e_patch_byte_octal "$_pu_file" "$(( _pu_off + 3 ))" "$(printf '%03o' "$_pu_b3")" || return 1
}

case_t5_adv_21() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    _efi="$E2E_ROOT/baremetal_artifacts/BOOTAA64.EFI"
    _pe=$(e2e_read_u32_le "$_efi" 60)
    _sec=$(( _pe + 24 + 240 ))
    _s2=$(( _sec + 80 ))
    _va1=$(e2e_read_u32_le "$_efi" "$(( _sec + 40 + 12 ))")
    _vs1=$(e2e_read_u32_le "$_efi" "$(( _sec + 40 + 8 ))")
    _raw0=$(e2e_read_u32_le "$_efi" "$(( _sec + 16 ))")
    _va_after=$(( _va1 + _vs1 ))
    _raw_after=$(( 512 + _raw0 ))

    # Prepare base nsec=3 image with .rodata name at section 2
    cp "$_efi" "$CASE_DIR/base3.efi"
    e2e_patch_byte_octal "$CASE_DIR/base3.efi" "$(( _pe + 6 ))" 003 || return 1
    e2e_patch_byte_octal "$CASE_DIR/base3.efi" "$(( _pe + 7 ))" 000 || return 1
    e2e_patch_byte_octal "$CASE_DIR/base3.efi" "$_s2" 056 || return 1
    e2e_patch_byte_octal "$CASE_DIR/base3.efi" "$(( _s2 + 1 ))" 162 || return 1
    e2e_patch_byte_octal "$CASE_DIR/base3.efi" "$(( _s2 + 2 ))" 157 || return 1
    e2e_patch_byte_octal "$CASE_DIR/base3.efi" "$(( _s2 + 3 ))" 144 || return 1
    e2e_patch_byte_octal "$CASE_DIR/base3.efi" "$(( _s2 + 4 ))" 141 || return 1
    e2e_patch_byte_octal "$CASE_DIR/base3.efi" "$(( _s2 + 5 ))" 164 || return 1
    e2e_patch_byte_octal "$CASE_DIR/base3.efi" "$(( _s2 + 6 ))" 141 || return 1
    e2e_patch_byte_octal "$CASE_DIR/base3.efi" "$(( _s2 + 7 ))" 000 || return 1

    # (a) Valid non-overlapping nsec=3
    cp "$CASE_DIR/base3.efi" "$CASE_DIR/ok3.efi"
    dd if=/dev/zero bs=512 count=1 >> "$CASE_DIR/ok3.efi" 2>/dev/null
    t5_patch_u32_le "$CASE_DIR/ok3.efi" "$(( _s2 + 8 ))" 512 || return 1
    t5_patch_u32_le "$CASE_DIR/ok3.efi" "$(( _s2 + 12 ))" "$_va_after" || return 1
    t5_patch_u32_le "$CASE_DIR/ok3.efi" "$(( _s2 + 16 ))" 512 || return 1
    t5_patch_u32_le "$CASE_DIR/ok3.efi" "$(( _s2 + 20 ))" "$_raw_after" || return 1
    "$_bm" verify-efi "$CASE_DIR/ok3.efi" > "$CASE_DIR/ok3.log" 2>&1 || return 1

    # (b) Overlapping .text VA (va2=4096)
    cp "$CASE_DIR/base3.efi" "$CASE_DIR/ovl_text.efi"
    t5_patch_u32_le "$CASE_DIR/ovl_text.efi" "$(( _s2 + 8 ))" 4096 || return 1
    t5_patch_u32_le "$CASE_DIR/ovl_text.efi" "$(( _s2 + 12 ))" 4096 || return 1
    t5_patch_u32_le "$CASE_DIR/ovl_text.efi" "$(( _s2 + 16 ))" 512 || return 1
    t5_patch_u32_le "$CASE_DIR/ovl_text.efi" "$(( _s2 + 20 ))" 512 || return 1

    # (c) Overlapping .bss VA (va2=va1)
    cp "$CASE_DIR/base3.efi" "$CASE_DIR/ovl_bss.efi"
    t5_patch_u32_le "$CASE_DIR/ovl_bss.efi" "$(( _s2 + 8 ))" 4096 || return 1
    t5_patch_u32_le "$CASE_DIR/ovl_bss.efi" "$(( _s2 + 12 ))" "$_va1" || return 1
    t5_patch_u32_le "$CASE_DIR/ovl_bss.efi" "$(( _s2 + 16 ))" 0 || return 1
    t5_patch_u32_le "$CASE_DIR/ovl_bss.efi" "$(( _s2 + 20 ))" 0 || return 1

    # (d) Valid VA after .bss, but raw file data overlapping .text (ptr2=512)
    cp "$CASE_DIR/base3.efi" "$CASE_DIR/ovl_raw.efi"
    t5_patch_u32_le "$CASE_DIR/ovl_raw.efi" "$(( _s2 + 8 ))" 512 || return 1
    t5_patch_u32_le "$CASE_DIR/ovl_raw.efi" "$(( _s2 + 12 ))" "$_va_after" || return 1
    t5_patch_u32_le "$CASE_DIR/ovl_raw.efi" "$(( _s2 + 16 ))" 512 || return 1
    t5_patch_u32_le "$CASE_DIR/ovl_raw.efi" "$(( _s2 + 20 ))" 512 || return 1

    set +e
    "$_bm" verify-efi "$CASE_DIR/ovl_text.efi" > "$CASE_DIR/l1.log" 2>&1; _r1=$?
    "$_bm" verify-efi "$CASE_DIR/ovl_bss.efi" > "$CASE_DIR/l2.log" 2>&1; _r2=$?
    "$_bm" verify-efi "$CASE_DIR/ovl_raw.efi" > "$CASE_DIR/l3.log" 2>&1; _r3=$?
    set -e
    assert_exit 75 "$_r1" "verify-efi nsec=3 extra overlaps .text VA" || return 1
    assert_exit 75 "$_r2" "verify-efi nsec=3 extra overlaps .bss VA" || return 1
    assert_exit 75 "$_r3" "verify-efi nsec=3 extra overlaps .text raw file" || return 1
}

case_t5_adv_22() {
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1

    printf '55000\n' > "$CASE_DIR/t55.txt"
    printf '75000\n' > "$CASE_DIR/t75.txt"
    printf '91500\n' > "$CASE_DIR/t91.txt"
    mkdir -p "$CASE_DIR/o55" "$CASE_DIR/o75" "$CASE_DIR/o91"

    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/o55" --thermal-file "$CASE_DIR/t55.txt" > "$CASE_DIR/l55.log" 2>&1 || return 1
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/o75" --thermal-file "$CASE_DIR/t75.txt" > "$CASE_DIR/l75.log" 2>&1 || return 1
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/o91" --thermal-file "$CASE_DIR/t91.txt" > "$CASE_DIR/l91.log" 2>&1 || return 1

    "$_cc" --chips "$E2E_ROOT/chips.tsv" verify-weights "$CASE_DIR/o55/r3_weights.omwt" > "$CASE_DIR/vw55.log" 2>&1 || return 1
    assert_grep 'OMWT01_VERIFY PASS quant=W4' "$CASE_DIR/vw55.log" || return 1
    "$_cc" --chips "$E2E_ROOT/chips.tsv" verify-weights "$CASE_DIR/o75/r3_weights.omwt" > "$CASE_DIR/vw75.log" 2>&1 || return 1
    assert_grep 'OMWT01_VERIFY PASS quant=TERNARY' "$CASE_DIR/vw75.log" || return 1
    "$_cc" --chips "$E2E_ROOT/chips.tsv" verify-weights "$CASE_DIR/o91/r3_weights.omwt" > "$CASE_DIR/vw91.log" 2>&1 || return 1
    assert_grep 'OMWT01_VERIFY PASS quant=BIT1' "$CASE_DIR/vw91.log" || return 1

    # 1-byte tamper in OMWT01 payload fails closed (exit 76)
    e2e_flip_byte "$CASE_DIR/o75/r3_weights.omwt" "$CASE_DIR/bad_tern.omwt" 100 1 || return 1
    set +e
    "$_cc" --chips "$E2E_ROOT/chips.tsv" verify-weights "$CASE_DIR/bad_tern.omwt" > "$CASE_DIR/vwbad.log" 2>&1
    _rc=$?
    set -e
    assert_exit 76 "$_rc" "verify-weights tampered TERNARY r3_weights.omwt" || return 1
}

case_t5_adv_23() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    cat > "$CASE_DIR/o1_min.ores" << 'EOF'
ORES01
NAME o1_min
REGION 0 1 0 4096
BEGIN_RESIDENT_LOOP
ACCESS 0 0 256
OP MATMUL_WAVE
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/o1_dim512.ores" << 'EOF'
ORES01
NAME o1_dim512
DIM 512
CYCLES 16
FACT ENGINE=OMEGA
REGION 0 1 0 4096
BEGIN_RESIDENT_LOOP
ACCESS 0 0 256
OP MATMUL_WAVE
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/o1_badfact.ores" << 'EOF'
ORES01
NAME o1_badfact
DIM 1024
CYCLES 16
FACT NO_EQUALS_SIGN
REGION 0 1 0 4096
BEGIN_RESIDENT_LOOP
ACCESS 0 0 256
OP MATMUL_WAVE
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/o2_cross.ores" << 'EOF'
ORES02
NAME o2_cross
LAYERS 1
HIDDEN 64
HEADS 4
QUANT W4
DIM 999
FACT A=B
KV_SLOTS 0
VOCAB 0
MAX_TOKENS 0
POWER_MW 5000
REGION 0 1 0 4096
BEGIN_RESIDENT_LOOP
ACCESS 0 0 256
OP RMSNORM
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/o3_bad_kvs.ores" << 'EOF'
ORES03
NAME o3_bad_kvs
LAYERS 1
HIDDEN 64
HEADS 4
QUANT W4
KV_SLOTS 0
KV_SLOTS 999999
VOCAB 0
MAX_TOKENS 0
REGION 0 1 0 4096
BEGIN_RESIDENT_LOOP
ACCESS 0 0 256
OP RMSNORM
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/o2_h15_noheads.ores" << 'EOF'
ORES02
NAME o2_h15_noheads
LAYERS 1
HIDDEN 15
QUANT W4
REGION 0 1 0 4096
BEGIN_RESIDENT_LOOP
ACCESS 0 0 256
OP RMSNORM
END_RESIDENT_LOOP
EOF
    for _k in o1_min o1_dim512 o1_badfact o2_cross o3_bad_kvs o2_h15_noheads; do
        _sha=$(e2e_sha256 "$CASE_DIR/${_k}.ores")
        e2e_write_omcg_spec "$CASE_DIR/${_k}.omcg" 20000 65536 \
            "NODE n0 $CASE_DIR/${_k}.ores $_sha 0x1f 5000 16384 1 0 4096"
        set +e
        "$_cg" compose "$CASE_DIR/${_k}.omcg" "$CASE_DIR/${_k}.proof" > "$CASE_DIR/${_k}.log" 2>&1
        _rc=$?
        set -e
        if [ "$_rc" -ne 70 ] && [ "$_rc" -ne 72 ]; then
            e2e_fail "capgraph compose ${_k} expected exit 70 or 72, got $_rc"
            return 1
        fi
    done
}

case_t5_adv_24() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    _cp="$E2E_ROOT/build_autopoiesis/m4/sib/resir_capsule"
    if [ ! -x "$_cp" ]; then
        _cp=$(e2e_require_bin resir_capsule RESIR_CAPSULE_BIN) || return 1
    fi
    _efi="$E2E_ROOT/baremetal_artifacts/BOOTAA64.EFI"
    cp "$_efi" "$CASE_DIR/big.efi"
    _cur_sz=$(e2e_file_size "$CASE_DIR/big.efi")
    _pad_blks=$(( (4194304 - _cur_sz) / 512 ))
    dd if=/dev/zero bs=512 count="$_pad_blks" >> "$CASE_DIR/big.efi" 2>/dev/null
    _big_sz=$(e2e_file_size "$CASE_DIR/big.efi")
    if [ "$_big_sz" -ne 4194304 ]; then
        e2e_fail "expected 4194304B big.efi, got $_big_sz"
        return 1
    fi

    _pe=$(e2e_read_u32_le "$CASE_DIR/big.efi" 60)
    _opt=$(( _pe + 24 ))
    _sec=$(( _opt + 240 ))
    t5_patch_u32_le "$CASE_DIR/big.efi" "$(( _opt + 56 ))" 4202496 || return 1
    t5_patch_u32_le "$CASE_DIR/big.efi" "$(( _sec + 8 ))" 4193792 || return 1
    t5_patch_u32_le "$CASE_DIR/big.efi" "$(( _sec + 16 ))" 4193792 || return 1
    t5_patch_u32_le "$CASE_DIR/big.efi" "$(( _sec + 40 + 8 ))" 4096 || return 1
    t5_patch_u32_le "$CASE_DIR/big.efi" "$(( _sec + 40 + 12 ))" 4198400 || return 1

    "$_bm" verify-efi "$CASE_DIR/big.efi" > "$CASE_DIR/ve.log" 2>&1 || return 1

    mkdir -p "$CASE_DIR/big_bun" "$CASE_DIR/big_bun_sd"
    "$_bm" emit-bundle "$CASE_DIR/big_bun" "$E2E_ROOT/programs/evolve_base.ores" \
        "$CASE_DIR/big.efi" > "$CASE_DIR/eb.log" 2>&1 || return 1
    assert_magic "$CASE_DIR/big_bun/capsule.omcaps" OMCAPS01 || return 1
    "$_cp" inspect "$CASE_DIR/big_bun/capsule.omcaps" > "$CASE_DIR/ins.log" 2>&1 || return 1
    "$_bm" emit-manifest "$CASE_DIR/big.efi" "$CASE_DIR/big_bun/capsule.omcaps" \
        "$CASE_DIR/man.txt" > "$CASE_DIR/em.log" 2>&1 || return 1
    assert_grep 'PAYLOAD_KIND=OMCAPS01' "$CASE_DIR/man.txt" || return 1
    assert_grep 'gpu_silicon=NOT_RUN' "$CASE_DIR/man.txt" || return 1

    # Also verify ORESSD01 seed + 4194304B EFI packs cleanly without trap 103
    "$_bm" emit-bundle "$CASE_DIR/big_bun_sd" "$CASE_DIR/big_bun/payload.seed" \
        "$CASE_DIR/big.efi" > "$CASE_DIR/eb_sd.log" 2>&1 || return 1
    assert_magic "$CASE_DIR/big_bun_sd/capsule.omcaps" OMCAPS01 || return 1
    "$_cp" inspect "$CASE_DIR/big_bun_sd/capsule.omcaps" > "$CASE_DIR/ins_sd.log" 2>&1 || return 1
}

case_t5_adv_25() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_ev" synth-fault power "$CASE_DIR/pw.omef" > "$CASE_DIR/sy.log" 2>&1 || return 1
    cat > "$CASE_DIR/cmt.ores" << 'EOF'
# leading comment before header
#nospace_comment
#
  # indented comment before header
ORES02
# comment between header and NAME
NAME cmt_evolve_test
	# tab-indented comment
LAYERS 4
HIDDEN 64
# comment between dimensions
HEADS 4
QUANT W4
SEED 1337
BEGIN_RESIDENT_LOOP
  # indented comment inside resident loop
OP RMSNORM
OP ROPE
# comment between ops
OP GEMM_W4
OP ATTENTION_GQA
OP SWIGLU
OP RESIDUAL_ADD
END_RESIDENT_LOOP
# trailing comment after loop
EOF
    "$_ev" evolve "$CASE_DIR/pw.omef" "$CASE_DIR/cmt.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out" > "$CASE_DIR/ev.log" 2>&1 || return 1
    assert_grep '^ORES02' "$CASE_DIR/out_guarded.ores" || return 1
    assert_magic "$CASE_DIR/out.omsp" OMSP01 || return 1
    assert_magic "$CASE_DIR/out.omtn" OMTN01 || return 1
    assert_magic "$CASE_DIR/memo.omem" OMEM01 || return 1
    "$_ev" verify-vaccine "$CASE_DIR/out.omtn" "$E2E_TEST_KEY64" "$CASE_DIR/memo.omem" > "$CASE_DIR/vv.log" 2>&1 || return 1
    if _cc=$(e2e_resolve_bin resir_cc RESIR_CC_BIN); then
        "$_cc" --chips "$E2E_ROOT/chips.tsv" check-contract "$CASE_DIR/out_guarded.ores" grace-x925 > "$CASE_DIR/cc.log" 2>&1 || return 1
    fi
}

case_t5_adv_26() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    "$_ev" synth-fault power "$CASE_DIR/pw.omef" > "$CASE_DIR/sy.log" 2>&1 || return 1

    cat > "$CASE_DIR/o2_noseed.ores" << 'EOF'
ORES02
NAME o2_noseed
LAYERS 2
HIDDEN 64
HEADS 4
QUANT W4
BEGIN_RESIDENT_LOOP
OP RMSNORM
OP GEMM_W4
OP RESIDUAL_ADD
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/o3_noseed.ores" << 'EOF'
ORES03
NAME o3_noseed
LAYERS 2
HIDDEN 64
HEADS 4
QUANT AUTO
KV_SLOTS 16
VOCAB 64
MAX_TOKENS 8
REGION 0 1 0 32768
CONTRACT_EXACT
BEGIN_RESIDENT_LOOP
ACCESS 0 0 8192
OP TOKEN_EMBED
OP RMSNORM
OP GEMM_QUANT
OP RESIDUAL_ADD
OP LM_HEAD_ARGMAX
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/o2_dupseed.ores" << 'EOF'
ORES02
NAME o2_dupseed
LAYERS 2
HIDDEN 64
HEADS 4
QUANT W4
SEED 1337
SEED 42
BEGIN_RESIDENT_LOOP
OP RMSNORM
END_RESIDENT_LOOP
EOF

    "$_ev" evolve "$CASE_DIR/pw.omef" "$CASE_DIR/o2_noseed.ores" \
        "$CASE_DIR/m_o2.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out_o2" > "$CASE_DIR/ev_o2.log" 2>&1 || return 1
    assert_grep '^SEED 1337$' "$CASE_DIR/out_o2_guarded.ores" || return 1
    assert_grep '^SEED 1337$' "$CASE_DIR/out_o2_si2.ores" || return 1
    "$_ev" verify-vaccine "$CASE_DIR/out_o2.omtn" "$E2E_TEST_KEY64" "$CASE_DIR/m_o2.omem" > "$CASE_DIR/vv_o2.log" 2>&1 || return 1
    "$_cc" --chips "$E2E_ROOT/chips.tsv" check-contract "$CASE_DIR/out_o2_guarded.ores" grace-x925 > "$CASE_DIR/cc_o2.log" 2>&1 || return 1

    "$_ev" evolve "$CASE_DIR/pw.omef" "$CASE_DIR/o3_noseed.ores" \
        "$CASE_DIR/m_o3.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out_o3" > "$CASE_DIR/ev_o3.log" 2>&1 || return 1
    assert_grep '^SEED 1337$' "$CASE_DIR/out_o3_guarded.ores" || return 1
    assert_grep '^SEED 1337$' "$CASE_DIR/out_o3_si2.ores" || return 1
    "$_ev" verify-vaccine "$CASE_DIR/out_o3.omtn" "$E2E_TEST_KEY64" "$CASE_DIR/m_o3.omem" > "$CASE_DIR/vv_o3.log" 2>&1 || return 1

    "$_ev" evolve "$CASE_DIR/pw.omef" "$E2E_ROOT/programs/r3_thermal_adapter.ores" \
        "$CASE_DIR/m_r3.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out_r3" > "$CASE_DIR/ev_r3.log" 2>&1 || return 1
    assert_grep '^SEED 1337$' "$CASE_DIR/out_r3_guarded.ores" || return 1
    assert_grep '^SEED 1337$' "$CASE_DIR/out_r3_si2.ores" || return 1
    "$_ev" verify-vaccine "$CASE_DIR/out_r3.omtn" "$E2E_TEST_KEY64" "$CASE_DIR/m_r3.omem" > "$CASE_DIR/vv_r3.log" 2>&1 || return 1

    set +e
    "$_ev" evolve "$CASE_DIR/pw.omef" "$CASE_DIR/o2_dupseed.ores" \
        "$CASE_DIR/m_dup.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out_dup" > "$CASE_DIR/ev_dup.log" 2>&1
    _rc_dup=$?
    set -e
    assert_exit 70 "$_rc_dup" "evolve ORES02 duplicate SEED rejected" || return 1
}

case_t5_adv_27() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    "$_ev" synth-fault power "$CASE_DIR/pw.omef" > "$CASE_DIR/sy.log" 2>&1 || return 1

    cat > "$CASE_DIR/o2_aegis.ores" << 'EOF'
ORES02
NAME o2_aegis
LAYERS 2
HIDDEN 64
HEADS 4
QUANT W4
SEED 1337
REGION 0 1 0 32768
BEGIN_RESIDENT_LOOP
ACCESS 0 0 8192
OP RMSNORM
OP GEMM_W4
OP RESIDUAL_ADD
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/o2_oob.ores" << 'EOF'
ORES02
NAME o2_oob
LAYERS 2
HIDDEN 64
HEADS 4
QUANT W4
SEED 1337
REGION 0 1 0 32768
BEGIN_RESIDENT_LOOP
ACCESS 0 28672 8192
OP RMSNORM
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/o2_ovl.ores" << 'EOF'
ORES02
NAME o2_ovl
LAYERS 2
HIDDEN 64
HEADS 4
QUANT W4
SEED 1337
REGION 0 1 0 32768
REGION 1 2 16384 16384
BEGIN_RESIDENT_LOOP
ACCESS 0 0 8192
OP RMSNORM
END_RESIDENT_LOOP
EOF
    cat > "$CASE_DIR/o2_o3dir.ores" << 'EOF'
ORES02
NAME o2_o3dir
LAYERS 2
HIDDEN 64
HEADS 4
QUANT W4
SEED 1337
POWER_MW 25000
BEGIN_RESIDENT_LOOP
OP RMSNORM
END_RESIDENT_LOOP
EOF

    "$_ev" evolve "$CASE_DIR/pw.omef" "$CASE_DIR/o2_aegis.ores" \
        "$CASE_DIR/m_ok.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out_ok" > "$CASE_DIR/ev_ok.log" 2>&1 || return 1
    assert_grep '^ORES02' "$CASE_DIR/out_ok_guarded.ores" || return 1
    "$_ev" verify-vaccine "$CASE_DIR/out_ok.omtn" "$E2E_TEST_KEY64" "$CASE_DIR/m_ok.omem" > "$CASE_DIR/vv_ok.log" 2>&1 || return 1
    "$_cc" --chips "$E2E_ROOT/chips.tsv" check-contract "$CASE_DIR/out_ok_guarded.ores" grace-x925 > "$CASE_DIR/cc_ok.log" 2>&1 || return 1

    set +e
    "$_ev" evolve "$CASE_DIR/pw.omef" "$CASE_DIR/o2_oob.ores" \
        "$CASE_DIR/m_oob.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out_oob" > "$CASE_DIR/ev_oob.log" 2>&1; _rc_oob=$?
    "$_ev" evolve "$CASE_DIR/pw.omef" "$CASE_DIR/o2_ovl.ores" \
        "$CASE_DIR/m_ovl.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out_ovl" > "$CASE_DIR/ev_ovl.log" 2>&1; _rc_ovl=$?
    "$_ev" evolve "$CASE_DIR/pw.omef" "$CASE_DIR/o2_o3dir.ores" \
        "$CASE_DIR/m_o3d.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out_o3d" > "$CASE_DIR/ev_o3d.log" 2>&1; _rc_o3d=$?
    set -e
    assert_exit 77 "$_rc_oob" "evolve ORES02 OOB ACCESS rejected" || return 1
    assert_exit 77 "$_rc_ovl" "evolve ORES02 overlapping REGION rejected" || return 1
    assert_exit 70 "$_rc_o3d" "evolve ORES02 ORES03-only POWER_MW rejected" || return 1
}

case_t5_adv_28() {
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1

    mkdir -p "$CASE_DIR/r3"
    "$_r3" run "$CASE_DIR/r3m.omem" "$CASE_DIR/r3" --chips "$E2E_ROOT/chips.tsv" > "$CASE_DIR/r3.log" 2>&1 || return 1
    assert_grep '^ORES02$' "$CASE_DIR/r3/r3_guarded.ores" || return 1
    assert_grep '^OP GEMM_QUANT$' "$CASE_DIR/r3/r3_guarded.ores" || return 1

    "$_cc" --chips "$E2E_ROOT/chips.tsv" check-contract "$CASE_DIR/r3/r3_guarded.ores" grace-x925 > "$CASE_DIR/cc.log" 2>&1 || return 1

    _sha=$(e2e_sha256 "$CASE_DIR/r3/r3_guarded.ores")
    e2e_write_omcg_spec_cap "$CASE_DIR/r3g.omcg" 25000 65536 0x0e \
        "NODE n0 $CASE_DIR/r3/r3_guarded.ores $_sha 0x0e 5000 16384 1 0 4096"
    "$_cg" compose "$CASE_DIR/r3g.omcg" "$CASE_DIR/r3g.proof" > "$CASE_DIR/cg_c.log" 2>&1 || return 1
    assert_grep 'cap_mask=0x0e' "$CASE_DIR/cg_c.log" || return 1
    "$_cg" verify "$CASE_DIR/r3g.proof" > "$CASE_DIR/cg_v.log" 2>&1 || return 1
    assert_grep 'cap_mask=0x0e' "$CASE_DIR/cg_v.log" || return 1

    "$_ev" synth-fault power "$CASE_DIR/pw.omef" > "$CASE_DIR/sy.log" 2>&1 || return 1
    "$_ev" evolve "$CASE_DIR/pw.omef" "$CASE_DIR/r3/r3_guarded.ores" \
        "$CASE_DIR/ev_m.omem" "$E2E_TEST_KEY64" "$CASE_DIR/ev_out" > "$CASE_DIR/ev.log" 2>&1 || return 1
    "$_ev" verify-vaccine "$CASE_DIR/ev_out.omtn" "$E2E_TEST_KEY64" "$CASE_DIR/ev_m.omem" > "$CASE_DIR/vv.log" 2>&1 || return 1
}

case_t5_adv_29() {
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_ev" synth-fault power "$CASE_DIR/pw.omef" > "$CASE_DIR/sy.log" 2>&1 || return 1

    for _q in TERNARY NVFP4 AUTO; do
        cat > "$CASE_DIR/o2_${_q}.ores" << EOF
ORES02
NAME o2_${_q}
LAYERS 2
HIDDEN 64
HEADS 4
QUANT ${_q}
SEED 1337
BEGIN_RESIDENT_LOOP
OP RMSNORM
OP GEMM_QUANT
OP RESIDUAL_ADD
END_RESIDENT_LOOP
EOF
        "$_cc" --chips "$E2E_ROOT/chips.tsv" check-contract "$CASE_DIR/o2_${_q}.ores" grace-x925 > "$CASE_DIR/cc_${_q}.log" 2>&1 || return 1
        _sq=$(e2e_sha256 "$CASE_DIR/o2_${_q}.ores")
        e2e_write_omcg_spec_cap "$CASE_DIR/o2_${_q}.omcg" 25000 65536 0x0e \
            "NODE n0 $CASE_DIR/o2_${_q}.ores $_sq 0x0e 5000 16384 1 0 4096"
        "$_cg" compose "$CASE_DIR/o2_${_q}.omcg" "$CASE_DIR/o2_${_q}.proof" > "$CASE_DIR/cg_${_q}.log" 2>&1 || return 1
        "$_ev" evolve "$CASE_DIR/pw.omef" "$CASE_DIR/o2_${_q}.ores" \
            "$CASE_DIR/m_${_q}.omem" "$E2E_TEST_KEY64" "$CASE_DIR/ev_${_q}" > "$CASE_DIR/ev_${_q}.log" 2>&1 || return 1
        "$_ev" verify-vaccine "$CASE_DIR/ev_${_q}.omtn" "$E2E_TEST_KEY64" "$CASE_DIR/m_${_q}.omem" > "$CASE_DIR/vv_${_q}.log" 2>&1 || return 1
    done

    cat > "$CASE_DIR/o2_temb.ores" << 'EOF'
ORES02
NAME o2_temb
LAYERS 2
HIDDEN 64
HEADS 4
QUANT W4
SEED 1337
BEGIN_RESIDENT_LOOP
OP TOKEN_EMBED
OP RMSNORM
END_RESIDENT_LOOP
EOF
    _st=$(e2e_sha256 "$CASE_DIR/o2_temb.ores")
    e2e_write_omcg_spec_cap "$CASE_DIR/o2_temb.omcg" 25000 65536 0x0e \
        "NODE n0 $CASE_DIR/o2_temb.ores $_st 0x0e 5000 16384 1 0 4096"
    set +e
    "$_cg" compose "$CASE_DIR/o2_temb.omcg" "$CASE_DIR/o2_temb.proof" > "$CASE_DIR/cg_temb.log" 2>&1; _rc_cg=$?
    "$_ev" evolve "$CASE_DIR/pw.omef" "$CASE_DIR/o2_temb.ores" \
        "$CASE_DIR/m_temb.omem" "$E2E_TEST_KEY64" "$CASE_DIR/ev_temb" > "$CASE_DIR/ev_temb.log" 2>&1; _rc_ev=$?
    set -e
    assert_exit 70 "$_rc_cg" "capgraph ORES02 OP TOKEN_EMBED rejected" || return 1
    assert_exit 70 "$_rc_ev" "evolve ORES02 OP TOKEN_EMBED rejected" || return 1
}
