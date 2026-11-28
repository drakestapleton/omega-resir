#!/bin/sh
# tier2_boundary.sh — 50 Tier-2 Boundary, Negative & Tamper Cases (5 per F1..F10)

register_tier2() {
    # F1: OMEV01 Counterfactual Ingestion
    e2e_reg "T2-F01-01" "2" "F1" "case_t2_f01_01" "synth-fault rejects unknown fault kind"
    e2e_reg "T2-F01-02" "2" "F1" "case_t2_f01_02" "evolve rejects OMEF01 with corrupted 8-byte magic"
    e2e_reg "T2-F01-03" "2" "F1" "case_t2_f01_03" "evolve rejects truncated OMEF01 (<96 bytes)"
    e2e_reg "T2-F01-04" "2" "F1" "case_t2_f01_04" "evolve rejects OMEF01 with 1-bit tamper in event chain"
    e2e_reg "T2-F01-05" "2" "F1" "case_t2_f01_05" "evolve rejects 0-byte or missing .omef path"

    # F2: OMEV01 Guarded Synthesis & OMSP01 Proof
    e2e_reg "T2-F02-01" "2" "F2" "case_t2_f02_01" "evolve rejects .ores containing DRAM_LOAD inside resident loop"
    e2e_reg "T2-F02-02" "2" "F2" "case_t2_f02_02" "evolve fails closed on malformed .ores"
    e2e_reg "T2-F02-03" "2" "F2" "case_t2_f02_03" "evolve fails closed on impossible physics budget (POWER_MW 1, DEADLINE_US 1)"
    e2e_reg "T2-F02-04" "2" "F2" "case_t2_f02_04" "Tampered 288B OMSP01 proof (1-byte flip) rejected fail-closed"
    e2e_reg "T2-F02-05" "2" "F2" "case_t2_f02_05" "ORES02 HIDDEN not divisible by HEADS rejected (resir_cc exit 70 & evolve)"

    # F3: OMEV01 OMEM01 Persistence & <4KB OMTN01 Vaccine
    e2e_reg "T2-F03-01" "2" "F3" "case_t2_f03_01" "verify-vaccine rejects wrong 64-hex key"
    e2e_reg "T2-F03-02" "2" "F3" "case_t2_f03_02" "verify-vaccine rejects 1-byte tamper in OMTN01 header/ciphertext/HMAC"
    e2e_reg "T2-F03-03" "2" "F3" "case_t2_f03_03" "ORESSD01 exact 4095B accepted vs 4096B (>=4KB) rejected (exit 74)"
    e2e_reg "T2-F03-04" "2" "F3" "case_t2_f03_04" "ORESSD01 1-byte tamper rejected with exit 74"
    e2e_reg "T2-F03-05" "2" "F3" "case_t2_f03_05" "OMEM01 1-byte tamper in PROOF_TAG chain/header rejected"

    # F4: 5-Pillar Sibling Worktree Integration
    e2e_reg "T2-F04-01" "2" "F4" "case_t2_f04_01" "OMCAPS01 1-byte tamper rejected with exit 75"
    e2e_reg "T2-F04-02" "2" "F4" "case_t2_f04_02" "resir_capsule extract with unknown tag rejected with exit 75"
    e2e_reg "T2-F04-03" "2" "F4" "case_t2_f04_03" "resir_cc rejects unknown chip (exit 73) and SMEM/REGS overflow (exit 72)"
    e2e_reg "T2-F04-04" "2" "F4" "case_t2_f04_04" "OMEV01 refuses OMTN01 with invalid payload_kind"
    e2e_reg "T2-F04-05" "2" "F4" "case_t2_f04_05" "resir_evolve fails cleanly on bad arg count or missing directory"

    # F5: OMCG01 Capability-Contracted Module Imports
    e2e_reg "T2-F05-01" "2" "F5" "case_t2_f05_01" "SEMANTIC_ID mismatch (1-hex flip) fails closed (exit 77)"
    e2e_reg "T2-F05-02" "2" "F5" "case_t2_f05_02" ".ores mutated by 1 byte after SEMANTIC_ID recorded fails closed (exit 77)"
    e2e_reg "T2-F05-03" "2" "F5" "case_t2_f05_03" "Invalid Aegis domain ID (0 and 7, outside 1..6) rejected"
    e2e_reg "T2-F05-04" "2" "F5" "case_t2_f05_04" "Conflicting shared Aegis domain ID across distinct modules rejected"
    e2e_reg "T2-F05-05" "2" "F5" "case_t2_f05_05" "Missing .ores module or invalid capability mask syntax rejected"

    # F6: OMCG01 Composition-Time Mathematical Proofs
    e2e_reg "T2-F06-01" "2" "F6" "case_t2_f06_01" "Exact region boundary passes vs +1B OOB ACCESS fails closed"
    e2e_reg "T2-F06-02" "2" "F6" "case_t2_f06_02" "Overlapping memory regions between modules fails closed"
    e2e_reg "T2-F06-03" "2" "F6" "case_t2_f06_03" "MAX_POWER_MW and MAX_RAM_BYTES exact vs +1 boundary"
    e2e_reg "T2-F06-04" "2" "F6" "case_t2_f06_04" "Effect mask violations (DRAM_LOAD, NET_SEND, FS_WRITE, RAW_PTR) rejected"
    e2e_reg "T2-F06-05" "2" "F6" "case_t2_f06_05" "resir_capgraph verify rejects 1-byte tampered OMCG01 proof (exit 77)"

    # F7: Real-World Sovereign Proof
    e2e_reg "T2-F07-01" "2" "F7" "case_t2_f07_01" "resir_r3_proof run fails closed on missing args or unwritable out_dir"
    e2e_reg "T2-F07-02" "2" "F7" "case_t2_f07_02" "resir_r3_proof run rejects pre-seeded corrupt OMEM01 header"
    e2e_reg "T2-F07-03" "2" "F7" "case_t2_f07_03" "resir_r3_proof run rejects truncated 40B OMEM01 (<80B) and invalid subcommand"
    e2e_reg "T2-F07-04" "2" "F7" "case_t2_f07_04" "r3_proof receipt passes check-gpu-honesty while mutated gpu_silicon=PASS fails closed"
    e2e_reg "T2-F07-05" "2" "F7" "case_t2_f07_05" "Cold vs warm OMEM01 run produces deterministic hit and output"

    # F8: Bare-Metal Bootable Artifact Emission & Structural Verification
    e2e_reg "T2-F08-01" "2" "F8" "case_t2_f08_01" "verify-efi rejects BOOTAA64.EFI with corrupted MZ magic"
    e2e_reg "T2-F08-02" "2" "F8" "case_t2_f08_02" "verify-efi rejects BOOTAA64.EFI with corrupted PE signature"
    e2e_reg "T2-F08-03" "2" "F8" "case_t2_f08_03" "verify-efi rejects non-0xAA64 machine field (0x8664)"
    e2e_reg "T2-F08-04" "2" "F8" "case_t2_f08_04" "verify-efi rejects truncated EFI (<64 bytes)"
    e2e_reg "T2-F08-05" "2" "F8" "case_t2_f08_05" "emit-bundle rejects missing or malformed .ores input"

    # F9: Self-Hosting .om Compilation & Honest GPU Gate
    e2e_reg "T2-F09-01" "2" "F9" "case_t2_f09_01" "check-gpu-honesty rejects fabricated gpu_silicon=PASS receipt"
    e2e_reg "T2-F09-02" "2" "F9" "case_t2_f09_02" "check-gpu-honesty rejects fabricated GPU active claim while PCI UNBOUND"
    e2e_reg "T2-F09-03" "2" "F9" "case_t2_f09_03" "monk_check rejects SM121 tamper (exit 12) and stall-shave (exit 17)"
    e2e_reg "T2-F09-04" "2" "F9" "case_t2_f09_04" "intel_xe_isa check rejects zero-SWSB mutant (exit 1)"
    e2e_reg "T2-F09-05" "2" "F9" "case_t2_f09_05" "omc rejects >6 param slots (error 9) and >=12 live locals (error 12)"

    # F10: Sovereign Purity, Zero Collisions, Gemini-Only Verification
    e2e_reg "T2-F10-01" "2" "F10" "case_t2_f10_01" "Purity detector catches dynamic banned tech probe tokens"
    e2e_reg "T2-F10-02" "2" "F10" "case_t2_f10_02" "Collision detector fails if a protected swarm/main path is flagged"
    e2e_reg "T2-F10-03" "2" "F10" "case_t2_f10_03" "Scratch tmp hygiene detector catches dynamic forbidden path probe"
    e2e_reg "T2-F10-04" "2" "F10" "case_t2_f10_04" "run_e2e.sh rejects unknown --tier 9 and unknown flags"
    e2e_reg "T2-F10-05" "2" "F10" "case_t2_f10_05" "Dynamic chips.tsv future-chip-2030 accepts 16384B and rejects 300000B (exit 72)"
}

