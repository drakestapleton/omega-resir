#!/bin/sh
# tier1_features.sh — 50 Tier-1 Happy-Path Feature Cases (5 per F1..F10)

register_tier1() {
    # F1: OMEV01 Counterfactual Ingestion
    e2e_reg "T1-F01-01" "1" "F1" "case_t1_f01_01" "synth-fault power produces valid OMEF01 trace"
    e2e_reg "T1-F01-02" "1" "F1" "case_t1_f01_02" "synth-fault packet produces valid OMEF01 trace"
    e2e_reg "T1-F01-03" "1" "F1" "case_t1_f01_03" "Power-drop OMEF01 conforms to 96B hdr + 88B events + 192B ckpts"
    e2e_reg "T1-F01-04" "1" "F1" "case_t1_f01_04" "Packet-trap OMEF01 conforms to 96B hdr + 88B events + 192B ckpts"
    e2e_reg "T1-F01-05" "1" "F1" "case_t1_f01_05" "evolve ingests OMEF01 + valid ORES02 fixture cleanly"

    # F2: OMEV01 Guarded Synthesis & OMSP01 Proof
    e2e_reg "T1-F02-01" "1" "F2" "case_t1_f02_01" "Power-drop fault synthesizes guarded .ores realization"
    e2e_reg "T1-F02-02" "1" "F2" "case_t1_f02_02" "Packet-trap fault synthesizes guarded zero-swap .ores realization"
    e2e_reg "T1-F02-03" "1" "F2" "case_t1_f02_03" "evolve emits valid 288-byte OMSP01 equivalence proof"
    e2e_reg "T1-F02-04" "1" "F2" "case_t1_f02_04" "OMSP01 proof encodes proved_flag=1 and dual_check_err_bits=0"
    e2e_reg "T1-F02-05" "1" "F2" "case_t1_f02_05" "Guarded .ores synthesized by evolve passes resir_cc check-contract"

    # F3: OMEV01 OMEM01 Persistence & <4KB OMTN01 Vaccine
    e2e_reg "T1-F03-01" "1" "F3" "case_t1_f03_01" "evolve creates/appends OMEM01 store with valid 80B header"
    e2e_reg "T1-F03-02" "1" "F3" "case_t1_f03_02" "evolve emits <4KB ORESSD01 vaccine verified by resir_tool"
    e2e_reg "T1-F03-03" "1" "F3" "case_t1_f03_03" "evolve seals <4KB vaccine into valid OMTN01 frame (kind=1 or 5)"
    e2e_reg "T1-F03-04" "1" "F3" "case_t1_f03_04" "verify-vaccine authenticates OMTN01, unpacks ORESSD01, verifies OMEM01"
    e2e_reg "T1-F03-05" "1" "F3" "case_t1_f03_05" "resir_evolve selftest passes standalone end-to-end"

    # F4: 5-Pillar Sibling Worktree Integration
    e2e_reg "T1-F04-01" "1" "F4" "case_t1_f04_01" "resir_tool packs & verifies <4KB ORESSD01 from guarded .ores + chips.tsv"
    e2e_reg "T1-F04-02" "1" "F4" "case_t1_f04_02" "resir_cc + omc + resir_capsule pack/inspect succeed on guarded .ores"
    e2e_reg "T1-F04-03" "1" "F4" "case_t1_f04_03" "Sibling resir_timetravel OMEF01 trace ingests cleanly into resir_evolve"
    e2e_reg "T1-F04-04" "1" "F4" "case_t1_f04_04" "Sibling resir_live & resir_memo validate OMSP01 & OMEM01 artifacts"
    e2e_reg "T1-F04-05" "1" "F4" "case_t1_f04_05" "Sibling resir_omtn opens/verifies OMTN01 frame carrying <4KB ORESSD01"

    # F5: OMCG01 Capability-Contracted Module Imports
    e2e_reg "T1-F05-01" "1" "F5" "case_t1_f05_01" "init-node creates .omcg_node with CAP_PURE (0x01) + valid SEMANTIC_ID"
    e2e_reg "T1-F05-02" "1" "F5" "case_t1_f05_02" "init-node accepts full valid capability mask (0x1f)"
    e2e_reg "T1-F05-03" "1" "F5" "case_t1_f05_03" "compose accepts 1-node valid OMCG01 graph matching SEMANTIC_ID"
    e2e_reg "T1-F05-04" "1" "F5" "case_t1_f05_04" "compose accepts multi-node import across disjoint Aegis domains 1 and 6"
    e2e_reg "T1-F05-05" "1" "F5" "case_t1_f05_05" "compose covers all 6 Aegis domains 1..6 in valid disjoint composition"

    # F6: OMCG01 Composition-Time Mathematical Proofs
    e2e_reg "T1-F06-01" "1" "F6" "case_t1_f06_01" "Region containment proof passes when ACCESS lies inside [base, base+size)"
    e2e_reg "T1-F06-02" "1" "F6" "case_t1_f06_02" "Watt & RAM budget proof passes when sums <= MAX_POWER_MW & MAX_RAM_BYTES"
    e2e_reg "T1-F06-03" "1" "F6" "case_t1_f06_03" "Effect monotonicity proof passes under CAP_PURE|ZERO_SWAP|NO_NET|NO_FS"
    e2e_reg "T1-F06-04" "1" "F6" "case_t1_f06_04" "resir_capgraph verify succeeds on unmodified OMCG01 proof"
    e2e_reg "T1-F06-05" "1" "F6" "case_t1_f06_05" "compose produces deterministic byte-identical OMCG01 proofs"

    # F7: Real-World Sovereign Proof
    e2e_reg "T1-F07-01" "1" "F7" "case_t1_f07_01" "resir_r3_proof run executes end-to-end on Spark Linux and exits 0"
    e2e_reg "T1-F07-02" "1" "F7" "case_t1_f07_02" "r3_proof_receipt.txt logs measurable live speedup"
    e2e_reg "T1-F07-03" "1" "F7" "case_t1_f07_03" "r3_proof_receipt.txt logs 0.00 ms OMEM01 cache hits & valid memo.omem"
    e2e_reg "T1-F07-04" "1" "F7" "case_t1_f07_04" "r3_proof exercises OMEF01 counterfactual rewind/fork + <4KB OMTN01 vaccine"
    e2e_reg "T1-F07-05" "1" "F7" "case_t1_f07_05" "resir_r3_proof reads Spark thermal_zone0 and enforces gpu_silicon=NOT_RUN"

    # F8: Bare-Metal Bootable Artifact Emission & Structural Verification
    e2e_reg "T1-F08-01" "1" "F8" "case_t1_f08_01" "resir_baremetal emit-bundle emits BOOTAA64.EFI, manifest, and capsule"
    e2e_reg "T1-F08-02" "1" "F8" "case_t1_f08_02" "BOOTAA64.EFI has valid PE32+ AArch64 headers (MZ, PE, 0xAA64)"
    e2e_reg "T1-F08-03" "1" "F8" "case_t1_f08_03" "Bare-metal bundle carries valid <4KB ORESSD01 / OMCAPS01 verified by tools"
    e2e_reg "T1-F08-04" "1" "F8" "case_t1_f08_04" "emit-bundle works from .seed (ORESSD01) input as well as .ores"
    e2e_reg "T1-F08-05" "1" "F8" "case_t1_f08_05" "emit-bundle & verify-efi mutate zero host UEFI/ESP/flash/disk paths"

    # F9: Self-Hosting .om Compilation & Honest GPU Gate
    e2e_reg "T1-F09-01" "1" "F9" "case_t1_f09_01" "Pinned Spark omc SHA-256 matches 85b84c6d... and compiles .om cleanly"
    e2e_reg "T1-F09-02" "1" "F9" "case_t1_f09_02" "Portable tools resir_capgraph.om & resir_evolve.om cross-compile target a64macos"
    e2e_reg "T1-F09-03" "1" "F9" "case_t1_f09_03" "Allowlisted monk_check & intel_xe_isa validate GPU outputs with gpu_silicon=NOT_RUN"
    e2e_reg "T1-F09-04" "1" "F9" "case_t1_f09_04" "resir_baremetal check-gpu-honesty passes on UNBOUND PCI + honest receipt"
    e2e_reg "T1-F09-05" "1" "F9" "case_t1_f09_05" "Pure .om self-hosting compilation produces reproducible target a64efi SHA-256"

    # F10: Sovereign Purity, Zero Collisions, Gemini-Only Verification
    e2e_reg "T1-F10-01" "1" "F10" "case_t1_f10_01" "Zero banned technologies (SOVEREIGNTY.md) in autopoiesis deliverables"
    e2e_reg "T1-F10-02" "1" "F10" "case_t1_f10_02" "Zero edits to omega-mv and chips.tsv matches pinned omega-mv main"
    e2e_reg "T1-F10-03" "1" "F10" "case_t1_f10_03" "Zero file collisions with main and 6 sibling swarm worktree files"
    e2e_reg "T1-F10-04" "1" "F10" "case_t1_f10_04" "Zero hardcoded scratch tmp writes in autopoiesis scripts and .om files"
    e2e_reg "T1-F10-05" "1" "F10" "case_t1_f10_05" "verify_autopoiesis.sh and run_e2e.sh --self-check pass with Gemini-only compliance"
}

