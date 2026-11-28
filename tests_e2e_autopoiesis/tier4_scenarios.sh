#!/bin/sh
# tier4_scenarios.sh — 5 Tier-4 End-to-End Realistic Application Scenarios

register_tier4() {
    e2e_reg "T4-E2E-01" "4" "F1,F2,F3,F5,F6,F7" "case_t4_e2e_01" "Autonomous Thermal-Brownout Edge Survival"
    e2e_reg "T4-E2E-02" "4" "F5,F6,F7,F10" "case_t4_e2e_02" "Multi-Module Capability-Contracted Inference Pipeline"
    e2e_reg "T4-E2E-03" "4" "F1,F2,F3,F4" "case_t4_e2e_03" "Corrupted Mesh Packet Quarantine & Herd Immunity Propagation"
    e2e_reg "T4-E2E-04" "4" "F8,F9,F10" "case_t4_e2e_04" "Cold-Boot Sovereign Bare-Metal Delivery"
    e2e_reg "T4-E2E-05" "4" "F4,F7,F8,F9,F10" "case_t4_e2e_05" "Full 5-Pillar + Autopoiesis Sovereign Gate Audit"
}

case_t4_e2e_01() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    mkdir -p "$CASE_DIR/ev" "$CASE_DIR/r3"
    "$_ev" synth-fault power "$CASE_DIR/brownout_12w.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    "$_ev" evolve "$CASE_DIR/brownout_12w.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/ev/out" > "$CASE_DIR/e.log" 2>&1 || return 1
    _omsp=$(e2e_find_by_magic "$CASE_DIR/ev/out" OMSP01 || e2e_find_by_magic "$CASE_DIR/ev" OMSP01) || {
        e2e_fail "OMSP01 missing"
        return 1
    }
    assert_file_size_eq "$_omsp" 288 || return 1
    _seed=$(e2e_find_by_magic "$CASE_DIR/ev/out" ORESSD01 || e2e_find_by_magic "$CASE_DIR/ev" ORESSD01) || {
        e2e_fail "ORESSD01 vaccine missing"
        return 1
    }
    assert_file_size_lt "$_seed" 4096 || return 1
    _omtn=$(e2e_find_by_magic "$CASE_DIR/ev/out" OMTN01 || e2e_find_by_magic "$CASE_DIR/ev" OMTN01) || {
        e2e_fail "OMTN01 vaccine missing"
        return 1
    }
    "$_ev" verify-vaccine "$_omtn" "$E2E_TEST_KEY64" "$CASE_DIR/memo.omem" > "$CASE_DIR/vv.log" 2>&1 || return 1
    _ores=$(e2e_find_by_ext "$CASE_DIR/ev/out" ores || e2e_find_by_ext "$CASE_DIR/ev" ores) || {
        e2e_fail "guarded .ores missing"
        return 1
    }
    _sha=$(e2e_sha256 "$_ores")
    e2e_write_omcg_spec_cap "$CASE_DIR/readmit.omcg" 25000 131072 0x0e \
        "NODE guarded $_ores $_sha 0x0e 12000 65536 1 4096 4096"
    "$_cg" compose "$CASE_DIR/readmit.omcg" "$CASE_DIR/readmit.proof" > "$CASE_DIR/cg.log" 2>&1 || return 1
    "$_cg" verify "$CASE_DIR/readmit.proof" > "$CASE_DIR/cgv.log" 2>&1 || return 1
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/r3" > "$CASE_DIR/r3.log" 2>&1 || return 1
}