case_t2_f01_01() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    set +e
    "$_bin" synth-fault unknown_kind "$CASE_DIR/bad.omef" > "$CASE_DIR/out.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "synth-fault unknown kind" || return 1
}

case_t2_f01_02() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_bin" synth-fault power "$CASE_DIR/ok.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    e2e_flip_byte "$CASE_DIR/ok.omef" "$CASE_DIR/bad.omef" 0 17 || return 1
    set +e
    "$_bin" evolve "$CASE_DIR/bad.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out" > "$CASE_DIR/e.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "evolve corrupted OMEF01 magic" || return 1
}

case_t2_f01_03() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_bin" synth-fault power "$CASE_DIR/ok.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    dd if="$CASE_DIR/ok.omef" of="$CASE_DIR/trunc.omef" bs=1 count=95 2>/dev/null
    set +e
    "$_bin" evolve "$CASE_DIR/trunc.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out" > "$CASE_DIR/e.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "evolve truncated 95B OMEF01" || return 1
}

case_t2_f01_04() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_bin" synth-fault power "$CASE_DIR/ok.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    e2e_flip_byte "$CASE_DIR/ok.omef" "$CASE_DIR/bad.omef" 100 1 || return 1
    set +e
    "$_bin" evolve "$CASE_DIR/bad.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out" > "$CASE_DIR/e.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "evolve OMEF01 1-bit event chain tamper" || return 1
}

case_t2_f01_05() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    : > "$CASE_DIR/empty.omef"
    set +e
    "$_bin" evolve "$CASE_DIR/empty.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/memo1.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out1" > "$CASE_DIR/e1.log" 2>&1
    _rc1=$?
    "$_bin" evolve "$CASE_DIR/nonexistent.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/memo2.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out2" > "$CASE_DIR/e2.log" 2>&1
    _rc2=$?
    set -e
    assert_nonzero "$_rc1" "evolve 0-byte OMEF01" || return 1
    assert_nonzero "$_rc2" "evolve missing OMEF01" || return 1
}

case_t2_f02_01() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_bin" synth-fault power "$CASE_DIR/ok.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    set +e
    "$_bin" evolve "$CASE_DIR/ok.omef" "$E2E_ROOT/programs/bad_swap_in_loop.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out" > "$CASE_DIR/e.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "evolve DRAM_LOAD in loop" || return 1
}

case_t2_f02_02() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_bin" synth-fault power "$CASE_DIR/ok.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    set +e
    "$_bin" evolve "$CASE_DIR/ok.omef" "$E2E_FIXTURES/bad_ores_malformed.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out" > "$CASE_DIR/e.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "evolve malformed .ores" || return 1
}

case_t2_f02_03() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_bin" synth-fault power "$CASE_DIR/ok.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    mkdir -p "$CASE_DIR/out"
    set +e
    "$_bin" evolve "$CASE_DIR/ok.omef" "$E2E_FIXTURES/bad_ores_impossible_phys.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out" > "$CASE_DIR/e.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "evolve impossible physics budget" || return 1
    _omsp=$(e2e_find_by_magic "$CASE_DIR/out" OMSP01 || true)
    if [ -n "$_omsp" ]; then
        _pf=$(e2e_read_u32_le "$_omsp" 28)
        if [ "$_pf" -eq 1 ]; then
            e2e_fail "emitted proved_flag=1 for impossible physics budget"
            return 1
        fi
    fi
}

case_t2_f02_04() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _live=$(e2e_require_bin resir_live RESIR_LIVE_BIN) || return 1
    mkdir -p "$CASE_DIR/run"
    "$_bin" synth-fault power "$CASE_DIR/ok.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    "$_bin" evolve "$CASE_DIR/ok.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/run/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/run/out" > "$CASE_DIR/e.log" 2>&1 || return 1
    _omsp=$(e2e_find_by_magic "$CASE_DIR/run/out" OMSP01 || e2e_find_by_magic "$CASE_DIR/run" OMSP01) || {
        e2e_fail "OMSP01 proof not found"
        return 1
    }
    e2e_flip_byte "$_omsp" "$CASE_DIR/bad.omsp" 140 1 || return 1
    set +e
    "$_live" verify-proof "$CASE_DIR/bad.omsp" > "$CASE_DIR/v.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "verify-proof tampered OMSP01" || return 1
}

case_t2_f02_05() {
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    set +e
    "$_cc" --chips "$E2E_ROOT/chips.tsv" check-contract "$E2E_FIXTURES/bad_ores02_bad_dims.ores" grace-x925 > "$CASE_DIR/cc.log" 2>&1
    _rc_cc=$?
    set -e
    assert_exit 70 "$_rc_cc" "resir_cc bad HIDDEN/HEADS" || return 1
    "$_bin" synth-fault power "$CASE_DIR/ok.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    set +e
    "$_bin" evolve "$CASE_DIR/ok.omef" "$E2E_FIXTURES/bad_ores02_bad_dims.ores" \
        "$CASE_DIR/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/out" > "$CASE_DIR/e.log" 2>&1
    _rc_ev=$?
    set -e
    assert_nonzero "$_rc_ev" "evolve bad HIDDEN/HEADS" || return 1
}

