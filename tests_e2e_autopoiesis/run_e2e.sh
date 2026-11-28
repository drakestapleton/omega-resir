#!/bin/sh
# run_e2e.sh — Opaque-Box 4-Tier E2E Test Runner for omega-resir Autopoiesis

set -eu

E2E_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
export E2E_ROOT

. "$E2E_ROOT/tests_e2e_autopoiesis/lib_e2e.sh"
. "$E2E_ROOT/tests_e2e_autopoiesis/tier1_features.sh"
. "$E2E_ROOT/tests_e2e_autopoiesis/tier2_boundary.sh"
. "$E2E_ROOT/tests_e2e_autopoiesis/tier3_pairwise.sh"
. "$E2E_ROOT/tests_e2e_autopoiesis/tier4_scenarios.sh"
. "$E2E_ROOT/tests_e2e_autopoiesis/tier5_adversarial.sh"

register_tier1
register_tier2
register_tier3
register_tier4
register_tier5

trap 'e2e_case_end; e2e_cleanup_root' EXIT INT TERM

usage() {
    cat << 'EOF'
Usage: sh tests_e2e_autopoiesis/run_e2e.sh [OPTIONS]
  --list           Print all test cases and per-tier counts
  --dry-run        Validate syntax, fixtures, counts, and binary readiness
  --self-check     Run dry-run + purity, dash/scratch hygiene, collision, omc pin & scratch probe
  --tier <1|2|3|4|5> Run only the specified tier
  --case <CASE_ID> Run only the specified case ID
  (no options)     Run all tiers (1, 2, 3, 4, 5)
EOF
}

cmd_list() {
    printf '%s\n' "$E2E_REGISTRY" | awk -F'|' '{
        printf "%s | T%s | %s | %s\n", $1, $2, $3, $5
        t[$2]++
        tot++
    } END {
        printf "Counts: T1=%d T2=%d T3=%d T4=%d T5=%d Total=%d\n", t[1]+0, t[2]+0, t[3]+0, t[4]+0, t[5]+0, tot+0
    }'
}

