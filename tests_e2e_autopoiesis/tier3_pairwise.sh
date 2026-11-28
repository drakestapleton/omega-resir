#!/bin/sh
# tier3_pairwise.sh — 12 Tier-3 Pairwise Cross-Feature Cases

register_tier3() {
    e2e_reg "T3-PW-01" "3" "F1,F2" "case_t3_pw_01" "Power-drop OMEF01 -> Guarded ORES + 288B OMSP01 + resir_cc check-contract"
    e2e_reg "T3-PW-02" "3" "F1,F2" "case_t3_pw_02" "Packet-trap OMEF01 -> Guarded ORES + OMSP01 + zero-swap loop compliance"
    e2e_reg "T3-PW-03" "3" "F2,F3" "case_t3_pw_03" "Guarded OMSP01 -> OMEM01 PROOF_TAG chain + <4KB ORESSD01 in OMTN01"
    e2e_reg "T3-PW-04" "3" "F3,F4" "case_t3_pw_04" "OMEV01 ORESSD01 vaccine -> resir_tool seed-extract -> resir_cc compile"
    e2e_reg "T3-PW-05" "3" "F5,F6" "case_t3_pw_05" "OMCG01 3-module graph init-node+compose+verify then 1B tamper exit 77"
    e2e_reg "T3-PW-06" "3" "F5,F2" "case_t3_pw_06" "Guarded .ores emitted by OMEV01 admitted by OMCG01 under ZERO_SWAP|NO_NET|NO_FS"
    e2e_reg "T3-PW-07" "3" "F6,F7" "case_t3_pw_07" "OMCG01 budget denial vs valid OMCG01 admission feeding resir_r3_proof"
    e2e_reg "T3-PW-08" "3" "F1,F7" "case_t3_pw_08" "resir_r3_proof counterfactual OMEF01 rewind/fork consumed by resir_evolve"
    e2e_reg "T3-PW-09" "3" "F3,F8" "case_t3_pw_09" "OMEV01 <4KB ORESSD01 vaccine fed directly to resir_baremetal emit-bundle"
    e2e_reg "T3-PW-10" "3" "F8,F9" "case_t3_pw_10" "BOOTAA64.EFI + check-gpu-honesty + target a64macos Mach-O cross-compile"
    e2e_reg "T3-PW-11" "3" "F4,F9" "case_t3_pw_11" "resir_cc sm121+intel-xe2 from guarded .ores -> monk_check + intel_xe_isa"
    e2e_reg "T3-PW-12" "3" "F7,F10" "case_t3_pw_12" "resir_r3_proof artifacts checked for SOVEREIGNTY.md purity, zero tmp, zero collisions"
}

case_t3_pw_01() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    mkdir -p "$CASE_DIR/run"
    "$_ev" synth-fault power "$CASE_DIR/power.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    "$_ev" evolve "$CASE_DIR/power.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/run/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/run/out" > "$CASE_DIR/e.log" 2>&1 || return 1
    _omsp=$(e2e_find_by_magic "$CASE_DIR/run/out" OMSP01 || e2e_find_by_magic "$CASE_DIR/run" OMSP01) || {
        e2e_fail "OMSP01 proof missing"
        return 1
    }
    assert_file_size_eq "$_omsp" 288 || return 1
    _pf=$(e2e_read_u32_le "$_omsp" 28)
    [ "$_pf" -eq 1 ] || { e2e_fail "OMSP01 invalid pf=$_pf"; return 1; }
    e2e_assert_u64_le_zero "$_omsp" 56 || return 1
    _ores=$(e2e_find_by_ext "$CASE_DIR/run/out" ores || e2e_find_by_ext "$CASE_DIR/run" ores) || {
        e2e_fail "guarded .ores missing"
        return 1
    }
    "$_cc" --chips "$E2E_ROOT/chips.tsv" check-contract "$_ores" grace-x925 > "$CASE_DIR/cc.log" 2>&1
    assert_exit 0 $? "resir_cc check-contract" || return 1
}