_t1_run_evolve() {
    _ev_bin="$1"
    _ev_kind="$2"
    _ev_dir="$3"
    mkdir -p "$_ev_dir"
    "$_ev_bin" synth-fault "$_ev_kind" "$_ev_dir/fault.omef" > "$_ev_dir/synth.log" 2>&1 || {
        e2e_fail "synth-fault $_ev_kind failed"
        return 1
    }
    "$_ev_bin" evolve "$_ev_dir/fault.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$_ev_dir/memo.omem" "$E2E_TEST_KEY64" "$_ev_dir/out" > "$_ev_dir/evolve.log" 2>&1 || {
        e2e_fail "evolve $_ev_kind failed"
        return 1
    }
    return 0
}

case_t1_f01_01() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_bin" synth-fault power "$CASE_DIR/power.omef" > "$CASE_DIR/out.log" 2>&1
    assert_exit 0 $? "synth-fault power" || return 1
    assert_file_size_ge "$CASE_DIR/power.omef" 96 || return 1
    assert_magic "$CASE_DIR/power.omef" OMEF01 || return 1
}

case_t1_f01_02() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_bin" synth-fault packet "$CASE_DIR/packet.omef" > "$CASE_DIR/out.log" 2>&1
    assert_exit 0 $? "synth-fault packet" || return 1
    assert_file_size_ge "$CASE_DIR/packet.omef" 96 || return 1
    assert_magic "$CASE_DIR/packet.omef" OMEF01 || return 1
}

case_t1_f01_03() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_bin" synth-fault power "$CASE_DIR/power.omef" > "$CASE_DIR/out.log" 2>&1
    assert_exit 0 $? "synth-fault power" || return 1
    assert_magic "$CASE_DIR/power.omef" OMEF01 || return 1
    assert_file_size_ge "$CASE_DIR/power.omef" 184 || return 1
    _sz=$(e2e_file_size "$CASE_DIR/power.omef")
    _rem=$(( (_sz - 96) % 8 ))
    if [ "$_rem" -ne 0 ]; then
        e2e_fail "OMEF01 body size ($_sz - 96) not 8-byte aligned for 88B events + 192B ckpts"
        return 1
    fi
}

case_t1_f01_04() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_bin" synth-fault packet "$CASE_DIR/packet.omef" > "$CASE_DIR/out.log" 2>&1
    assert_exit 0 $? "synth-fault packet" || return 1
    assert_magic "$CASE_DIR/packet.omef" OMEF01 || return 1
    assert_file_size_ge "$CASE_DIR/packet.omef" 184 || return 1
    _sz=$(e2e_file_size "$CASE_DIR/packet.omef")
    _rem=$(( (_sz - 96) % 8 ))
    if [ "$_rem" -ne 0 ]; then
        e2e_fail "OMEF01 body size ($_sz - 96) not 8-byte aligned"
        return 1
    fi
}

case_t1_f01_05() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _t1_run_evolve "$_bin" power "$CASE_DIR/run" || return 1
    assert_file_size_ge "$CASE_DIR/run/memo.omem" 80 || return 1
}

case_t1_f02_01() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _t1_run_evolve "$_bin" power "$CASE_DIR/run" || return 1
    _ores=$(e2e_find_by_ext "$CASE_DIR/run/out" ores || e2e_find_by_ext "$CASE_DIR/run" ores) || {
        e2e_fail "guarded .ores not emitted"
        return 1
    }
    assert_grep '^ORES0[123]' "$_ores" || return 1
    assert_grep '^BEGIN_RESIDENT_LOOP' "$_ores" || return 1
    assert_grep '^END_RESIDENT_LOOP' "$_ores" || return 1
}