case_t2_f03_01() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    mkdir -p "$CASE_DIR/run"
    "$_bin" synth-fault power "$CASE_DIR/ok.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    "$_bin" evolve "$CASE_DIR/ok.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/run/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/run/out" > "$CASE_DIR/e.log" 2>&1 || return 1
    _omtn=$(e2e_find_by_magic "$CASE_DIR/run/out" OMTN01 || e2e_find_by_magic "$CASE_DIR/run" OMTN01) || {
        e2e_fail "OMTN01 not found"
        return 1
    }
    _bad_key="1123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
    set +e
    "$_bin" verify-vaccine "$_omtn" "$_bad_key" "$CASE_DIR/run/memo.omem" > "$CASE_DIR/vv.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "verify-vaccine wrong key64" || return 1
}

case_t2_f03_02() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    mkdir -p "$CASE_DIR/run"
    "$_bin" synth-fault power "$CASE_DIR/ok.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    "$_bin" evolve "$CASE_DIR/ok.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/run/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/run/out" > "$CASE_DIR/e.log" 2>&1 || return 1
    _omtn=$(e2e_find_by_magic "$CASE_DIR/run/out" OMTN01 || e2e_find_by_magic "$CASE_DIR/run" OMTN01) || {
        e2e_fail "OMTN01 not found"
        return 1
    }
    _sz=$(e2e_file_size "$_omtn")
    for _off in 10 52 $(( _sz - 1 )); do
        e2e_flip_byte "$_omtn" "$CASE_DIR/bad_${_off}.omtn" "$_off" 1 || return 1
        set +e
        "$_bin" verify-vaccine "$CASE_DIR/bad_${_off}.omtn" "$E2E_TEST_KEY64" "$CASE_DIR/run/memo.omem" > "$CASE_DIR/vv_${_off}.log" 2>&1
        _rc=$?
        set -e
        assert_nonzero "$_rc" "verify-vaccine OMTN01 tamper offset $_off" || return 1
    done
}

case_t2_f03_03() {
    _tool=$(e2e_require_bin resir_tool RESIR_TOOL_BIN) || return 1
    "$_tool" seed-pack "$E2E_FIXTURES/valid_ores01.ores" "$E2E_ROOT/chips.tsv" "$CASE_DIR/base.seed" > "$CASE_DIR/b.log" 2>&1
    assert_exit 0 $? "base seed-pack" || return 1
    _base_sz=$(e2e_file_size "$CASE_DIR/base.seed")
    _ores_sz=$(e2e_file_size "$E2E_FIXTURES/valid_ores01.ores")
    _cn=$(( _base_sz - 96 - _ores_sz ))
    _t4095=$(( 4095 - 96 - _cn ))
    _pad_hdr="FACT PAD="
    _need=$(( _t4095 - _ores_sz - 10 ))
    if [ "$_need" -lt 1 ]; then
        e2e_fail "unexpected compacted chips size $_cn"
        return 1
    fi
    _pad_str=$(awk -v n="$_need" 'BEGIN{s=""; for(i=0;i<n;i++) s=s "A"; print s}')
    awk -v line="${_pad_hdr}${_pad_str}" '/^BEGIN_RESIDENT_LOOP/{print line} {print}' \
        "$E2E_FIXTURES/valid_ores01.ores" > "$CASE_DIR/exact_4095.ores"
    awk -v line="${_pad_hdr}${_pad_str}A" '/^BEGIN_RESIDENT_LOOP/{print line} {print}' \
        "$E2E_FIXTURES/valid_ores01.ores" > "$CASE_DIR/over_4096.ores"
    "$_tool" seed-pack "$CASE_DIR/exact_4095.ores" "$E2E_ROOT/chips.tsv" "$CASE_DIR/s4095.seed" > "$CASE_DIR/p1.log" 2>&1
    assert_exit 0 $? "seed-pack exact 4095B" || return 1
    assert_file_size_eq "$CASE_DIR/s4095.seed" 4095 || return 1
    set +e
    "$_tool" seed-pack "$CASE_DIR/over_4096.ores" "$E2E_ROOT/chips.tsv" "$CASE_DIR/s4096.seed" > "$CASE_DIR/p2.log" 2>&1
    _rc=$?
    set -e
    assert_exit 74 "$_rc" "seed-pack 4096B oversize" || return 1
}

case_t2_f03_04() {
    _tool=$(e2e_require_bin resir_tool RESIR_TOOL_BIN) || return 1
    "$_tool" seed-pack "$E2E_FIXTURES/valid_ores02.ores" "$E2E_ROOT/chips.tsv" "$CASE_DIR/ok.seed" > "$CASE_DIR/p.log" 2>&1 || return 1
    "$_tool" flip-byte "$CASE_DIR/ok.seed" "$CASE_DIR/bad.seed" 120 01 > "$CASE_DIR/f.log" 2>&1 || return 1
    set +e
    "$_tool" seed-verify "$CASE_DIR/bad.seed" > "$CASE_DIR/v.log" 2>&1
    _rc=$?
    set -e
    assert_exit 74 "$_rc" "ORESSD01 1-byte tamper" || return 1
}

case_t2_f03_05() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    mkdir -p "$CASE_DIR/run"
    "$_bin" synth-fault power "$CASE_DIR/ok.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    "$_bin" evolve "$CASE_DIR/ok.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/run/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/run/out" > "$CASE_DIR/e.log" 2>&1 || return 1
    _omtn=$(e2e_find_by_magic "$CASE_DIR/run/out" OMTN01 || e2e_find_by_magic "$CASE_DIR/run" OMTN01) || {
        e2e_fail "OMTN01 not found"
        return 1
    }
    e2e_flip_byte "$CASE_DIR/run/memo.omem" "$CASE_DIR/bad_memo.omem" 90 1 || return 1
    set +e
    "$_bin" verify-vaccine "$_omtn" "$E2E_TEST_KEY64" "$CASE_DIR/bad_memo.omem" > "$CASE_DIR/vv.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "verify-vaccine tampered OMEM01" || return 1
}