case_t3_pw_02() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    mkdir -p "$CASE_DIR/run"
    "$_ev" synth-fault packet "$CASE_DIR/packet.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    "$_ev" evolve "$CASE_DIR/packet.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/run/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/run/out" > "$CASE_DIR/e.log" 2>&1 || return 1
    _omsp=$(e2e_find_by_magic "$CASE_DIR/run/out" OMSP01 || e2e_find_by_magic "$CASE_DIR/run" OMSP01) || {
        e2e_fail "OMSP01 missing"
        return 1
    }
    assert_file_size_eq "$_omsp" 288 || return 1
    _ores=$(e2e_find_by_ext "$CASE_DIR/run/out" ores || e2e_find_by_ext "$CASE_DIR/run" ores) || {
        e2e_fail "guarded .ores missing"
        return 1
    }
    "$_cc" --chips "$E2E_ROOT/chips.tsv" check-contract "$_ores" grace-x925 > "$CASE_DIR/cc.log" 2>&1
    assert_exit 0 $? "resir_cc zero-swap check-contract" || return 1
}

case_t3_pw_03() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    mkdir -p "$CASE_DIR/run"
    "$_ev" synth-fault power "$CASE_DIR/power.omef" > "$CASE_DIR/s1.log" 2>&1 || return 1
    "$_ev" evolve "$CASE_DIR/power.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/run/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/run/out1" > "$CASE_DIR/e1.log" 2>&1 || return 1
    _sz1=$(e2e_file_size "$CASE_DIR/run/memo.omem")
    "$_ev" synth-fault packet "$CASE_DIR/packet.omef" > "$CASE_DIR/s2.log" 2>&1 || return 1
    "$_ev" evolve "$CASE_DIR/packet.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/run/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/run/out2" > "$CASE_DIR/e2.log" 2>&1 || return 1
    _sz2=$(e2e_file_size "$CASE_DIR/run/memo.omem")
    if [ "$_sz2" -le "$_sz1" ]; then
        e2e_fail "OMEM01 did not grow across evolve steps ($_sz1 -> $_sz2)"
        return 1
    fi
    _seed=$(e2e_find_by_magic "$CASE_DIR/run/out2" ORESSD01) || {
        e2e_fail "ORESSD01 missing for out2"
        return 1
    }
    assert_file_size_lt "$_seed" 4096 || return 1
    _omtn=$(e2e_find_by_magic "$CASE_DIR/run/out2" OMTN01) || {
        e2e_fail "OMTN01 missing for out2"
        return 1
    }
    "$_ev" verify-vaccine "$_omtn" "$E2E_TEST_KEY64" "$CASE_DIR/run/memo.omem" > "$CASE_DIR/vv.log" 2>&1
    assert_exit 0 $? "verify-vaccine" || return 1
}

case_t3_pw_04() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _tool=$(e2e_require_bin resir_tool RESIR_TOOL_BIN) || return 1
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    _omc=$(e2e_resolve_omc) || return 1
    mkdir -p "$CASE_DIR/run"
    "$_ev" synth-fault power "$CASE_DIR/power.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    "$_ev" evolve "$CASE_DIR/power.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/run/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/run/out" > "$CASE_DIR/e.log" 2>&1 || return 1
    _seed=$(e2e_find_by_magic "$CASE_DIR/run/out" ORESSD01 || e2e_find_by_magic "$CASE_DIR/run" ORESSD01) || {
        e2e_fail "ORESSD01 vaccine missing"
        return 1
    }
    "$_tool" seed-extract "$_seed" "$CASE_DIR/ext.ores" "$CASE_DIR/ext.chips" > "$CASE_DIR/se.log" 2>&1 || return 1
    "$_cc" --chips "$E2E_ROOT/chips.tsv" emit grace-x925 "$CASE_DIR/ext.ores" "$CASE_DIR/ext.om" > "$CASE_DIR/cc.log" 2>&1 || return 1
    "$_omc" < "$CASE_DIR/ext.om" > "$CASE_DIR/ext.elf" 2> "$CASE_DIR/omc.err"
    assert_exit 0 $? "compile extracted guarded .ores" || return 1
    assert_magic "$CASE_DIR/ext.elf" ELF || return 1
}