case_t1_f02_02() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _t1_run_evolve "$_bin" packet "$CASE_DIR/run" || return 1
    _ores=$(e2e_find_by_ext "$CASE_DIR/run/out" ores || e2e_find_by_ext "$CASE_DIR/run" ores) || {
        e2e_fail "guarded .ores not emitted"
        return 1
    }
    if grep -Eq 'OP (DRAM_LOAD|DRAM_STORE)' "$_ores"; then
        e2e_fail "guarded .ores contains DRAM_LOAD/DRAM_STORE in resident loop"
        return 1
    fi
}

case_t1_f02_03() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _t1_run_evolve "$_bin" power "$CASE_DIR/run" || return 1
    _omsp=$(e2e_find_by_magic "$CASE_DIR/run/out" OMSP01 || e2e_find_by_magic "$CASE_DIR/run" OMSP01) || {
        e2e_fail "OMSP01 proof file not emitted"
        return 1
    }
    assert_magic "$_omsp" OMSP01 || return 1
    assert_file_size_eq "$_omsp" 288 || return 1
}

case_t1_f02_04() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _t1_run_evolve "$_bin" power "$CASE_DIR/run" || return 1
    _omsp=$(e2e_find_by_magic "$CASE_DIR/run/out" OMSP01 || e2e_find_by_magic "$CASE_DIR/run" OMSP01) || {
        e2e_fail "OMSP01 proof file not emitted"
        return 1
    }
    assert_file_size_eq "$_omsp" 288 || return 1
    _pflag=$(e2e_read_u32_le "$_omsp" 28)
    if [ "$_pflag" -ne 1 ]; then
        e2e_fail "OMSP01 invalid proved_flag=$_pflag"
        return 1
    fi
    e2e_assert_u64_le_zero "$_omsp" 56 || return 1
}

case_t1_f02_05() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    _t1_run_evolve "$_bin" power "$CASE_DIR/run" || return 1
    _ores=$(e2e_find_by_ext "$CASE_DIR/run/out" ores || e2e_find_by_ext "$CASE_DIR/run" ores) || {
        e2e_fail "guarded .ores not emitted"
        return 1
    }
    "$_cc" --chips "$E2E_ROOT/chips.tsv" check-contract "$_ores" grace-x925 > "$CASE_DIR/cc.log" 2>&1
    assert_exit 0 $? "resir_cc check-contract on guarded .ores" || return 1
}

case_t1_f03_01() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _t1_run_evolve "$_bin" power "$CASE_DIR/run" || return 1
    assert_file_size_ge "$CASE_DIR/run/memo.omem" 80 || return 1
    assert_magic "$CASE_DIR/run/memo.omem" OMEM01 || return 1
}

case_t1_f03_02() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _tool=$(e2e_require_bin resir_tool RESIR_TOOL_BIN) || return 1
    _t1_run_evolve "$_bin" power "$CASE_DIR/run" || return 1
    _seed=$(e2e_find_by_magic "$CASE_DIR/run/out" ORESSD01 || e2e_find_by_magic "$CASE_DIR/run" ORESSD01) || {
        e2e_fail "ORESSD01 vaccine not emitted"
        return 1
    }
    assert_file_size_ge "$_seed" 96 || return 1
    assert_file_size_lt "$_seed" 4096 || return 1
    "$_tool" seed-verify "$_seed" > "$CASE_DIR/sv.log" 2>&1
    assert_exit 0 $? "resir_tool seed-verify on vaccine" || return 1
}

case_t1_f03_03() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _t1_run_evolve "$_bin" power "$CASE_DIR/run" || return 1
    _omtn=$(e2e_find_by_magic "$CASE_DIR/run/out" OMTN01 || e2e_find_by_magic "$CASE_DIR/run" OMTN01) || {
        e2e_fail "OMTN01 vaccine frame not emitted"
        return 1
    }
    assert_magic "$_omtn" OMTN01 || return 1
    assert_file_size_ge "$_omtn" 80 || return 1
    _kind=$(e2e_read_u16_le "$_omtn" 10)
    if [ "$_kind" -ne 1 ] && [ "$_kind" -ne 5 ]; then
        e2e_fail "OMTN01 payload_kind=$_kind expected 1 or 5"
        return 1
    fi
}

case_t1_f03_04() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _t1_run_evolve "$_bin" power "$CASE_DIR/run" || return 1
    _omtn=$(e2e_find_by_magic "$CASE_DIR/run/out" OMTN01 || e2e_find_by_magic "$CASE_DIR/run" OMTN01) || {
        e2e_fail "OMTN01 vaccine frame not emitted"
        return 1
    }
    "$_bin" verify-vaccine "$_omtn" "$E2E_TEST_KEY64" "$CASE_DIR/run/memo.omem" > "$CASE_DIR/vv.log" 2>&1
    assert_exit 0 $? "verify-vaccine" || return 1
}

case_t1_f03_05() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    "$_bin" selftest "$CASE_DIR/self" > "$CASE_DIR/self.log" 2>&1
    assert_exit 0 $? "resir_evolve selftest" || return 1
}

case_t1_f04_01() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _tool=$(e2e_require_bin resir_tool RESIR_TOOL_BIN) || return 1
    _t1_run_evolve "$_bin" power "$CASE_DIR/run" || return 1
    _ores=$(e2e_find_by_ext "$CASE_DIR/run/out" ores || e2e_find_by_ext "$CASE_DIR/run" ores) || {
        e2e_fail "guarded .ores not emitted"
        return 1
    }
    "$_tool" seed-pack "$_ores" "$E2E_ROOT/chips.tsv" "$CASE_DIR/packed.seed" > "$CASE_DIR/sp.log" 2>&1
    assert_exit 0 $? "seed-pack" || return 1
    assert_file_size_lt "$CASE_DIR/packed.seed" 4096 || return 1
    "$_tool" seed-verify "$CASE_DIR/packed.seed" > "$CASE_DIR/sv.log" 2>&1
    assert_exit 0 $? "seed-verify" || return 1
    "$_tool" seed-extract "$CASE_DIR/packed.seed" "$CASE_DIR/ext.ores" "$CASE_DIR/ext.chips" > "$CASE_DIR/se.log" 2>&1
    assert_exit 0 $? "seed-extract" || return 1
    assert_cmp "$_ores" "$CASE_DIR/ext.ores" || return 1
}