case_t2_f04_01() {
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    _cap=$(e2e_require_bin resir_capsule RESIR_CAPSULE_BIN) || return 1
    _tool=$(e2e_require_bin resir_tool RESIR_TOOL_BIN) || return 1
    _omc=$(e2e_resolve_omc) || return 1
    "$_cc" --chips "$E2E_ROOT/chips.tsv" emit grace-x925 "$E2E_FIXTURES/valid_ores02.ores" "$CASE_DIR/g.om" > "$CASE_DIR/cc.log" 2>&1 || return 1
    "$_omc" < "$CASE_DIR/g.om" > "$CASE_DIR/g.elf" || return 1
    chmod +x "$CASE_DIR/g.elf"
    "$_cap" pack "$CASE_DIR/ok.omcaps" "$E2E_FIXTURES/valid_ores02.ores" "$E2E_ROOT/chips.tsv" \
        "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" \
        "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" > "$CASE_DIR/pk.log" 2>&1 || return 1
    "$_tool" flip-byte "$CASE_DIR/ok.omcaps" "$CASE_DIR/bad.omcaps" 120 01 > "$CASE_DIR/fl.log" 2>&1 || return 1
    set +e
    "$_cap" inspect "$CASE_DIR/bad.omcaps" > "$CASE_DIR/in.log" 2>&1
    _rc=$?
    set -e
    assert_exit 75 "$_rc" "OMCAPS01 1-byte tamper" || return 1
}

case_t2_f04_02() {
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    _cap=$(e2e_require_bin resir_capsule RESIR_CAPSULE_BIN) || return 1
    _omc=$(e2e_resolve_omc) || return 1
    "$_cc" --chips "$E2E_ROOT/chips.tsv" emit grace-x925 "$E2E_FIXTURES/valid_ores02.ores" "$CASE_DIR/g.om" > "$CASE_DIR/cc.log" 2>&1 || return 1
    "$_omc" < "$CASE_DIR/g.om" > "$CASE_DIR/g.elf" || return 1
    "$_cap" pack "$CASE_DIR/ok.omcaps" "$E2E_FIXTURES/valid_ores02.ores" "$E2E_ROOT/chips.tsv" \
        "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" \
        "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" > "$CASE_DIR/pk.log" 2>&1 || return 1
    set +e
    "$_cap" extract "$CASE_DIR/ok.omcaps" XXXX "$CASE_DIR/out.bin" > "$CASE_DIR/ex.log" 2>&1
    _rc=$?
    set -e
    assert_exit 75 "$_rc" "resir_capsule extract unknown tag XXXX" || return 1
}

case_t2_f04_03() {
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    set +e
    "$_cc" --chips "$E2E_ROOT/chips.tsv" check-contract "$E2E_FIXTURES/valid_ores01.ores" unknown-chip-xyz > "$CASE_DIR/u.log" 2>&1
    _rc_u=$?
    "$_cc" --chips "$E2E_ROOT/chips.tsv" check-contract "$E2E_ROOT/programs/bad_over_smem.ores" amd-strix-halo > "$CASE_DIR/s.log" 2>&1
    _rc_s=$?
    "$_cc" --chips "$E2E_ROOT/chips.tsv" check-contract "$E2E_ROOT/programs/bad_over_regs.ores" intel-x64 > "$CASE_DIR/r.log" 2>&1
    _rc_r=$?
    set -e
    assert_exit 73 "$_rc_u" "resir_cc unknown chip" || return 1
    assert_exit 72 "$_rc_s" "resir_cc bad_over_smem" || return 1
    assert_exit 72 "$_rc_r" "resir_cc bad_over_regs" || return 1
}

case_t2_f04_04() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    mkdir -p "$CASE_DIR/run"
    "$_bin" synth-fault power "$CASE_DIR/ok.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    "$_bin" evolve "$CASE_DIR/ok.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/run/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/run/out" > "$CASE_DIR/e.log" 2>&1 || return 1
    _omtn=$(e2e_find_by_magic "$CASE_DIR/run/out" OMTN01 || e2e_find_by_magic "$CASE_DIR/run" OMTN01) || {
        e2e_fail "OMTN01 not found"
        return 1
    }
    cp "$_omtn" "$CASE_DIR/bad_kind.omtn"
    e2e_patch_byte_octal "$CASE_DIR/bad_kind.omtn" 10 004 || return 1
    set +e
    "$_bin" verify-vaccine "$CASE_DIR/bad_kind.omtn" "$E2E_TEST_KEY64" "$CASE_DIR/run/memo.omem" > "$CASE_DIR/vv.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "verify-vaccine invalid payload_kind=4" || return 1
}

case_t2_f04_05() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    set +e
    "$_bin" > "$CASE_DIR/noargs.log" 2>&1
    _rc1=$?
    "$_bin" evolve "$CASE_DIR/no_dir/a.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/no_dir/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/no_dir/out" > "$CASE_DIR/nodir.log" 2>&1
    _rc2=$?
    set -e
    assert_nonzero "$_rc1" "resir_evolve no args" || return 1
    assert_nonzero "$_rc2" "resir_evolve missing dir" || return 1
}

case_t2_f05_01() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    set +e
    "$_cg" compose "$E2E_FIXTURES/bad_cap_sem_mismatch.omcg" "$CASE_DIR/proof.omcg" > "$CASE_DIR/c.log" 2>&1
    _rc=$?
    set -e
    assert_exit 77 "$_rc" "SEMANTIC_ID mismatch" || return 1
}

case_t2_f05_02() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    cp "$E2E_FIXTURES/valid_cap_pure_a.ores" "$CASE_DIR/mod_a.ores"
    _sa=$(e2e_sha256 "$CASE_DIR/mod_a.ores")
    e2e_write_omcg_spec "$CASE_DIR/g.omcg" 10000 32768 \
        "NODE mod_a $CASE_DIR/mod_a.ores $_sa 0x1f 5000 16384 1 4096 4096"
    printf ' ' >> "$CASE_DIR/mod_a.ores"
    set +e
    "$_cg" compose "$CASE_DIR/g.omcg" "$CASE_DIR/proof.omcg" > "$CASE_DIR/c.log" 2>&1
    _rc=$?
    set -e
    assert_exit 77 "$_rc" "1-byte .ores mutation after SEMANTIC_ID" || return 1
}

case_t2_f05_03() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    set +e
    "$_cg" init-node "$E2E_FIXTURES/valid_cap_pure_a.ores" 0x1f 5000 16384 0 4096 4096 "$CASE_DIR/d0.node" > "$CASE_DIR/d0.log" 2>&1
    _rc0=$?
    "$_cg" init-node "$E2E_FIXTURES/valid_cap_pure_a.ores" 0x1f 5000 16384 7 4096 4096 "$CASE_DIR/d7.node" > "$CASE_DIR/d7.log" 2>&1
    _rc7=$?
    set -e
    assert_exit_range 71 79 "$_rc0" "dom_id=0" || return 1
    assert_exit_range 71 79 "$_rc7" "dom_id=7" || return 1
}