case_t4_e2e_02() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    cp "$E2E_FIXTURES/valid_cap_pure_a.ores" "$CASE_DIR/m1.ores"
    cp "$E2E_FIXTURES/valid_cap_pure_b.ores" "$CASE_DIR/m2.ores"
    sed 's/REGION 0 1 4096 4096/REGION 0 3 32768 4096/' \
        "$E2E_FIXTURES/valid_cap_boundary_exact.ores" > "$CASE_DIR/m3.ores"
    _s1=$(e2e_sha256 "$CASE_DIR/m1.ores")
    _s2=$(e2e_sha256 "$CASE_DIR/m2.ores")
    _s3=$(e2e_sha256 "$CASE_DIR/m3.ores")
    e2e_write_omcg_spec "$CASE_DIR/pipe.omcg" 25000 65536 \
        "NODE m1 $CASE_DIR/m1.ores $_s1 0x1f 5000 16384 1 4096 4096" \
        "NODE m2 $CASE_DIR/m2.ores $_s2 0x1f 7000 16384 6 16384 4096" \
        "NODE m3 $CASE_DIR/m3.ores $_s3 0x1f 4000 8192 3 32768 4096" \
        "EDGE m1 m2 $_s2 0x1f 7000 16384 6 16384 4096" \
        "EDGE m2 m3 $_s3 0x1f 4000 8192 3 32768 4096"
    "$_cg" compose "$CASE_DIR/pipe.omcg" "$CASE_DIR/pipe.proof" > "$CASE_DIR/c.log" 2>&1 || return 1
    "$_cg" verify "$CASE_DIR/pipe.proof" > "$CASE_DIR/v.log" 2>&1 || return 1
    mkdir -p "$CASE_DIR/cold" "$CASE_DIR/warm"
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/cold" > "$CASE_DIR/r3_c.log" 2>&1 || return 1
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/warm" > "$CASE_DIR/r3_w.log" 2>&1 || return 1
    _rcpt=""
    for _r in "$CASE_DIR/warm/r3_proof_receipt.txt" "$CASE_DIR/warm"/*receipt*.txt "$CASE_DIR/warm"/*/r3_proof_receipt.txt; do
        [ -f "$_r" ] && grep -Eq '0\.00 ms' "$_r" 2>/dev/null && { _rcpt="$_r"; break; }
    done
    [ -n "$_rcpt" ] || { e2e_fail "warm run missing 0.00 ms OMEM01 hit"; return 1; }
    assert_grep '(speedup|SPEEDUP|baseline_ns|specialized_ns)' "$_rcpt" || return 1
    assert_grep 'gpu_silicon=NOT_RUN' "$_rcpt" || return 1
    e2e_check_purity_file "$_rcpt" 1 || return 1
}

case_t4_e2e_03() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _tool=$(e2e_require_bin resir_tool RESIR_TOOL_BIN) || return 1
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    _cap=$(e2e_require_bin resir_capsule RESIR_CAPSULE_BIN) || return 1
    _omtn_bin=$(e2e_require_bin resir_omtn RESIR_OMTN_BIN) || return 1
    _memo_bin=$(e2e_require_bin resir_memo RESIR_MEMO_BIN) || return 1
    _omc=$(e2e_resolve_omc) || return 1
    mkdir -p "$CASE_DIR/ev"
    "$_ev" synth-fault packet "$CASE_DIR/pkt.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    "$_ev" evolve "$CASE_DIR/pkt.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/ev/out" > "$CASE_DIR/e.log" 2>&1 || return 1
    _omtn=$(e2e_find_by_magic "$CASE_DIR/ev/out" OMTN01 || e2e_find_by_magic "$CASE_DIR/ev" OMTN01) || {
        e2e_fail "OMTN01 missing"
        return 1
    }
    _seed=$(e2e_find_by_magic "$CASE_DIR/ev/out" ORESSD01 || e2e_find_by_magic "$CASE_DIR/ev" ORESSD01) || {
        e2e_fail "ORESSD01 missing"
        return 1
    }
    _ores=$(e2e_find_by_ext "$CASE_DIR/ev/out" ores || e2e_find_by_ext "$CASE_DIR/ev" ores) || {
        e2e_fail "guarded .ores missing"
        return 1
    }
    "$_ev" verify-vaccine "$_omtn" "$E2E_TEST_KEY64" "$CASE_DIR/memo.omem" > "$CASE_DIR/vv.log" 2>&1 || return 1
    e2e_flip_byte "$_omtn" "$CASE_DIR/bad.omtn" 55 1 || return 1
    set +e
    "$_ev" verify-vaccine "$CASE_DIR/bad.omtn" "$E2E_TEST_KEY64" "$CASE_DIR/memo.omem" > "$CASE_DIR/vvb.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "tampered vaccine quarantined" || return 1
    "$_tool" seed-verify "$_seed" > "$CASE_DIR/sv.log" 2>&1 || return 1
    "$_memo_bin" verify "$CASE_DIR/memo.omem" > "$CASE_DIR/mv.log" 2>&1 || return 1
    set +e
    "$_omtn_bin" inspect "$_omtn" > "$CASE_DIR/oi.log" 2>&1
    _rc_oi=$?
    set -e
    assert_exit 0 "$_rc_oi" "resir_omtn inspect OMTN01" || return 1
    assert_grep 'OMTN01_INSPECT PASS' "$CASE_DIR/oi.log" || return 1
    "$_cc" --chips "$E2E_ROOT/chips.tsv" emit grace-x925 "$_ores" "$CASE_DIR/g.om" > "$CASE_DIR/cc.log" 2>&1 || return 1
    "$_omc" < "$CASE_DIR/g.om" > "$CASE_DIR/g.elf" || return 1
    "$_cap" pack "$CASE_DIR/herd.omcaps" "$_ores" "$E2E_ROOT/chips.tsv" \
        "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" \
        "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" > "$CASE_DIR/cp.log" 2>&1 || return 1
    "$_cap" inspect "$CASE_DIR/herd.omcaps" > "$CASE_DIR/ci.log" 2>&1 || return 1
}