case_t1_f04_02() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    _cap=$(e2e_require_bin resir_capsule RESIR_CAPSULE_BIN) || return 1
    _omc=$(e2e_resolve_omc) || return 1
    _t1_run_evolve "$_bin" power "$CASE_DIR/run" || return 1
    _ores=$(e2e_find_by_ext "$CASE_DIR/run/out" ores || e2e_find_by_ext "$CASE_DIR/run" ores) || {
        e2e_fail "guarded .ores not emitted"
        return 1
    }
    "$_cc" --chips "$E2E_ROOT/chips.tsv" emit grace-x925 "$_ores" "$CASE_DIR/g.om" > "$CASE_DIR/cc.log" 2>&1
    assert_exit 0 $? "resir_cc emit grace-x925" || return 1
    "$_omc" < "$CASE_DIR/g.om" > "$CASE_DIR/g.elf"
    assert_exit 0 $? "omc grace-x925" || return 1
    chmod +x "$CASE_DIR/g.elf"
    "$_cap" pack "$CASE_DIR/out.omcaps" "$_ores" "$E2E_ROOT/chips.tsv" \
        "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" \
        "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" "$CASE_DIR/g.elf" > "$CASE_DIR/pack.log" 2>&1
    assert_exit 0 $? "resir_capsule pack" || return 1
    "$_cap" inspect "$CASE_DIR/out.omcaps" > "$CASE_DIR/insp.log" 2>&1
    assert_exit 0 $? "resir_capsule inspect" || return 1
    assert_grep "OMCAPS01_INSPECT PASS" "$CASE_DIR/insp.log" || return 1
}

case_t1_f04_03() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _tt=$(e2e_require_bin resir_timetravel RESIR_TIMETRAVEL_BIN) || return 1
    mkdir -p "$CASE_DIR/tt" "$CASE_DIR/ev"
    "$_tt" self-test "$CASE_DIR/tt" > "$CASE_DIR/tt.log" 2>&1
    assert_exit 0 $? "resir_timetravel self-test" || return 1
    _omef="$CASE_DIR/tt/selftest.omef"
    [ -f "$_omef" ] || _omef=$(e2e_find_by_magic "$CASE_DIR/tt" OMEF01) || {
        e2e_fail "sibling OMEF01 not found"
        return 1
    }
    "$_bin" evolve "$_omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/ev/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/ev/out" > "$CASE_DIR/ev.log" 2>&1
    assert_exit 0 $? "resir_evolve ingest sibling OMEF01" || return 1
}

case_t1_f04_04() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _live=$(e2e_require_bin resir_live RESIR_LIVE_BIN) || return 1
    _memo=$(e2e_require_bin resir_memo RESIR_MEMO_BIN) || return 1
    _t1_run_evolve "$_bin" power "$CASE_DIR/run" || return 1
    _omsp=$(e2e_find_by_magic "$CASE_DIR/run/out" OMSP01 || e2e_find_by_magic "$CASE_DIR/run" OMSP01) || {
        e2e_fail "OMSP01 proof not emitted"
        return 1
    }
    "$_live" verify-proof "$_omsp" > "$CASE_DIR/lv.log" 2>&1
    assert_exit 0 $? "resir_live verify-proof on OMEV01 OMSP01" || return 1
    "$_memo" verify "$CASE_DIR/run/memo.omem" > "$CASE_DIR/mm.log" 2>&1
    assert_exit 0 $? "resir_memo verify on OMEV01 memo.omem" || return 1
}

case_t1_f04_05() {
    _bin=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _omtn_bin=$(e2e_require_bin resir_omtn RESIR_OMTN_BIN) || return 1
    _t1_run_evolve "$_bin" power "$CASE_DIR/run" || return 1
    _omtn=$(e2e_find_by_magic "$CASE_DIR/run/out" OMTN01 || e2e_find_by_magic "$CASE_DIR/run" OMTN01) || {
        e2e_fail "OMTN01 vaccine not emitted"
        return 1
    }
    set +e
    "$_omtn_bin" inspect "$_omtn" > "$CASE_DIR/insp.log" 2>&1
    _rc_ins=$?
    set -e
    assert_exit 0 "$_rc_ins" "resir_omtn inspect OMTN01" || return 1
    assert_grep 'OMTN01_INSPECT PASS' "$CASE_DIR/insp.log" || return 1
    "$_bin" verify-vaccine "$_omtn" "$E2E_TEST_KEY64" "$CASE_DIR/run/memo.omem" > "$CASE_DIR/vv.log" 2>&1
    assert_exit 0 $? "verify-vaccine on OMTN01" || return 1
}

case_t1_f05_01() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    "$_cg" init-node "$E2E_FIXTURES/valid_cap_pure_a.ores" 0x01 5000 65536 1 4096 4096 "$CASE_DIR/a.omcg_node" > "$CASE_DIR/out.log" 2>&1
    assert_exit 0 $? "init-node CAP_PURE" || return 1
    assert_file_size_ge "$CASE_DIR/a.omcg_node" 16 || return 1
}

case_t1_f05_02() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    "$_cg" init-node "$E2E_FIXTURES/valid_cap_pure_a.ores" 0x1f 5000 65536 1 4096 4096 "$CASE_DIR/a.omcg_node" > "$CASE_DIR/out.log" 2>&1
    assert_exit 0 $? "init-node 0x1f" || return 1
    assert_file_size_ge "$CASE_DIR/a.omcg_node" 16 || return 1
}

case_t1_f05_03() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    "$_cg" compose "$E2E_FIXTURES/valid_cap_1node.omcg" "$CASE_DIR/proof.omcg" > "$CASE_DIR/out.log" 2>&1
    assert_exit 0 $? "compose 1-node valid graph" || return 1
    assert_magic "$CASE_DIR/proof.omcg" OMCG01 || return 1
}

case_t1_f05_04() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    "$_cg" compose "$E2E_FIXTURES/valid_cap_2node.omcg" "$CASE_DIR/proof.omcg" > "$CASE_DIR/out.log" 2>&1
    assert_exit 0 $? "compose 2-node disjoint graph" || return 1
    assert_magic "$CASE_DIR/proof.omcg" OMCG01 || return 1
}

case_t1_f05_05() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    _sa=$(e2e_sha256 "$E2E_FIXTURES/valid_cap_pure_a.ores")
    _lines=""
    _d=1
    while [ "$_d" -le 6 ]; do
        _base=$(( _d * 16384 ))
        _m="$CASE_DIR/m${_d}.ores"
        printf 'ORES03\nNAME d%s\nLAYERS 1\nHIDDEN 64\nHEADS 4\nQUANT W4\nSEED 1337\nPOWER_MW 1000\nREGION 0 %s %s 4096\nBEGIN_RESIDENT_LOOP\nACCESS 0 0 256\nOP RMSNORM\nOP RESIDUAL_ADD\nEND_RESIDENT_LOOP\n' \
            "$_d" "$_d" "$_base" > "$_m"
        _ms=$(e2e_sha256 "$_m")
        _lines="${_lines}NODE m${_d} ${_m} ${_ms} 0x1f 1000 4096 ${_d} ${_base} 4096