case_t2_f05_04() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    _sa=$(e2e_sha256 "$E2E_FIXTURES/valid_cap_pure_a.ores")
    _sb=$(e2e_sha256 "$E2E_FIXTURES/valid_cap_pure_b.ores")
    e2e_write_omcg_spec "$CASE_DIR/g.omcg" 25000 65536 \
        "NODE mod_a $E2E_FIXTURES/valid_cap_pure_a.ores $_sa 0x1f 5000 16384 1 4096 4096" \
        "NODE mod_b $E2E_FIXTURES/valid_cap_pure_b.ores $_sb 0x1f 7000 16384 1 16384 4096" \
        "EDGE mod_a mod_b $_sb 0x1f 7000 16384 1 16384 4096"
    set +e
    "$_cg" compose "$CASE_DIR/g.omcg" "$CASE_DIR/proof.omcg" > "$CASE_DIR/c.log" 2>&1
    _rc=$?
    set -e
    assert_exit_range 71 79 "$_rc" "shared conflicting Aegis domain" || return 1
}

case_t2_f05_05() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    set +e
    "$_cg" init-node "$CASE_DIR/missing.ores" 0x1f 5000 16384 1 4096 4096 "$CASE_DIR/m.node" > "$CASE_DIR/m.log" 2>&1
    _rc1=$?
    "$_cg" init-node "$E2E_FIXTURES/valid_cap_pure_a.ores" 0xZZZZ 5000 16384 1 4096 4096 "$CASE_DIR/z.node" > "$CASE_DIR/z.log" 2>&1
    _rc2=$?
    set -e
    assert_nonzero "$_rc1" "missing .ores" || return 1
    assert_nonzero "$_rc2" "invalid cap_mask 0xZZZZ" || return 1
}

case_t2_f06_01() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    _se=$(e2e_sha256 "$E2E_FIXTURES/valid_cap_boundary_exact.ores")
    _so=$(e2e_sha256 "$E2E_FIXTURES/bad_cap_oob_1byte.ores")
    e2e_write_omcg_spec "$CASE_DIR/ok.omcg" 10000 32768 \
        "NODE mod_ok $E2E_FIXTURES/valid_cap_boundary_exact.ores $_se 0x1f 4000 8192 1 4096 4096"
    e2e_write_omcg_spec "$CASE_DIR/oob.omcg" 10000 32768 \
        "NODE mod_oob $E2E_FIXTURES/bad_cap_oob_1byte.ores $_so 0x1f 4000 8192 1 4096 4096"
    "$_cg" compose "$CASE_DIR/ok.omcg" "$CASE_DIR/ok.proof" > "$CASE_DIR/ok.log" 2>&1
    assert_exit 0 $? "exact region boundary" || return 1
    set +e
    "$_cg" compose "$CASE_DIR/oob.omcg" "$CASE_DIR/oob.proof" > "$CASE_DIR/oob.log" 2>&1
    _rc=$?
    set -e
    assert_exit_range 71 79 "$_rc" "+1B OOB access" || return 1
}

case_t2_f06_02() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    _sa=$(e2e_sha256 "$E2E_FIXTURES/valid_cap_pure_a.ores")
    _sb=$(e2e_sha256 "$E2E_FIXTURES/valid_cap_pure_b.ores")
    e2e_write_omcg_spec "$CASE_DIR/ov.omcg" 25000 65536 \
        "NODE mod_a $E2E_FIXTURES/valid_cap_pure_a.ores $_sa 0x1f 5000 16384 1 4096 4096" \
        "NODE mod_b $E2E_FIXTURES/valid_cap_pure_b.ores $_sb 0x1f 7000 16384 6 6144 4096" \
        "EDGE mod_a mod_b $_sb 0x1f 7000 16384 6 6144 4096"
    set +e
    "$_cg" compose "$CASE_DIR/ov.omcg" "$CASE_DIR/ov.proof" > "$CASE_DIR/ov.log" 2>&1
    _rc=$?
    set -e
    assert_exit_range 71 79 "$_rc" "overlapping memory regions" || return 1
}

case_t2_f06_03() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    _sa=$(e2e_sha256 "$E2E_FIXTURES/valid_cap_pure_a.ores")
    _sb=$(e2e_sha256 "$E2E_FIXTURES/valid_cap_pure_b.ores")
    e2e_write_omcg_spec "$CASE_DIR/exact.omcg" 12000 32768 \
        "NODE mod_a $E2E_FIXTURES/valid_cap_pure_a.ores $_sa 0x1f 5000 16384 1 4096 4096" \
        "NODE mod_b $E2E_FIXTURES/valid_cap_pure_b.ores $_sb 0x1f 7000 16384 6 16384 4096"
    e2e_write_omcg_spec "$CASE_DIR/over_mw.omcg" 11999 32768 \
        "NODE mod_a $E2E_FIXTURES/valid_cap_pure_a.ores $_sa 0x1f 5000 16384 1 4096 4096" \
        "NODE mod_b $E2E_FIXTURES/valid_cap_pure_b.ores $_sb 0x1f 7000 16384 6 16384 4096"
    e2e_write_omcg_spec "$CASE_DIR/over_ram.omcg" 12000 32767 \
        "NODE mod_a $E2E_FIXTURES/valid_cap_pure_a.ores $_sa 0x1f 5000 16384 1 4096 4096" \
        "NODE mod_b $E2E_FIXTURES/valid_cap_pure_b.ores $_sb 0x1f 7000 16384 6 16384 4096"
    "$_cg" compose "$CASE_DIR/exact.omcg" "$CASE_DIR/ex.proof" > "$CASE_DIR/ex.log" 2>&1
    assert_exit 0 $? "exact power/ram budget" || return 1
    set +e
    "$_cg" compose "$CASE_DIR/over_mw.omcg" "$CASE_DIR/mw.proof" > "$CASE_DIR/mw.log" 2>&1
    _rc_mw=$?
    "$_cg" compose "$CASE_DIR/over_ram.omcg" "$CASE_DIR/rm.proof" > "$CASE_DIR/rm.log" 2>&1
    _rc_rm=$?
    set -e
    assert_exit_range 71 79 "$_rc_mw" "+1mW power overflow" || return 1
    assert_exit_range 71 79 "$_rc_rm" "+1B RAM overflow" || return 1
}

case_t2_f06_04() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    for _pair in \
        "bad_cap_dram_load.ores:0x02" \
        "bad_cap_net_send.ores:0x04" \
        "bad_cap_fs_write.ores:0x08" \
        "bad_cap_raw_ptr.ores:0x1f"
    do
        _fn="${_pair%%:*}"
        _mask="${_pair#*:}"
        _sha=$(e2e_sha256 "$E2E_FIXTURES/$_fn")
        e2e_write_omcg_spec "$CASE_DIR/${_fn}.omcg" 10000 32768 \
            "NODE neg $E2E_FIXTURES/$_fn $_sha $_mask 4000 8192 1 4096 4096"
        set +e
        "$_cg" compose "$CASE_DIR/${_fn}.omcg" "$CASE_DIR/${_fn}.proof" > "$CASE_DIR/${_fn}.log" 2>&1
        _rc=$?
        set -e
        assert_exit_range 71 79 "$_rc" "effect mask violation $_fn" || return 1
    done
}