case_t3_pw_05() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    cp "$E2E_FIXTURES/valid_cap_pure_a.ores" "$CASE_DIR/m1.ores"
    cp "$E2E_FIXTURES/valid_cap_pure_b.ores" "$CASE_DIR/m2.ores"
    sed 's/REGION 0 1 4096 4096/REGION 0 3 32768 4096/' \
        "$E2E_FIXTURES/valid_cap_boundary_exact.ores" > "$CASE_DIR/m3.ores"
    "$_cg" init-node "$CASE_DIR/m1.ores" 0x1f 5000 16384 1 4096 4096 "$CASE_DIR/n1.node" > "$CASE_DIR/i1.log" 2>&1 || return 1
    "$_cg" init-node "$CASE_DIR/m2.ores" 0x1f 7000 16384 6 16384 4096 "$CASE_DIR/n2.node" > "$CASE_DIR/i2.log" 2>&1 || return 1
    "$_cg" init-node "$CASE_DIR/m3.ores" 0x1f 4000 8192 3 32768 4096 "$CASE_DIR/n3.node" > "$CASE_DIR/i3.log" 2>&1 || return 1
    _s1=$(e2e_sha256 "$CASE_DIR/m1.ores")
    _s2=$(e2e_sha256 "$CASE_DIR/m2.ores")
    _s3=$(e2e_sha256 "$CASE_DIR/m3.ores")
    e2e_write_omcg_spec "$CASE_DIR/g3.omcg" 20000 65536 \
        "NODE m1 $CASE_DIR/m1.ores $_s1 0x1f 5000 16384 1 4096 4096" \
        "NODE m2 $CASE_DIR/m2.ores $_s2 0x1f 7000 16384 6 16384 4096" \
        "NODE m3 $CASE_DIR/m3.ores $_s3 0x1f 4000 8192 3 32768 4096" \
        "EDGE m1 m2 $_s2 0x1f 7000 16384 6 16384 4096" \
        "EDGE m2 m3 $_s3 0x1f 4000 8192 3 32768 4096"
    "$_cg" compose "$CASE_DIR/g3.omcg" "$CASE_DIR/p3.omcg" > "$CASE_DIR/c.log" 2>&1
    assert_exit 0 $? "compose 3-node graph" || return 1
    "$_cg" verify "$CASE_DIR/p3.omcg" > "$CASE_DIR/v.log" 2>&1
    assert_exit 0 $? "verify 3-node proof" || return 1
    printf ' ' >> "$CASE_DIR/m3.ores"
    set +e
    "$_cg" compose "$CASE_DIR/g3.omcg" "$CASE_DIR/p3_bad.omcg" > "$CASE_DIR/cb.log" 2>&1
    _rc=$?
    set -e
    assert_exit 77 "$_rc" "1-byte mutation triggers exit 77" || return 1
}

case_t3_pw_06() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    mkdir -p "$CASE_DIR/run"
    "$_ev" synth-fault power "$CASE_DIR/power.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    "$_ev" evolve "$CASE_DIR/power.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/run/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/run/out" > "$CASE_DIR/e.log" 2>&1 || return 1
    _ores=$(e2e_find_by_ext "$CASE_DIR/run/out" ores || e2e_find_by_ext "$CASE_DIR/run" ores) || {
        e2e_fail "guarded .ores missing"
        return 1
    }
    _sha=$(e2e_sha256 "$_ores")
    "$_cg" init-node "$_ores" 0x0e 20000 65536 1 4096 4096 "$CASE_DIR/g.node" > "$CASE_DIR/i.log" 2>&1 || return 1
    {
        printf 'OMCG01\nGRAPH_NAME e2e_pw06\nMAX_POWER_MW 25000\nMAX_RAM_BYTES 131072\nGRAPH_CAP_MASK 0x0e\n'
        printf 'NODE guarded %s %s 0x0e 20000 65536 1 4096 4096\n' "$_ores" "$_sha"
    } > "$CASE_DIR/g.omcg"
    "$_cg" compose "$CASE_DIR/g.omcg" "$CASE_DIR/g.proof" > "$CASE_DIR/c.log" 2>&1
    assert_exit 0 $? "OMCG01 admits guarded .ores" || return 1
}