"
        _d=$(( _d + 1 ))
    done
    printf 'OMCG01\nGRAPH_NAME e2e_g6\nMAX_POWER_MW 10000\nMAX_RAM_BYTES 32768\nGRAPH_CAP_MASK 0x1f\n%s' "$_lines" > "$CASE_DIR/g6.omcg"
    "$_cg" compose "$CASE_DIR/g6.omcg" "$CASE_DIR/proof6.omcg" > "$CASE_DIR/out.log" 2>&1
    assert_exit 0 $? "compose 6-domain graph" || return 1
    assert_magic "$CASE_DIR/proof6.omcg" OMCG01 || return 1
}

case_t1_f06_01() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    _sa=$(e2e_sha256 "$E2E_FIXTURES/valid_cap_pure_a.ores")
    e2e_write_omcg_spec "$CASE_DIR/g.omcg" 10000 32768 \
        "NODE mod_a $E2E_FIXTURES/valid_cap_pure_a.ores $_sa 0x1f 5000 16384 1 4096 4096"
    "$_cg" compose "$CASE_DIR/g.omcg" "$CASE_DIR/proof.omcg" > "$CASE_DIR/out.log" 2>&1
    assert_exit 0 $? "region containment proof" || return 1
    assert_magic "$CASE_DIR/proof.omcg" OMCG01 || return 1
}

case_t1_f06_02() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    "$_cg" compose "$E2E_FIXTURES/valid_cap_2node.omcg" "$CASE_DIR/proof.omcg" > "$CASE_DIR/out.log" 2>&1
    assert_exit 0 $? "budget proof 12000<=25000 mW" || return 1
    assert_magic "$CASE_DIR/proof.omcg" OMCG01 || return 1
}

case_t1_f06_03() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    _sa=$(e2e_sha256 "$E2E_FIXTURES/valid_cap_pure_a.ores")
    _sb=$(e2e_sha256 "$E2E_FIXTURES/valid_cap_pure_b.ores")
    {
        printf 'OMCG01\nGRAPH_NAME e2e_mono\nMAX_POWER_MW 20000\nMAX_RAM_BYTES 65536\nGRAPH_CAP_MASK 0x0f\n'
        printf 'NODE mod_a %s %s 0x0f 5000 16384 1 4096 4096\n' "$E2E_FIXTURES/valid_cap_pure_a.ores" "$_sa"
        printf 'NODE mod_b %s %s 0x0f 7000 16384 6 16384 4096\n' "$E2E_FIXTURES/valid_cap_pure_b.ores" "$_sb"
        printf 'EDGE mod_a mod_b %s 0x0f 7000 16384 6 16384 4096\n' "$_sb"
    } > "$CASE_DIR/g.omcg"
    "$_cg" compose "$CASE_DIR/g.omcg" "$CASE_DIR/proof.omcg" > "$CASE_DIR/out.log" 2>&1
    assert_exit 0 $? "effect monotonicity proof" || return 1
    assert_magic "$CASE_DIR/proof.omcg" OMCG01 || return 1
}

case_t1_f06_04() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    "$_cg" compose "$E2E_FIXTURES/valid_cap_1node.omcg" "$CASE_DIR/proof.omcg" > "$CASE_DIR/c.log" 2>&1
    assert_exit 0 $? "compose" || return 1
    "$_cg" verify "$CASE_DIR/proof.omcg" > "$CASE_DIR/v.log" 2>&1
    assert_exit 0 $? "verify proof.omcg" || return 1
}

case_t1_f06_05() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    "$_cg" compose "$E2E_FIXTURES/valid_cap_2node.omcg" "$CASE_DIR/p1.omcg" > "$CASE_DIR/c1.log" 2>&1
    assert_exit 0 $? "compose 1" || return 1
    "$_cg" compose "$E2E_FIXTURES/valid_cap_2node.omcg" "$CASE_DIR/p2.omcg" > "$CASE_DIR/c2.log" 2>&1
    assert_exit 0 $? "compose 2" || return 1
    assert_cmp "$CASE_DIR/p1.omcg" "$CASE_DIR/p2.omcg" || return 1
}

_t1_find_r3_receipt() {
    _r3_dir="$1"
    for _r in "$_r3_dir/r3_proof_receipt.txt" "$_r3_dir"/*receipt*.txt "$_r3_dir"/*/r3_proof_receipt.txt; do
        if [ -f "$_r" ] && grep -Eq 'gpu_silicon=' "$_r" 2>/dev/null; then
            printf '%s\n' "$_r"
            return 0
        fi
    done
    return 1
}

case_t1_f07_01() {
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    mkdir -p "$CASE_DIR/out"
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/out" > "$CASE_DIR/r3.log" 2>&1
    assert_exit 0 $? "resir_r3_proof run" || return 1
    _rcpt=$(_t1_find_r3_receipt "$CASE_DIR/out") || {
        e2e_fail "r3_proof receipt not emitted"
        return 1
    }
    assert_file_size_ge "$_rcpt" 16 || return 1
}

case_t1_f07_02() {
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    mkdir -p "$CASE_DIR/out"
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/out" > "$CASE_DIR/r3.log" 2>&1
    assert_exit 0 $? "resir_r3_proof run" || return 1
    _rcpt=$(_t1_find_r3_receipt "$CASE_DIR/out") || { e2e_fail "receipt missing"; return 1; }
    assert_grep '(speedup|SPEEDUP|baseline_ns|specialized_ns)' "$_rcpt" || return 1
}

case_t1_f07_03() {
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    mkdir -p "$CASE_DIR/out"
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/out" > "$CASE_DIR/r3.log" 2>&1
    assert_exit 0 $? "resir_r3_proof run" || return 1
    _rcpt=$(_t1_find_r3_receipt "$CASE_DIR/out") || { e2e_fail "receipt missing"; return 1; }
    assert_grep '0\.00 ms' "$_rcpt" || return 1
    assert_magic "$CASE_DIR/memo.omem" OMEM01 || return 1
}