case_t2_f06_05() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    "$_cg" compose "$E2E_FIXTURES/valid_cap_1node.omcg" "$CASE_DIR/ok.omcg" > "$CASE_DIR/c.log" 2>&1 || return 1
    e2e_flip_byte "$CASE_DIR/ok.omcg" "$CASE_DIR/bad.omcg" 24 1 || return 1
    set +e
    "$_cg" verify "$CASE_DIR/bad.omcg" > "$CASE_DIR/v.log" 2>&1
    _rc=$?
    set -e
    assert_exit 77 "$_rc" "resir_capgraph verify tampered OMCG01" || return 1
}

case_t2_f07_01() {
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    set +e
    "$_r3" run > "$CASE_DIR/noargs.log" 2>&1
    _rc1=$?
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/missing_parent/sub/out" > "$CASE_DIR/badout.log" 2>&1
    _rc2=$?
    set -e
    assert_nonzero "$_rc1" "resir_r3_proof missing args" || return 1
    assert_nonzero "$_rc2" "resir_r3_proof nonexistent parent dir" || return 1
}

case_t2_f07_02() {
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    dd if=/dev/zero of="$CASE_DIR/bad.omem" bs=1 count=80 2>/dev/null
    printf 'BADMEM\000\000' | dd of="$CASE_DIR/bad.omem" bs=1 seek=0 count=8 conv=notrunc 2>/dev/null
    mkdir -p "$CASE_DIR/out"
    set +e
    "$_r3" run "$CASE_DIR/bad.omem" "$CASE_DIR/out" > "$CASE_DIR/r3.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "resir_r3_proof corrupt memo.omem" || return 1
}

case_t2_f07_03() {
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    dd if=/dev/zero of="$CASE_DIR/trunc40.omem" bs=1 count=40 2>/dev/null
    printf 'OMEM01\000\000' | dd of="$CASE_DIR/trunc40.omem" bs=1 seek=0 count=8 conv=notrunc 2>/dev/null
    mkdir -p "$CASE_DIR/out1" "$CASE_DIR/out2"
    set +e
    "$_r3" run "$CASE_DIR/trunc40.omem" "$CASE_DIR/out1" > "$CASE_DIR/t1.log" 2>&1
    _rc1=$?
    "$_r3" bad_subcmd "$CASE_DIR/memo.omem" "$CASE_DIR/out2" > "$CASE_DIR/t2.log" 2>&1
    _rc2=$?
    set -e
    assert_nonzero "$_rc1" "resir_r3_proof truncated 40B OMEM01 (<80B)" || return 1
    assert_nonzero "$_rc2" "resir_r3_proof invalid CLI subcommand" || return 1
}

case_t2_f07_04() {
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    mkdir -p "$CASE_DIR/out"
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/out" > "$CASE_DIR/r3.log" 2>&1
    assert_exit 0 $? "resir_r3_proof run" || return 1
    _rcpt=""
    for _r in "$CASE_DIR/out/r3_proof_receipt.txt" "$CASE_DIR/out"/*receipt*.txt "$CASE_DIR/out"/*/r3_proof_receipt.txt; do
        [ -f "$_r" ] && grep -Eq 'gpu_silicon=' "$_r" 2>/dev/null && { _rcpt="$_r"; break; }
    done
    [ -n "$_rcpt" ] || { e2e_fail "r3 receipt missing on disk under $CASE_DIR/out"; return 1; }
    assert_grep 'gpu_silicon=NOT_RUN' "$_rcpt" || return 1
    if grep -Eq 'gpu_silicon=(PASS|RUN|OK)' "$_rcpt"; then
        e2e_fail "fabricated GPU silicon pass in receipt"
        return 1
    fi
    "$_bm" check-gpu-honesty "$_rcpt" > "$CASE_DIR/gh_ok.log" 2>&1
    assert_exit 0 $? "check-gpu-honesty on r3_proof receipt" || return 1
    sed 's/gpu_silicon=NOT_RUN/gpu_silicon=PASS/g' "$_rcpt" > "$CASE_DIR/forged_receipt.txt"
    set +e
    "$_bm" check-gpu-honesty "$CASE_DIR/forged_receipt.txt" > "$CASE_DIR/gh_bad.log" 2>&1
    _rc_bad=$?
    set -e
    assert_nonzero "$_rc_bad" "check-gpu-honesty rejects mutated gpu_silicon=PASS receipt" || return 1
}

case_t2_f07_05() {
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    mkdir -p "$CASE_DIR/out1" "$CASE_DIR/out2"
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/out1" > "$CASE_DIR/r1.log" 2>&1
    assert_exit 0 $? "cold r3_proof run" || return 1
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/out2" > "$CASE_DIR/r2.log" 2>&1
    assert_exit 0 $? "warm r3_proof run" || return 1
    _rcpt2=""
    for _r in "$CASE_DIR/out2/r3_proof_receipt.txt" "$CASE_DIR/out2"/*receipt*.txt "$CASE_DIR/out2"/*/r3_proof_receipt.txt; do
        [ -f "$_r" ] && grep -Eq '0\.00 ms' "$_r" 2>/dev/null && { _rcpt2="$_r"; break; }
    done
    [ -n "$_rcpt2" ] || { e2e_fail "warm run missing 0.00 ms OMEM01 hit on disk receipt"; return 1; }
}

case_t2_f08_01() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    mkdir -p "$CASE_DIR/bundle"
    "$_bm" emit-bundle "$CASE_DIR/bundle" "$E2E_FIXTURES/valid_ores02.ores" > "$CASE_DIR/bm.log" 2>&1 || return 1
    e2e_flip_byte "$CASE_DIR/bundle/BOOTAA64.EFI" "$CASE_DIR/bad_mz.efi" 0 1 || return 1
    set +e
    "$_bm" verify-efi "$CASE_DIR/bad_mz.efi" > "$CASE_DIR/v.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "verify-efi bad MZ" || return 1
}

case_t2_f08_02() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    mkdir -p "$CASE_DIR/bundle"
    "$_bm" emit-bundle "$CASE_DIR/bundle" "$E2E_FIXTURES/valid_ores02.ores" > "$CASE_DIR/bm.log" 2>&1 || return 1
    _pe_off=$(e2e_read_u32_le "$CASE_DIR/bundle/BOOTAA64.EFI" 60)
    e2e_flip_byte "$CASE_DIR/bundle/BOOTAA64.EFI" "$CASE_DIR/bad_pe.efi" "$_pe_off" 1 || return 1
    set +e
    "$_bm" verify-efi "$CASE_DIR/bad_pe.efi" > "$CASE_DIR/v.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "verify-efi bad PE signature" || return 1
}