case_t4_e2e_04() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    _cap=$(e2e_require_bin resir_capsule RESIR_CAPSULE_BIN) || return 1
    _omc=$(e2e_resolve_omc) || return 1
    [ -f "$E2E_ROOT/resir_efi_payload.om" ] || { e2e_fail "missing resir_efi_payload.om"; return 1; }
    [ -f "$E2E_ROOT/resir_capgraph.om" ] || { e2e_fail "missing resir_capgraph.om"; return 1; }
    [ -f "$E2E_ROOT/resir_evolve.om" ] || { e2e_fail "missing resir_evolve.om"; return 1; }
    "$_omc" < "$E2E_ROOT/resir_efi_payload.om" > "$CASE_DIR/efi.bin" 2> "$CASE_DIR/efi.err" || return 1
    assert_magic "$CASE_DIR/efi.bin" MZ || return 1
    for _mod in resir_capgraph.om resir_evolve.om; do
        {
            printf 'target a64macos\nom2\n'
            e2e_cat_mv_module "seed/ng/sha256.om" || return 1
            e2e_cat_mv_module "seed/ng/target/target_desc.om" || return 1
            cat "$E2E_ROOT/$_mod"
        } > "$CASE_DIR/mac_${_mod}"
        "$_omc" < "$CASE_DIR/mac_${_mod}" > "$CASE_DIR/${_mod}.macho" 2> "$CASE_DIR/${_mod}.err" || return 1
        assert_magic "$CASE_DIR/${_mod}.macho" MACHO64 || return 1
    done
    _st_before=$(git -C "$E2E_ROOT" status --porcelain -- ':!tests_e2e_autopoiesis' ':!build_autopoiesis' 2>/dev/null || true)
    mkdir -p "$CASE_DIR/bundle"
    "$_bm" emit-bundle "$CASE_DIR/bundle" "$E2E_FIXTURES/valid_ores02.ores" > "$CASE_DIR/bm.log" 2>&1 || return 1
    "$_bm" verify-efi "$CASE_DIR/bundle/BOOTAA64.EFI" > "$CASE_DIR/ve.log" 2>&1 || return 1
    _caps=$(e2e_find_by_magic "$CASE_DIR/bundle" OMCAPS01 || true)
    if [ -n "$_caps" ]; then
        "$_cap" inspect "$_caps" > "$CASE_DIR/ci.log" 2>&1 || return 1
    fi
    printf 'pci_000f_01_00_0=UNBOUND\ngpu_silicon=NOT_RUN\n' > "$CASE_DIR/honest.txt"
    "$_bm" check-gpu-honesty "$CASE_DIR/honest.txt" > "$CASE_DIR/gh.log" 2>&1 || return 1
    _st_after=$(git -C "$E2E_ROOT" status --porcelain -- ':!tests_e2e_autopoiesis' ':!build_autopoiesis' 2>/dev/null || true)
    if [ "$_st_before" != "$_st_after" ]; then
        e2e_fail "baremetal delivery dirtied tracked repo files"
        return 1
    fi
}

case_t4_e2e_05() {
    [ -f "$E2E_ROOT/verify_autopoiesis.sh" ] || { e2e_fail "missing verify_autopoiesis.sh"; return 1; }
    _omc=$(e2e_resolve_omc) || return 1
    if [ "$(e2e_sha256 "$_omc")" != "$E2E_PIN_SPARK_OMC" ]; then
        e2e_fail "pinned omc mismatch"
        return 1
    fi
    AUTOPOIESIS_BUILD_DIR="$CASE_DIR/va_build" AUTOPOIESIS_RECEIPTS_DIR="$CASE_DIR/va_receipts" \
        sh "$E2E_ROOT/verify_autopoiesis.sh" > "$CASE_DIR/va.log" 2>&1
    assert_exit 0 $? "verify_autopoiesis.sh" || return 1
    e2e_check_purity_file "$E2E_ROOT/verify_autopoiesis.sh" 1 || return 1
    e2e_check_tmp_file "$E2E_ROOT/verify_autopoiesis.sh" || return 1
    _changed=$(e2e_git_branch_files)
    e2e_check_collision_list "$_changed" || return 1
    _mv_git="${OMEGA_MV_GIT:-$HOME/git/omega-mv.git}"
    git -C "$_mv_git" show main:seed/ng/target/chips.tsv > "$CASE_DIR/chips.tsv"
    assert_cmp "$E2E_ROOT/chips.tsv" "$CASE_DIR/chips.tsv" || return 1
}