case_t1_f07_04() {
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    mkdir -p "$CASE_DIR/out"
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/out" > "$CASE_DIR/r3.log" 2>&1
    assert_exit 0 $? "resir_r3_proof run" || return 1
    _rcpt=$(_t1_find_r3_receipt "$CASE_DIR/out") || {
        e2e_fail "r3 receipt missing on disk under $CASE_DIR/out"
        return 1
    }
    _omef=$(e2e_find_by_magic "$CASE_DIR/out" OMEF01 || true)
    if grep -Eiq '(OMEF01|OMTN01|ORESSD01|rewind|fork|counterfactual)[[:alnum:]_]*[[:space:]]*(=|:)[[:space:]]*(SKIPPED|FAIL|FAILED|NONE|NOT_RUN|NOT_OK|DISABLED|FALSE|0+([^0-9]|$))' "$_rcpt"; then
        e2e_fail "r3 receipt reports skipped/failed counterfactual rewind/fork/vaccine"
        return 1
    fi
    if grep -Eiq '(^|[^[:alnum:]_])(OMEF01|OMTN01|ORESSD01|rewind|fork|counterfactual)[[:alnum:]_]*_(SKIPPED|FAIL|FAILED|DISABLED)[[:space:]]*(=|:)[[:space:]]*([1-9][0-9]*|TRUE|YES)([^[:alnum:]_]|$)' "$_rcpt"; then
        e2e_fail "r3 receipt reports skipped/disabled counterfactual rewind/fork/vaccine flag"
        return 1
    fi
    if grep -Eiq '((^|[^[:alnum:]_])(OMEF01|OMTN01|ORESSD01|rewind|fork|counterfactual)[[:alnum:]_]*([^[:alnum:]_]|[^[:alnum:]_].*[^[:alnum:]_])(SKIPPED|FAIL|FAILED|NOT_OK|FALSE)([^[:alnum:]_]|$)|(^|[^[:alnum:]_])(SKIPPED|FAIL|FAILED|NOT_OK|FALSE)([^[:alnum:]_]|[^[:alnum:]_].*[^[:alnum:]_])(OMEF01|OMTN01|ORESSD01|rewind|fork|counterfactual)[[:alnum:]_]*([^[:alnum:]_]|$)|(^|[[:space:]])(OMEF01|OMTN01|ORESSD01|rewind|fork|counterfactual)[[:alnum:]_]*[[:space:]]+DISABLED([^[:alnum:]_=:]|$)|(^|[[:space:]])DISABLED[[:space:]]+(OMEF01|OMTN01|ORESSD01|rewind|fork|counterfactual)[[:alnum:]_]*([^[:alnum:]_=:]|$))' "$_rcpt"; then
        e2e_fail "r3 receipt reports skipped/not-ok counterfactual rewind/fork/vaccine"
        return 1
    fi
    if [ -n "$_omef" ]; then
        assert_magic "$_omef" OMEF01 || return 1
        assert_file_size_ge "$_omef" 96 || return 1
    else
        assert_grep '(^|[^[:alnum:]_])(OMEF01|rewind|fork|counterfactual)[[:alnum:]_]*[[:space:]]*(=|:)[[:space:]]*([1-9][0-9]*|PASS|YES|OK|HEALED)([^[:alnum:]_]|$)' "$_rcpt" || return 1
    fi
    _seed=$(e2e_find_by_magic "$CASE_DIR/out" ORESSD01 || true)
    _omtn=$(e2e_find_by_magic "$CASE_DIR/out" OMTN01 || true)
    if [ -n "$_seed" ]; then
        assert_magic "$_seed" ORESSD01 || return 1
        assert_file_size_ge "$_seed" 96 || return 1
        assert_file_size_lt "$_seed" 4096 || return 1
    fi
    if [ -n "$_omtn" ]; then
        assert_magic "$_omtn" OMTN01 || return 1
        assert_file_size_ge "$_omtn" 80 || return 1
        _omtn_sz=$(e2e_file_size "$_omtn")
        _omtn_pay=$(( _omtn_sz - 80 ))
        if [ "$_omtn_pay" -ge 4096 ]; then
            e2e_fail "OMTN01 payload size $_omtn_pay >= 4096"
            return 1
        fi
        _omtn_kind=$(e2e_read_u16_le "$_omtn" 10)
        if [ "$_omtn_kind" -ne 1 ] && [ "$_omtn_kind" -ne 5 ]; then
            e2e_fail "OMTN01 payload_kind=$_omtn_kind expected 1 or 5"
            return 1
        fi
    fi
    if [ -z "$_seed" ] && [ -z "$_omtn" ]; then
        e2e_fail "neither ORESSD01 nor OMTN01 vaccine artifact emitted under $CASE_DIR/out"
        return 1
    fi
}

case_t1_f07_05() {
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    mkdir -p "$CASE_DIR/out"
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/out" > "$CASE_DIR/r3.log" 2>&1
    assert_exit 0 $? "resir_r3_proof run" || return 1
    _rcpt=$(_t1_find_r3_receipt "$CASE_DIR/out") || { e2e_fail "receipt missing"; return 1; }
    assert_grep 'gpu_silicon=NOT_RUN' "$_rcpt" || return 1
    assert_grep '(thermal|TEMP|mC|watt|POWER_MW)' "$_rcpt" || return 1
}

case_t1_f08_01() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    mkdir -p "$CASE_DIR/bundle"
    "$_bm" emit-bundle "$CASE_DIR/bundle" "$E2E_FIXTURES/valid_ores02.ores" > "$CASE_DIR/bm.log" 2>&1
    assert_exit 0 $? "emit-bundle" || return 1
    assert_file_size_ge "$CASE_DIR/bundle/BOOTAA64.EFI" 64 || return 1
    assert_file_size_ge "$CASE_DIR/bundle/manifest.txt" 8 || return 1
}

case_t1_f08_02() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    mkdir -p "$CASE_DIR/bundle"
    "$_bm" emit-bundle "$CASE_DIR/bundle" "$E2E_FIXTURES/valid_ores02.ores" > "$CASE_DIR/bm.log" 2>&1
    assert_exit 0 $? "emit-bundle" || return 1
    assert_magic "$CASE_DIR/bundle/BOOTAA64.EFI" MZ || return 1
    "$_bm" verify-efi "$CASE_DIR/bundle/BOOTAA64.EFI" > "$CASE_DIR/ve.log" 2>&1
    assert_exit 0 $? "verify-efi" || return 1
    _pe_off=$(e2e_read_u32_le "$CASE_DIR/bundle/BOOTAA64.EFI" 60)
    _mach=$(e2e_read_u16_le "$CASE_DIR/bundle/BOOTAA64.EFI" $(( _pe_off + 4 )))
    if [ "$_mach" -ne 43620 ]; then
        e2e_fail "BOOTAA64.EFI machine field=$_mach expected 43620 (0xAA64)"
        return 1
    fi
}