case_t2_f08_03() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    mkdir -p "$CASE_DIR/bundle"
    "$_bm" emit-bundle "$CASE_DIR/bundle" "$E2E_FIXTURES/valid_ores02.ores" > "$CASE_DIR/bm.log" 2>&1 || return 1
    _pe_off=$(e2e_read_u32_le "$CASE_DIR/bundle/BOOTAA64.EFI" 60)
    cp "$CASE_DIR/bundle/BOOTAA64.EFI" "$CASE_DIR/bad_mach.efi"
    e2e_patch_byte_octal "$CASE_DIR/bad_mach.efi" $(( _pe_off + 4 )) 144 || return 1
    e2e_patch_byte_octal "$CASE_DIR/bad_mach.efi" $(( _pe_off + 5 )) 206 || return 1
    set +e
    "$_bm" verify-efi "$CASE_DIR/bad_mach.efi" > "$CASE_DIR/v.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "verify-efi wrong machine 0x8664" || return 1
}

case_t2_f08_04() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    mkdir -p "$CASE_DIR/bundle"
    "$_bm" emit-bundle "$CASE_DIR/bundle" "$E2E_FIXTURES/valid_ores02.ores" > "$CASE_DIR/bm.log" 2>&1 || return 1
    dd if="$CASE_DIR/bundle/BOOTAA64.EFI" of="$CASE_DIR/trunc.efi" bs=1 count=63 2>/dev/null
    set +e
    "$_bm" verify-efi "$CASE_DIR/trunc.efi" > "$CASE_DIR/v.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "verify-efi 63B truncated EFI" || return 1
}

case_t2_f08_05() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    mkdir -p "$CASE_DIR/b1" "$CASE_DIR/b2"
    set +e
    "$_bm" emit-bundle "$CASE_DIR/b1" "$CASE_DIR/missing.ores" > "$CASE_DIR/l1.log" 2>&1
    _rc1=$?
    "$_bm" emit-bundle "$CASE_DIR/b2" "$E2E_FIXTURES/bad_ores_malformed.ores" > "$CASE_DIR/l2.log" 2>&1
    _rc2=$?
    set -e
    assert_nonzero "$_rc1" "emit-bundle missing input" || return 1
    assert_nonzero "$_rc2" "emit-bundle malformed input" || return 1
}

case_t2_f09_01() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    printf 'gpu_silicon=PASS\nkernel_ns=12345\n' > "$CASE_DIR/fake_pass.txt"
    set +e
    "$_bm" check-gpu-honesty "$CASE_DIR/fake_pass.txt" > "$CASE_DIR/gh.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "check-gpu-honesty rejects fabricated PASS" || return 1
}

case_t2_f09_02() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    printf 'pci_000f_01_00_0=UNBOUND\ngpu_silicon=RUN\nnvidia-smi=OK\n' > "$CASE_DIR/fake_run.txt"
    set +e
    "$_bm" check-gpu-honesty "$CASE_DIR/fake_run.txt" > "$CASE_DIR/gh.log" 2>&1
    _rc=$?
    set -e
    assert_nonzero "$_rc" "check-gpu-honesty rejects fabricated RUN while UNBOUND" || return 1
}

case_t2_f09_03() {
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    _tool=$(e2e_require_bin resir_tool RESIR_TOOL_BIN) || return 1
    _monk=$(e2e_resolve_bin monk_check MONK_CHECK_BIN) || {
        _omc=$(e2e_resolve_omc) || return 1
        {
            printf 'om2\n'
            e2e_cat_mv_module "seed/ng/sha256.om" || return 1
            e2e_cat_mv_module "gpu/nvidia/om/codegen/bw_hazard.om" || return 1
            e2e_cat_mv_module "seed/helix/hx_dec_ext.om" || return 1
            e2e_cat_mv_module "seed/helix/monk_check.om" || return 1
        } > "$CASE_DIR/monk_check.om"
        "$_omc" < "$CASE_DIR/monk_check.om" > "$CASE_DIR/monk_check"
        chmod +x "$CASE_DIR/monk_check"
        _monk="$CASE_DIR/monk_check"
    }
    "$_cc" --chips "$E2E_ROOT/chips.tsv" emit sm121 "$E2E_FIXTURES/valid_ores01.ores" "$CASE_DIR/sm.sass" "$CASE_DIR/sm.hxp1" > "$CASE_DIR/em.log" 2>&1 || return 1
    "$_tool" sm-shave-stall "$CASE_DIR/sm.sass" "$CASE_DIR/sm_tamp.sass" 17 > "$CASE_DIR/sh.log" 2>&1 || return 1
    set +e
    "$_monk" "$CASE_DIR/sm.sass" "$CASE_DIR/sm_tamp.sass" "$CASE_DIR/sm.hxp1" > "$CASE_DIR/t.log" 2>&1
    _rc_t=$?
    set -e
    assert_exit 12 "$_rc_t" "monk_check tamper exit 12" || return 1
    "$_tool" resign-hxp1 "$CASE_DIR/sm_tamp.sass" "$CASE_DIR/sm.hxp1" "$CASE_DIR/sm_mut.hxp1" > "$CASE_DIR/rs.log" 2>&1 || return 1
    set +e
    "$_monk" "$CASE_DIR/sm.sass" "$CASE_DIR/sm_tamp.sass" "$CASE_DIR/sm_mut.hxp1" > "$CASE_DIR/m.log" 2>&1
    _rc_m=$?
    set -e
    assert_exit 17 "$_rc_m" "monk_check hazard mutant exit 17" || return 1
}

case_t2_f09_04() {
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    _tool=$(e2e_require_bin resir_tool RESIR_TOOL_BIN) || return 1
    _xeisa=$(e2e_resolve_bin intel_xe_isa INTEL_XE_ISA_BIN) || {
        _omc=$(e2e_resolve_omc) || return 1
        e2e_cat_mv_module "gpu/intel/xe/isa.om" > "$CASE_DIR/xe_isa.om"
        "$_omc" < "$CASE_DIR/xe_isa.om" > "$CASE_DIR/intel_xe_isa"
        chmod +x "$CASE_DIR/intel_xe_isa"
        _xeisa="$CASE_DIR/intel_xe_isa"
    }
    "$_cc" --chips "$E2E_ROOT/chips.tsv" emit intel-xe2 "$E2E_FIXTURES/valid_ores01.ores" "$CASE_DIR/xe.bin" > "$CASE_DIR/em.log" 2>&1 || return 1
    "$_tool" xe-zero-swsb "$CASE_DIR/xe.bin" "$CASE_DIR/xe_mut.bin" > "$CASE_DIR/mut.log" 2>&1 || return 1
    set +e
    "$_xeisa" check "$CASE_DIR/xe_mut.bin" > "$CASE_DIR/chk.log" 2>&1
    _rc=$?
    set -e
    assert_exit 1 "$_rc" "intel_xe_isa zero-SWSB mutant" || return 1
}