case_t3_pw_07() {
    _cg=$(e2e_require_bin resir_capgraph RESIR_CAPGRAPH_BIN) || return 1
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    _sa=$(e2e_sha256 "$E2E_FIXTURES/valid_cap_pure_a.ores")
    e2e_write_omcg_spec "$CASE_DIR/deny.omcg" 100 32768 \
        "NODE mod_a $E2E_FIXTURES/valid_cap_pure_a.ores $_sa 0x1f 5000 16384 1 4096 4096"
    set +e
    "$_cg" compose "$CASE_DIR/deny.omcg" "$CASE_DIR/deny.proof" > "$CASE_DIR/d.log" 2>&1
    _rc=$?
    set -e
    assert_exit_range 71 79 "$_rc" "OMCG01 budget denial" || return 1
    "$_cg" compose "$E2E_FIXTURES/valid_cap_1node.omcg" "$CASE_DIR/ok.proof" > "$CASE_DIR/ok.log" 2>&1 || return 1
    mkdir -p "$CASE_DIR/r3_out"
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/r3_out" > "$CASE_DIR/r3.log" 2>&1
    assert_exit 0 $? "resir_r3_proof after valid OMCG01 admission" || return 1
}

case_t3_pw_08() {
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    mkdir -p "$CASE_DIR/r3_out" "$CASE_DIR/ev_out"
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/r3_out" > "$CASE_DIR/r3.log" 2>&1 || return 1
    _omef=$(e2e_find_by_magic "$CASE_DIR/r3_out" OMEF01) || {
        e2e_fail "resir_r3_proof did not emit OMEF01 artifact in $CASE_DIR/r3_out"
        return 1
    }
    assert_magic "$_omef" OMEF01 || return 1
    "$_ev" evolve "$_omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/ev_memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/ev_out/res" > "$CASE_DIR/ev.log" 2>&1
    assert_exit 0 $? "resir_evolve on r3_proof OMEF01" || return 1
}

case_t3_pw_09() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    _cap=$(e2e_require_bin resir_capsule RESIR_CAPSULE_BIN) || return 1
    mkdir -p "$CASE_DIR/run" "$CASE_DIR/bundle"
    "$_ev" synth-fault power "$CASE_DIR/power.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    "$_ev" evolve "$CASE_DIR/power.omef" "$E2E_FIXTURES/valid_ores02.ores" \
        "$CASE_DIR/run/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/run/out" > "$CASE_DIR/e.log" 2>&1 || return 1
    _seed=$(e2e_find_by_magic "$CASE_DIR/run/out" ORESSD01 || e2e_find_by_magic "$CASE_DIR/run" ORESSD01) || {
        e2e_fail "ORESSD01 vaccine missing"
        return 1
    }
    assert_file_size_lt "$_seed" 4096 || return 1
    "$_bm" emit-bundle "$CASE_DIR/bundle" "$_seed" > "$CASE_DIR/bm.log" 2>&1
    assert_exit 0 $? "emit-bundle from OMEV01 vaccine" || return 1
    "$_bm" verify-efi "$CASE_DIR/bundle/BOOTAA64.EFI" > "$CASE_DIR/ve.log" 2>&1
    assert_exit 0 $? "verify-efi" || return 1
    _caps=$(e2e_find_by_magic "$CASE_DIR/bundle" OMCAPS01 || true)
    if [ -n "$_caps" ]; then
        "$_cap" inspect "$_caps" > "$CASE_DIR/ci.log" 2>&1
        assert_exit 0 $? "resir_capsule inspect" || return 1
    fi
}