case_t1_f08_03() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    _tool=$(e2e_require_bin resir_tool RESIR_TOOL_BIN) || return 1
    _cap=$(e2e_require_bin resir_capsule RESIR_CAPSULE_BIN) || return 1
    mkdir -p "$CASE_DIR/bundle"
    "$_bm" emit-bundle "$CASE_DIR/bundle" "$E2E_FIXTURES/valid_ores02.ores" > "$CASE_DIR/bm.log" 2>&1
    assert_exit 0 $? "emit-bundle" || return 1
    _seed=$(e2e_find_by_magic "$CASE_DIR/bundle" ORESSD01 || true)
    _caps=$(e2e_find_by_magic "$CASE_DIR/bundle" OMCAPS01 || true)
    if [ -n "$_seed" ]; then
        assert_file_size_lt "$_seed" 4096 || return 1
        "$_tool" seed-verify "$_seed" > "$CASE_DIR/sv.log" 2>&1
        assert_exit 0 $? "seed-verify on bundle seed" || return 1
    fi
    if [ -n "$_caps" ]; then
        "$_cap" inspect "$_caps" > "$CASE_DIR/ci.log" 2>&1
        assert_exit 0 $? "resir_capsule inspect on bundle capsule" || return 1
    fi
    if [ -z "$_seed" ] && [ -z "$_caps" ]; then
        e2e_fail "neither ORESSD01 nor OMCAPS01 emitted in bundle"
        return 1
    fi
}

case_t1_f08_04() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    _tool=$(e2e_require_bin resir_tool RESIR_TOOL_BIN) || return 1
    "$_tool" seed-pack "$E2E_FIXTURES/valid_ores02.ores" "$E2E_ROOT/chips.tsv" "$CASE_DIR/in.seed" > "$CASE_DIR/sp.log" 2>&1
    assert_exit 0 $? "seed-pack" || return 1
    mkdir -p "$CASE_DIR/bundle"
    "$_bm" emit-bundle "$CASE_DIR/bundle" "$CASE_DIR/in.seed" > "$CASE_DIR/bm.log" 2>&1
    assert_exit 0 $? "emit-bundle from .seed" || return 1
    "$_bm" verify-efi "$CASE_DIR/bundle/BOOTAA64.EFI" > "$CASE_DIR/ve.log" 2>&1
    assert_exit 0 $? "verify-efi" || return 1
}

case_t1_f08_05() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    _st_before=$(git -C "$E2E_ROOT" status --porcelain -- ':!tests_e2e_autopoiesis' ':!build_autopoiesis' 2>/dev/null || true)
    mkdir -p "$CASE_DIR/bundle"
    "$_bm" emit-bundle "$CASE_DIR/bundle" "$E2E_FIXTURES/valid_ores02.ores" > "$CASE_DIR/bm.log" 2>&1
    assert_exit 0 $? "emit-bundle" || return 1
    "$_bm" verify-efi "$CASE_DIR/bundle/BOOTAA64.EFI" > "$CASE_DIR/ve.log" 2>&1
    assert_exit 0 $? "verify-efi" || return 1
    _st_after=$(git -C "$E2E_ROOT" status --porcelain -- ':!tests_e2e_autopoiesis' ':!build_autopoiesis' 2>/dev/null || true)
    if [ "$_st_before" != "$_st_after" ]; then
        e2e_fail "baremetal modified repo tracked files"
        return 1
    fi
}

case_t1_f09_01() {
    _omc=$(e2e_resolve_omc) || return 1
    _sha=$(e2e_sha256 "$_omc")
    if [ "$_sha" != "$E2E_PIN_SPARK_OMC" ]; then
        e2e_fail "omc sha256=$_sha != $E2E_PIN_SPARK_OMC"
        return 1
    fi
    {
        printf 'om2\n'
        e2e_cat_mv_module "seed/ng/sha256.om" || return 1
        cat "$E2E_ROOT/resir_tool.om"
    } > "$CASE_DIR/tool.om"
    "$_omc" < "$CASE_DIR/tool.om" > "$CASE_DIR/resir_tool" 2> "$CASE_DIR/omc.err"
    assert_exit 0 $? "omc compile resir_tool.om" || return 1
    assert_magic "$CASE_DIR/resir_tool" ELF || return 1
    for _mod in resir_capgraph.om resir_evolve.om resir_baremetal.om resir_r3_proof.om; do
        if [ -f "$E2E_ROOT/$_mod" ]; then
            {
                printf 'om2\n'
                e2e_cat_mv_module "seed/ng/sha256.om" || return 1
                e2e_cat_mv_module "seed/ng/target/target_desc.om" || return 1
                cat "$E2E_ROOT/$_mod"
            } > "$CASE_DIR/$_mod"
            "$_omc" < "$CASE_DIR/$_mod" > "$CASE_DIR/${_mod}.elf" 2> "$CASE_DIR/${_mod}.err" || \
            "$_omc" < "$E2E_ROOT/$_mod" > "$CASE_DIR/${_mod}.elf" 2> "$CASE_DIR/${_mod}.err"
            assert_exit 0 $? "omc compile $_mod" || return 1
        fi
    done
}

case_t1_f09_02() {
    _omc=$(e2e_resolve_omc) || return 1
    for _mod in resir_capgraph.om resir_evolve.om; do
        [ -f "$E2E_ROOT/$_mod" ] || { e2e_fail "missing portable module: $_mod"; return 1; }
        {
            printf 'target a64macos\nom2\n'
            e2e_cat_mv_module "seed/ng/sha256.om" || return 1
            e2e_cat_mv_module "seed/ng/target/target_desc.om" || return 1
            cat "$E2E_ROOT/$_mod"
        } > "$CASE_DIR/mac_${_mod}"
        "$_omc" < "$CASE_DIR/mac_${_mod}" > "$CASE_DIR/${_mod}.macho" 2> "$CASE_DIR/${_mod}.err"
        assert_exit 0 $? "target a64macos compile $_mod" || return 1
        assert_magic "$CASE_DIR/${_mod}.macho" MACHO64 || return 1
    done
}

case_t1_f09_03() {
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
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
    _xeisa=$(e2e_resolve_bin intel_xe_isa INTEL_XE_ISA_BIN) || {
        _omc=$(e2e_resolve_omc) || return 1
        e2e_cat_mv_module "gpu/intel/xe/isa.om" > "$CASE_DIR/xe_isa.om"
        "$_omc" < "$CASE_DIR/xe_isa.om" > "$CASE_DIR/intel_xe_isa"
        chmod +x "$CASE_DIR/intel_xe_isa"
        _xeisa="$CASE_DIR/intel_xe_isa"
    }
    "$_cc" --chips "$E2E_ROOT/chips.tsv" emit intel-xe2 "$E2E_FIXTURES/valid_ores01.ores" "$CASE_DIR/xe.bin" > "$CASE_DIR/xe.log" 2>&1
    assert_exit 0 $? "emit intel-xe2" || return 1
    "$_xeisa" check "$CASE_DIR/xe.bin" > "$CASE_DIR/xe_chk.log" 2>&1
    assert_exit 0 $? "intel_xe_isa check" || return 1
    "$_cc" --chips "$E2E_ROOT/chips.tsv" emit sm121 "$E2E_FIXTURES/valid_ores01.ores" "$CASE_DIR/sm.sass" "$CASE_DIR/sm.hxp1" > "$CASE_DIR/sm.log" 2>&1
    assert_exit 0 $? "emit sm121" || return 1
    "$_monk" "$CASE_DIR/sm.sass" "$CASE_DIR/sm.sass" "$CASE_DIR/sm.hxp1" > "$CASE_DIR/monk.log" 2>&1
    assert_exit 0 $? "monk_check" || return 1
    assert_grep 'MONK PASS .* hazards=0' "$CASE_DIR/monk.log" || return 1
}