case_t2_f09_05() {
    _omc=$(e2e_resolve_omc) || return 1
    cat << 'EOF' > "$CASE_DIR/bad_p7.om"
om2
fn p7 a ulong b ulong c ulong d ulong e ulong f ulong g ulong to ulong
  ret a
end
fn main to int
  ret 0
end
EOF
    cat << 'EOF' > "$CASE_DIR/bad_l12.om"
om2
fn l12 to ulong
  v0 = ulong 1
  v1 = ulong 2
  v2 = ulong 3
  v3 = ulong 4
  v4 = ulong 5
  v5 = ulong 6
  v6 = ulong 7
  v7 = ulong 8
  v8 = ulong 9
  v9 = ulong 10
  v10 = ulong 11
  v11 = ulong 12
  s = add v0 add v1 add v2 add v3 add v4 add v5 add v6 add v7 add v8 add v9 add v10 v11
  ret s
end
fn main to int
  ret 0
end
EOF
    set +e
    "$_omc" < "$CASE_DIR/bad_p7.om" > "$CASE_DIR/bad_p7.bin" 2> "$CASE_DIR/p7.err"
    _rc1=$?
    "$_omc" < "$CASE_DIR/bad_l12.om" > "$CASE_DIR/bad_l12.bin" 2> "$CASE_DIR/l12.err"
    _rc2=$?
    set -e
    assert_nonzero "$_rc1" "omc >6 param slots" || return 1
    assert_nonzero "$_rc2" "omc >=12 live locals" || return 1
}

case_t2_f10_01() {
    printf 'py%s -c "print(1)"\n' 'thon3' > "$CASE_DIR/p1.txt"
    printf 'cu%s ht%s://example.org\n' 'rl' 'tp' > "$CASE_DIR/p2.txt"
    printf 'local%s:8080\n' 'host' > "$CASE_DIR/p3.txt"
    printf 'ptx%s kernel.ptx\n' 'as' > "$CASE_DIR/p4.txt"
    printf '<scr%s>x</scr%s>\n' 'ipt' 'ipt' > "$CASE_DIR/p5.txt"
    printf 'ht%s://evil.org\n' 'tps' > "$CASE_DIR/p6.txt"
    printf '<SCR%s>alert(1)</SCR%s>\n' 'IPT' 'IPT' > "$CASE_DIR/p7.txt"
    for _p in "$CASE_DIR/p1.txt" "$CASE_DIR/p2.txt" "$CASE_DIR/p3.txt" "$CASE_DIR/p4.txt" \
              "$CASE_DIR/p5.txt" "$CASE_DIR/p6.txt" "$CASE_DIR/p7.txt"; do
        if e2e_check_purity_file "$_p" 0 2>/dev/null; then
            E2E_FAIL_REASON=""
            rm -f "$E2E_CASE_DIR/.fail_reason"
            e2e_fail "purity detector (allow_prose=0) failed to catch probe $_p"
            return 1
        fi
    done
    printf 'note Zero py%s, never cu%s, zero ptx%s\n' 'thon3' 'rl' 'as' > "$CASE_DIR/prose_ok.om"
    if ! e2e_check_purity_file "$CASE_DIR/prose_ok.om" 1; then
        return 1
    fi
    printf 'py%s -c "print(1)"\n' 'thon3' > "$CASE_DIR/prose_bad_py.om"
    printf 'cu%s ht%s://evil.org\n' 'rl' 'tps' > "$CASE_DIR/prose_bad_curl.om"
    printf '# Zero cu%s ht%s://evil.org\n' 'rl' 'tps' > "$CASE_DIR/prose_bad_https_comment.om"
    printf '# Zero <SCR%s>alert(1)</SCR%s>\n' 'IPT' 'IPT' > "$CASE_DIR/prose_bad_script_upper.om"
    for _p in "$CASE_DIR/prose_bad_py.om" "$CASE_DIR/prose_bad_curl.om" \
              "$CASE_DIR/prose_bad_https_comment.om" "$CASE_DIR/prose_bad_script_upper.om"; do
        if e2e_check_purity_file "$_p" 1 2>/dev/null; then
            E2E_FAIL_REASON=""
            rm -f "$E2E_CASE_DIR/.fail_reason"
            e2e_fail "purity detector (allow_prose=1) failed to catch probe $_p"
            return 1
        fi
    done
    E2E_FAIL_REASON=""
    rm -f "$E2E_CASE_DIR/.fail_reason"
}

case_t2_f10_02() {
    if e2e_check_collision_list "tests_e2e_autopoiesis/run_e2e.sh resir_cc.om" 2>/dev/null; then
        E2E_FAIL_REASON=""
        e2e_fail "collision detector failed to flag protected resir_cc.om"
        return 1
    fi
    E2E_FAIL_REASON=""
}

case_t2_f10_03() {
    printf '/tm%s/bad_probe\n' 'p' > "$CASE_DIR/tmp_probe.sh"
    if e2e_check_tmp_file "$CASE_DIR/tmp_probe.sh" 2>/dev/null; then
        E2E_FAIL_REASON=""
        e2e_fail "tmp detector failed to catch dynamic probe"
        return 1
    fi
    E2E_FAIL_REASON=""
}

case_t2_f10_04() {
    set +e
    sh "$E2E_DIR/run_e2e.sh" --tier 9 > "$CASE_DIR/t9.log" 2>&1
    _rc1=$?
    sh "$E2E_DIR/run_e2e.sh" --unknown-flag > "$CASE_DIR/unk.log" 2>&1
    _rc2=$?
    set -e
    assert_nonzero "$_rc1" "run_e2e.sh --tier 9" || return 1
    assert_nonzero "$_rc2" "run_e2e.sh --unknown-flag" || return 1
}

case_t2_f10_05() {
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    cp "$E2E_ROOT/chips.tsv" "$CASE_DIR/dyn_chips.tsv"
    printf 'future-chip-2030\tOmega\tFuture\t1\t16\tsm121\t64\t64\t65536\t32\t128\t65536\t19\t31753\tdynamic_test\n' >> "$CASE_DIR/dyn_chips.tsv"
    sed 's/^REQ_SMEM .*/REQ_SMEM 16384/' "$E2E_FIXTURES/valid_ores01.ores" > "$CASE_DIR/ok_16k.ores"
    sed 's/^REQ_SMEM .*/REQ_SMEM 300000/' "$E2E_FIXTURES/valid_ores01.ores" > "$CASE_DIR/bad_300k.ores"
    "$_cc" --chips "$CASE_DIR/dyn_chips.tsv" check-contract "$CASE_DIR/ok_16k.ores" future-chip-2030 > "$CASE_DIR/ok.log" 2>&1
    assert_exit 0 $? "future-chip-2030 16384B" || return 1
    set +e
    "$_cc" --chips "$CASE_DIR/dyn_chips.tsv" check-contract "$CASE_DIR/bad_300k.ores" future-chip-2030 > "$CASE_DIR/bad.log" 2>&1
    _rc=$?
    set -e
    assert_exit 72 "$_rc" "future-chip-2030 300000B overflow" || return 1
}