check_registry_and_fixtures() {
    for _sh in "$E2E_DIR"/*.sh; do
        sh -n "$_sh" || {
            printf 'FAIL syntax check: %s\n' "$_sh" >&2
            return 1
        }
    done
    for _fx in \
        valid_ores01.ores valid_ores02.ores valid_cap_pure_a.ores \
        valid_cap_pure_b.ores valid_cap_boundary_exact.ores \
        bad_cap_oob_1byte.ores bad_cap_dram_load.ores bad_cap_net_send.ores \
        bad_cap_fs_write.ores bad_cap_raw_ptr.ores bad_ores02_bad_dims.ores \
        bad_ores_malformed.ores bad_ores_impossible_phys.ores \
        valid_cap_1node.omcg valid_cap_2node.omcg bad_cap_sem_mismatch.omcg
    do
        if [ ! -f "$E2E_FIXTURES/$_fx" ]; then
            printf 'FAIL missing fixture: %s/%s\n' "$E2E_FIXTURES" "$_fx" >&2
            return 1
        fi
    done
    printf '%s\n' "$E2E_REGISTRY" | awk -F'|' '
    {
        id=$1; tier=$2; feat=$3
        if (seen[id]++) {
            printf "FAIL duplicate case ID: %s\n", id > "/dev/stderr"
            bad=1
        }
        t[tier]++
        tot++
        if (tier == 1 || tier == 2) {
            tf[tier ":" feat]++
        }
    }
    END {
        if (bad) exit 1
        if (t[1]+0 < 50 || t[2]+0 < 50 || t[3]+0 < 10 || t[4]+0 < 5 || t[5]+0 < 29 || tot+0 < 146) {
            printf "FAIL coverage threshold T1=%d T2=%d T3=%d T4=%d T5=%d Total=%d\n", t[1]+0, t[2]+0, t[3]+0, t[4]+0, t[5]+0, tot+0 > "/dev/stderr"
            exit 1
        }
        for (tier = 1; tier <= 2; tier++) {
            for (f = 1; f <= 10; f++) {
                k = tier ":F" f
                if (tf[k]+0 < 5) {
                    printf "FAIL feature coverage %s count=%d (<5)\n", k, tf[k]+0 > "/dev/stderr"
                    exit 1
                }
            }
        }
        printf "DRY_RUN_COUNTS OK T1=%d T2=%d T3=%d T4=%d T5=%d Total=%d\n", t[1]+0, t[2]+0, t[3]+0, t[4]+0, t[5]+0, tot+0
    }'
}

cmd_dry_run() {
    check_registry_and_fixtures || return 1
    printf '=== Binary & Toolchain Readiness ===\n'
    _omc_ready="PENDING"
    for _cand in \
        "${OMC:-}" \
        "$E2E_ROOT/build_autopoiesis/omc-resir-pin" \
        "$E2E_ROOT/build/omc-resir-pin" \
        "$HOME/.local/bin/omc" \
        "$HOME/canon/omega-mv/seed/out/omc"
    do
        if [ -n "$_cand" ] && [ -x "$_cand" ] && [ "$(e2e_sha256 "$_cand")" = "$E2E_PIN_SPARK_OMC" ]; then
            _omc_ready="READY ($_cand)"
            break
        fi
    done
    if [ "$_omc_ready" = "PENDING" ] && [ -d "${OMEGA_MV_GIT:-$HOME/git/omega-mv.git}" ]; then
        if git -C "${OMEGA_MV_GIT:-$HOME/git/omega-mv.git}" cat-file -e main:seed/out/omc 2>/dev/null; then
            _omc_ready="READY (omega-mv.git main:seed/out/omc)"
        fi
    fi
    printf '  %-18s : %s\n' "omc(pin)" "$_omc_ready"
    for _b in \
        resir_capgraph resir_evolve resir_baremetal resir_r3_proof \
        resir_cc resir_tool resir_capsule resir_timer \
        resir_live resir_memo resir_timetravel resir_omtn resir_run_linux \
        monk_check intel_xe_isa
    do
        if _bp=$(e2e_resolve_bin "$_b"); then
            printf '  %-18s : READY (%s)\n' "$_b" "$_bp"
        else
            printf '  %-18s : PENDING\n' "$_b"
        fi
    done
    if [ -f "$E2E_ROOT/verify_autopoiesis.sh" ]; then
        printf '  %-18s : READY (%s)\n' "verify_autopoiesis" "$E2E_ROOT/verify_autopoiesis.sh"
    else
        printf '  %-18s : PENDING\n' "verify_autopoiesis"
    fi
}

check_dash_hygiene_file() {
    _dh_f="$1"
    e2e_check_tmp_file "$_dh_f" || {
        printf 'FAIL scratch hygiene: %s\n' "$E2E_FAIL_REASON" >&2
        return 1
    }
    _dh_b1=$(printf '%s%s[[:space:]]' '\[' '\[')
    _dh_b2=$(printf 'sour%s[[:space:]]' 'ce')
    _dh_b3=$(printf 'echo[[:space:]]+-%s' 'e')
    _dh_b4=$(printf '%s%s<' '<' '<')
    _dh_b5=$(printf 'printf.*\\\\%s' 'x')
    _dh_re="($_dh_b1|^[[:space:]]*$_dh_b2|$_dh_b3|$_dh_b4|$_dh_b5)"
    if grep -En "$_dh_re" "$_dh_f" >/dev/null 2>&1; then
        _dh_hit=$(grep -En "$_dh_re" "$_dh_f" | head -n 1)
        printf 'FAIL dash hygiene in %s: %s\n' "$_dh_f" "$_dh_hit" >&2
        return 1
    fi
    return 0
}

cmd_self_check() {
    cmd_dry_run || return 1
    printf '=== Purity & Dash Hygiene Scan ===\n'
    for _f in "$E2E_DIR"/*.sh "$E2E_FIXTURES"/*.ores "$E2E_FIXTURES"/*.omcg; do
        e2e_check_purity_file "$_f" 0 || {
            printf 'FAIL purity: %s\n' "$E2E_FAIL_REASON" >&2
            return 1
        }
    done
    for _sh in "$E2E_DIR"/*.sh; do
        check_dash_hygiene_file "$_sh" || return 1
    done
    printf 'PURITY_AND_DASH_HYGIENE PASS\n'

    printf '=== Zero-Collision Check ===\n'
    _chg=$(e2e_git_branch_files)
    e2e_check_collision_list "$_chg" || {
        printf 'FAIL collision: %s\n' "$E2E_FAIL_REASON" >&2
        return 1
    }
    printf 'ZERO_COLLISION PASS\n'

    printf '=== Pinned omc & Isolated Scratch Probe ===\n'
    _omc=$(e2e_resolve_omc) || {
        printf 'FAIL omc pin: %s\n' "$E2E_FAIL_REASON" >&2
        return 1
    }
    _omc_sha=$(e2e_sha256 "$_omc")
    if [ "$_omc_sha" != "$E2E_PIN_SPARK_OMC" ]; then
        printf 'FAIL omc sha256 mismatch: %s\n' "$_omc_sha" >&2
        return 1
    fi
    printf 'OMC_PIN PASS sha256=%s\n' "$_omc_sha"

    _probe="$E2E_SCRATCH_BASE/_selfcheck_probe"
    rm -rf "$_probe"
    mkdir -p "$_probe"
    printf 'OMEGA_E2E_PROBE\060\061\n' > "$_probe/a.bin"
    cp "$_probe/a.bin" "$_probe/b.bin"
    cmp -s "$_probe/a.bin" "$_probe/b.bin"
    [ "$(e2e_sha256 "$_probe/a.bin")" = "$(e2e_sha256 "$_probe/b.bin")" ]
    rm -rf "$_probe"
    e2e_cleanup_root
    printf 'SELF_CHECK PASS\n'
}

run_cases() {
    _rc_mode="$1"
    _rc_val="${2:-}"
    _pass=0
    _fail=0
    _tot=0
    for _cid in $E2E_CASE_IDS; do
        _sid=$(e2e_safe_id "$_cid")
        eval "_ctier=\${E2E_TIER_${_sid}}"
        eval "_cfeat=\${E2E_FEAT_${_sid}}"
        eval "_cfunc=\${E2E_FUNC_${_sid}}"
        eval "_cdesc=\${E2E_DESC_${_sid}}"
        case "$_rc_mode" in
            tier) [ "$_ctier" = "$_rc_val" ] || continue ;;
            case) [ "$_cid" = "$_rc_val" ] || continue ;;
            all) ;;
        esac
        _tot=$(( _tot + 1 ))
        e2e_case_begin "$_cid"
        set +e
        ( set -e; "$_cfunc" )
        _res=$?
        set -e
        if [ "$_res" -eq 0 ]; then
            printf '[PASS] %s %s T%s :: %s\n' "$_cid" "$_cfeat" "$_ctier" "$_cdesc"
            _pass=$(( _pass + 1 ))
        else
            E2E_FAIL_REASON=$(cat "$E2E_CASE_DIR/.fail_reason" 2>/dev/null || true)
            printf '[FAIL] %s %s T%s :: %s (%s)\n' "$_cid" "$_cfeat" "$_ctier" "${E2E_FAIL_REASON:-exit $_res}" "$_cdesc"
            _fail=$(( _fail + 1 ))
        fi
        e2e_case_end
    done
    if [ "$_tot" -eq 0 ]; then
        printf 'FAIL no test cases matched filter (%s=%s)\n' "$_rc_mode" "$_rc_val" >&2
        return 2
    fi
    printf 'E2E_SUMMARY pass=%d fail=%d total=%d\n' "$_pass" "$_fail" "$_tot"
    [ "$_fail" -eq 0 ]
}

MODE="all"
ARG=""
while [ "$#" -gt 0 ]; do
    case "$1" in
        --list)
            MODE="list"
            shift
            ;;
        --dry-run)
            MODE="dry-run"
            shift
            ;;
        --self-check)
            MODE="self-check"
            shift
            ;;
        --tier)
            [ "$#" -ge 2 ] || { usage >&2; exit 2; }
            case "$2" in
                1|2|3|4|5) ;;
                *) printf 'FAIL invalid tier: %s\n' "$2" >&2; exit 2 ;;
            esac
            MODE="tier"
            ARG="$2"
            shift 2
            ;;
        --case)
            [ "$#" -ge 2 ] || { usage >&2; exit 2; }
            MODE="case"
            ARG="$2"
            shift 2
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            printf 'FAIL unknown option: %s\n' "$1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

case "$MODE" in
    list) cmd_list ;;
    dry-run) cmd_dry_run ;;
    self-check) cmd_self_check ;;
    tier) run_cases tier "$ARG" ;;
    case) run_cases case "$ARG" ;;
    all) run_cases all "" ;;
esac