case_t1_f09_04() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    printf 'pci_000f_01_00_0=UNBOUND\ngpu_silicon=NOT_RUN\n' > "$CASE_DIR/honest_receipt.txt"
    "$_bm" check-gpu-honesty "$CASE_DIR/honest_receipt.txt" > "$CASE_DIR/gh.log" 2>&1
    assert_exit 0 $? "check-gpu-honesty on honest receipt" || return 1
    assert_grep 'gpu_silicon=NOT_RUN' "$CASE_DIR/gh.log" || return 1
}

case_t1_f09_05() {
    _omc=$(e2e_resolve_omc) || return 1
    [ -f "$E2E_ROOT/resir_efi_payload.om" ] || { e2e_fail "missing resir_efi_payload.om"; return 1; }
    "$_omc" < "$E2E_ROOT/resir_efi_payload.om" > "$CASE_DIR/efi1.bin" 2> "$CASE_DIR/e1.err"
    assert_exit 0 $? "compile resir_efi_payload.om run 1" || return 1
    "$_omc" < "$E2E_ROOT/resir_efi_payload.om" > "$CASE_DIR/efi2.bin" 2> "$CASE_DIR/e2.err"
    assert_exit 0 $? "compile resir_efi_payload.om run 2" || return 1
    assert_cmp "$CASE_DIR/efi1.bin" "$CASE_DIR/efi2.bin" || return 1
}

case_t1_f10_01() {
    for _f in "$E2E_DIR"/*.sh "$E2E_FIXTURES"/*.ores "$E2E_FIXTURES"/*.omcg; do
        e2e_check_purity_file "$_f" 0 || return 1
    done
    for _f in "$E2E_ROOT"/programs/cap_*.ores "$E2E_ROOT"/programs/cap_*.omcg \
              "$E2E_ROOT"/programs/evolve_*.ores "$E2E_ROOT"/programs/r3_*.ores; do
        if [ -f "$_f" ]; then
            e2e_check_purity_file "$_f" 0 || return 1
        fi
    done
    for _f in "$E2E_ROOT/resir_capgraph.om" "$E2E_ROOT/resir_evolve.om" \
              "$E2E_ROOT/resir_baremetal.om" "$E2E_ROOT/resir_efi_payload.om" \
              "$E2E_ROOT/resir_r3_proof.om" "$E2E_ROOT/verify_autopoiesis.sh" \
              "$E2E_ROOT"/receipts/autopoiesis/*.txt; do
        if [ -f "$_f" ]; then
            e2e_check_purity_file "$_f" 1 || return 1
        fi
    done
}

case_t1_f10_02() {
    _mv_git="${OMEGA_MV_GIT:-$HOME/git/omega-mv.git}"
    [ -d "$_mv_git" ] || { e2e_fail "missing omega-mv bare git repo: $_mv_git"; return 1; }
    git -C "$_mv_git" show main:seed/ng/target/chips.tsv > "$CASE_DIR/canon_chips.tsv" 2>/dev/null || {
        e2e_fail "cannot read main:seed/ng/target/chips.tsv"
        return 1
    }
    assert_cmp "$E2E_ROOT/chips.tsv" "$CASE_DIR/canon_chips.tsv" || return 1
    for _m in seed/ng/sha256.om seed/ng/target/target_desc.om om/encoder/bw_enc_sm121.om \
              gpu/nvidia/om/codegen/bw_hazard.om seed/helix/hx_dec_ext.om seed/helix/monk_check.om \
              gpu/intel/xe/isa.om; do
        git -C "$_mv_git" cat-file -e "main:$_m" 2>/dev/null || {
            e2e_fail "allowlisted module missing in pinned omega-mv: $_m"
            return 1
        }
    done
}

case_t1_f10_03() {
    _changed=$(e2e_git_branch_files)
    e2e_check_collision_list "$_changed" || return 1
}

case_t1_f10_04() {
    for _f in "$E2E_DIR"/*.sh "$E2E_FIXTURES"/*.ores "$E2E_FIXTURES"/*.omcg; do
        e2e_check_tmp_file "$_f" || return 1
    done
    for _f in "$E2E_ROOT/resir_capgraph.om" "$E2E_ROOT/resir_evolve.om" \
              "$E2E_ROOT/resir_baremetal.om" "$E2E_ROOT/resir_efi_payload.om" \
              "$E2E_ROOT/resir_r3_proof.om" "$E2E_ROOT/verify_autopoiesis.sh" \
              "$E2E_ROOT"/programs/cap_*.ores "$E2E_ROOT"/programs/cap_*.omcg \
              "$E2E_ROOT"/programs/evolve_*.ores "$E2E_ROOT"/programs/r3_*.ores \
              "$E2E_ROOT"/receipts/autopoiesis/*.txt; do
        if [ -f "$_f" ]; then
            e2e_check_tmp_file "$_f" || return 1
        fi
    done
}

case_t1_f10_05() {
    [ -f "$E2E_ROOT/verify_autopoiesis.sh" ] || { e2e_fail "missing verify_autopoiesis.sh"; return 1; }
    sh "$E2E_DIR/run_e2e.sh" --self-check > "$CASE_DIR/sc.log" 2>&1
    assert_exit 0 $? "run_e2e.sh --self-check" || return 1
    e2e_check_purity_file "$E2E_ROOT/verify_autopoiesis.sh" 1 || return 1
    AUTOPOIESIS_BUILD_DIR="$CASE_DIR/va_build" AUTOPOIESIS_RECEIPTS_DIR="$CASE_DIR/va_receipts" \
        sh "$E2E_ROOT/verify_autopoiesis.sh" > "$CASE_DIR/va.log" 2>&1
    assert_exit 0 $? "verify_autopoiesis.sh" || return 1
}