case_t3_pw_10() {
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    _omc=$(e2e_resolve_omc) || return 1
    mkdir -p "$CASE_DIR/bundle"
    "$_bm" emit-bundle "$CASE_DIR/bundle" "$E2E_FIXTURES/valid_ores02.ores" > "$CASE_DIR/bm.log" 2>&1 || return 1
    "$_bm" verify-efi "$CASE_DIR/bundle/BOOTAA64.EFI" > "$CASE_DIR/ve.log" 2>&1 || return 1
    printf 'pci_000f_01_00_0=UNBOUND\ngpu_silicon=NOT_RUN\n' > "$CASE_DIR/honest.txt"
    "$_bm" check-gpu-honesty "$CASE_DIR/honest.txt" > "$CASE_DIR/gh.log" 2>&1 || return 1
    for _mod in resir_capgraph.om resir_evolve.om; do
        [ -f "$E2E_ROOT/$_mod" ] || { e2e_fail "missing portable $_mod"; return 1; }
        {
            printf 'target a64macos\nom2\n'
            e2e_cat_mv_module "seed/ng/sha256.om" || return 1
            e2e_cat_mv_module "seed/ng/target/target_desc.om" || return 1
            cat "$E2E_ROOT/$_mod"
        } > "$CASE_DIR/mac_${_mod}"
        "$_omc" < "$CASE_DIR/mac_${_mod}" > "$CASE_DIR/${_mod}.macho" 2> "$CASE_DIR/${_mod}.err" || return 1
        assert_magic "$CASE_DIR/${_mod}.macho" MACHO64 || return 1
    done
}

case_t3_pw_11() {
    _ev=$(e2e_require_bin resir_evolve RESIR_EVOLVE_BIN) || return 1
    _cc=$(e2e_require_bin resir_cc RESIR_CC_BIN) || return 1
    _bm=$(e2e_require_bin resir_baremetal RESIR_BAREMETAL_BIN) || return 1
    _monk=$(e2e_require_bin monk_check MONK_CHECK_BIN) || return 1
    _xeisa=$(e2e_require_bin intel_xe_isa INTEL_XE_ISA_BIN) || return 1
    mkdir -p "$CASE_DIR/run"
    "$_ev" synth-fault power "$CASE_DIR/power.omef" > "$CASE_DIR/s.log" 2>&1 || return 1
    "$_ev" evolve "$CASE_DIR/power.omef" "$E2E_FIXTURES/valid_ores01.ores" \
        "$CASE_DIR/run/memo.omem" "$E2E_TEST_KEY64" "$CASE_DIR/run/out" > "$CASE_DIR/e.log" 2>&1 || return 1
    _ores=$(e2e_find_by_ext "$CASE_DIR/run/out" ores || e2e_find_by_ext "$CASE_DIR/run" ores) || {
        e2e_fail "resir_evolve did not emit guarded .ores artifact"
        return 1
    }
    "$_cc" --chips "$E2E_ROOT/chips.tsv" emit intel-xe2 "$_ores" "$CASE_DIR/xe.bin" > "$CASE_DIR/xe.log" 2>&1 || return 1
    "$_xeisa" check "$CASE_DIR/xe.bin" > "$CASE_DIR/xe_c.log" 2>&1 || return 1
    "$_cc" --chips "$E2E_ROOT/chips.tsv" emit sm121 "$_ores" "$CASE_DIR/sm.sass" "$CASE_DIR/sm.hxp1" > "$CASE_DIR/sm.log" 2>&1 || return 1
    "$_monk" "$CASE_DIR/sm.sass" "$CASE_DIR/sm.sass" "$CASE_DIR/sm.hxp1" > "$CASE_DIR/mk.log" 2>&1 || return 1
    assert_grep 'MONK PASS .* hazards=0' "$CASE_DIR/mk.log" || return 1
    printf 'gpu_silicon=NOT_RUN\n' > "$CASE_DIR/gh.txt"
    "$_bm" check-gpu-honesty "$CASE_DIR/gh.txt" > "$CASE_DIR/gh.log" 2>&1 || return 1
}

case_t3_pw_12() {
    _r3=$(e2e_require_bin resir_r3_proof RESIR_R3_PROOF_BIN) || return 1
    mkdir -p "$CASE_DIR/out"
    "$_r3" run "$CASE_DIR/memo.omem" "$CASE_DIR/out" > "$CASE_DIR/r3.log" 2>&1 || return 1
    for _f in "$CASE_DIR/out"/*; do
        [ -f "$_f" ] || continue
        case "$_f" in
            *.txt|*.ores|*.omcg|*.log)
                e2e_check_purity_file "$_f" 1 || return 1
                e2e_check_tmp_file "$_f" || return 1
                ;;
        esac
    done
    _changed=$(e2e_git_branch_files)
    e2e_check_collision_list "$_changed" || return 1
}
