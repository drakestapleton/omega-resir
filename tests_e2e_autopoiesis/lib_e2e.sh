#!/bin/sh
# lib_e2e.sh — POSIX /bin/sh (dash-safe) helpers for tests_e2e_autopoiesis

E2E_PIN_SPARK_OMC="85b84c6de85083e4d9d2368015c1ddcab3d863aada922be0e63d774dddf23134"
E2E_PIN_MAC_OMC="68a590c37dfb1ec37a183f0032e02db1570db299266f574f65556edfc70feb9c"
E2E_TEST_KEY64="0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"

if [ -z "${E2E_ROOT:-}" ]; then
    E2E_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
fi
E2E_DIR="$E2E_ROOT/tests_e2e_autopoiesis"
E2E_FIXTURES="$E2E_DIR/fixtures"
E2E_SCRATCH_BASE="$E2E_ROOT/build_autopoiesis/e2e"
E2E_TOOLS_DIR="$E2E_SCRATCH_BASE/.tools"
E2E_REGISTRY=""
E2E_CASE_IDS=""
E2E_FAIL_REASON=""
E2E_CASE_DIR=""

if [ -z "${E2E_HAD_BUILD_AUTO:-}" ]; then
    if [ -d "$E2E_ROOT/build_autopoiesis" ]; then
        E2E_HAD_BUILD_AUTO=1
    else
        E2E_HAD_BUILD_AUTO=0
    fi
fi

e2e_safe_id() {
    printf '%s' "$1" | tr '-' '_'
}

e2e_reg() {
    _er_id="$1"
    _er_tier="$2"
    _er_feat="$3"
    _er_fn="$4"
    _er_desc="$5"
    _er_sid=$(e2e_safe_id "$_er_id")
    E2E_CASE_IDS="${E2E_CASE_IDS} ${_er_id}"
    if [ -z "$E2E_REGISTRY" ]; then
        E2E_REGISTRY="${_er_id}|${_er_tier}|${_er_feat}|${_er_fn}|${_er_desc}"
    else
        E2E_REGISTRY="${E2E_REGISTRY}
${_er_id}|${_er_tier}|${_er_feat}|${_er_fn}|${_er_desc}"
    fi
    eval "E2E_TIER_${_er_sid}=\"\${_er_tier}\""
    eval "E2E_FEAT_${_er_sid}=\"\${_er_feat}\""
    eval "E2E_FUNC_${_er_sid}=\"\${_er_fn}\""
    eval "E2E_DESC_${_er_sid}=\"\${_er_desc}\""
}

e2e_fail() {
    E2E_FAIL_REASON="$*"
    if [ -n "${E2E_CASE_DIR:-}" ] && [ -d "${E2E_CASE_DIR:-}" ]; then
        printf '%s\n' "$E2E_FAIL_REASON" > "$E2E_CASE_DIR/.fail_reason"
    fi
    return 1
}

e2e_case_begin() {
    _cb_id="$1"
    E2E_FAIL_REASON=""
    E2E_CASE_DIR="$E2E_SCRATCH_BASE/$_cb_id"
    CASE_DIR="$E2E_CASE_DIR"
    rm -rf "$E2E_CASE_DIR"
    mkdir -p "$E2E_CASE_DIR"
}

e2e_case_end() {
    if [ "${E2E_KEEP_SCRATCH:-0}" != "1" ] && [ -n "${E2E_CASE_DIR:-}" ]; then
        rm -rf "$E2E_CASE_DIR"
    fi
    E2E_CASE_DIR=""
    CASE_DIR=""
    if [ "${E2E_KEEP_SCRATCH:-0}" != "1" ]; then
        rmdir "$E2E_SCRATCH_BASE" 2>/dev/null || true
        if [ "${E2E_HAD_BUILD_AUTO:-0}" = "0" ]; then
            rmdir "$E2E_ROOT/build_autopoiesis" 2>/dev/null || true
        fi
    fi
}

e2e_cleanup_root() {
    if [ "${E2E_KEEP_SCRATCH:-0}" != "1" ]; then
        rm -rf "$E2E_TOOLS_DIR"
        rm -rf "$E2E_SCRATCH_BASE/_selfcheck_probe"
        rmdir "$E2E_SCRATCH_BASE" 2>/dev/null || true
        if [ "${E2E_HAD_BUILD_AUTO:-0}" = "0" ]; then
            rmdir "$E2E_ROOT/build_autopoiesis" 2>/dev/null || true
        fi
    fi
}

e2e_sha256() {
    sha256sum "$1" | awk '{print $1}'
}

e2e_file_size() {
    wc -c < "$1" | tr -d ' \n'
}

e2e_resolve_omc() {
    if [ -n "${OMC:-}" ] && [ -x "${OMC:-}" ]; then
        if [ "$(e2e_sha256 "$OMC")" = "$E2E_PIN_SPARK_OMC" ]; then
            printf '%s\n' "$OMC"
            return 0
        fi
    fi
    for _cand in \
        "$E2E_ROOT/build_autopoiesis/omc-resir-pin" \
        "$E2E_ROOT/build/omc-resir-pin" \
        "$E2E_TOOLS_DIR/omc-resir-pin" \
        "$HOME/.local/bin/omc" \
        "$HOME/canon/omega-mv/seed/out/omc"
    do
        if [ -x "$_cand" ]; then
            if [ "$(e2e_sha256 "$_cand")" = "$E2E_PIN_SPARK_OMC" ]; then
                printf '%s\n' "$_cand"
                return 0
            fi
        fi
    done
    if command -v git >/dev/null 2>&1 && git -C "$E2E_ROOT" rev-parse --git-dir >/dev/null 2>&1; then
        _wt_list=$(git -C "$E2E_ROOT" worktree list --porcelain 2>/dev/null | sed -n 's/^worktree //p')
        for _wt in $_wt_list; do
            for _sub in "build/omc-resir-pin" "build_autopoiesis/omc-resir-pin"; do
                if [ -x "$_wt/$_sub" ]; then
                    if [ "$(e2e_sha256 "$_wt/$_sub")" = "$E2E_PIN_SPARK_OMC" ]; then
                        printf '%s\n' "$_wt/$_sub"
                        return 0
                    fi
                fi
            done
        done
    fi
    _mv_git="${OMEGA_MV_GIT:-$HOME/git/omega-mv.git}"
    if [ -d "$_mv_git" ]; then
        mkdir -p "$E2E_TOOLS_DIR"
        if git -C "$_mv_git" show main:seed/out/omc > "$E2E_TOOLS_DIR/omc-resir-pin.tmp" 2>/dev/null; then
            chmod +x "$E2E_TOOLS_DIR/omc-resir-pin.tmp"
            if [ "$(e2e_sha256 "$E2E_TOOLS_DIR/omc-resir-pin.tmp")" = "$E2E_PIN_SPARK_OMC" ]; then
                mv -f "$E2E_TOOLS_DIR/omc-resir-pin.tmp" "$E2E_TOOLS_DIR/omc-resir-pin"
                printf '%s\n' "$E2E_TOOLS_DIR/omc-resir-pin"
                return 0
            fi
            rm -f "$E2E_TOOLS_DIR/omc-resir-pin.tmp"
        fi
    fi
    e2e_fail "pinned omc ($E2E_PIN_SPARK_OMC) not found"
    return 1
}

e2e_cat_mv_module() {
    _rel="$1"
    _mv_git="${OMEGA_MV_GIT:-$HOME/git/omega-mv.git}"
    if [ -d "$_mv_git" ] && git -C "$_mv_git" cat-file -e "main:$_rel" 2>/dev/null; then
        git -C "$_mv_git" show "main:$_rel"
        return 0
    fi
    _canon="${OMEGA_MV_CANON:-$HOME/canon/omega-mv}"
    if [ -f "$_canon/$_rel" ]; then
        cat "$_canon/$_rel"
        return 0
    fi
    e2e_fail "allowlisted omega-mv module missing: $_rel"
    return 1
}

e2e_cat_sib_module() {
    _cs_rel="$1"
    if command -v git >/dev/null 2>&1 && git -C "$E2E_ROOT" rev-parse --git-dir >/dev/null 2>&1; then
        if git -C "$E2E_ROOT" cat-file -e "main:$_cs_rel" 2>/dev/null; then
            git -C "$E2E_ROOT" show "main:$_cs_rel"
            return 0
        fi
        _cs_wt_list=$(git -C "$E2E_ROOT" worktree list --porcelain 2>/dev/null | sed -n 's/^worktree //p')
        for _cs_wt in $_cs_wt_list; do
            case "$_cs_wt" in
                */swarm-*)
                    if [ -f "$_cs_wt/$_cs_rel" ]; then
                        cat "$_cs_wt/$_cs_rel"
                        return 0
                    fi
                    ;;
            esac
        done
    fi
    if [ -f "$E2E_ROOT/$_cs_rel" ]; then
        cat "$E2E_ROOT/$_cs_rel"
        return 0
    fi
    return 1
}

e2e_compile_own_bin() {
    _co_name="$1"
    _co_src="$E2E_ROOT/${_co_name}.om"
    [ -f "$_co_src" ] || return 1
    _co_omc=$(e2e_resolve_omc) || return 1
    mkdir -p "$E2E_TOOLS_DIR"
    _co_comb="$E2E_TOOLS_DIR/.${_co_name}.src.$$"
    _co_tmp="$E2E_TOOLS_DIR/${_co_name}.tmp.$$"
    if ! {
        printf 'om2\n'
        e2e_cat_mv_module "seed/ng/sha256.om" || exit 1
        e2e_cat_mv_module "seed/ng/target/target_desc.om" || exit 1
        cat "$_co_src"
    } > "$_co_comb"; then
        rm -f "$_co_comb"
        return 1
    fi
    if "$_co_omc" < "$_co_comb" > "$_co_tmp" 2>/dev/null; then
        chmod +x "$_co_tmp"
        mv -f "$_co_tmp" "$E2E_TOOLS_DIR/$_co_name"
        rm -f "$_co_comb"
        printf '%s\n' "$E2E_TOOLS_DIR/$_co_name"
        return 0
    fi
    rm -f "$_co_comb" "$_co_tmp"
    return 1
}

e2e_compile_sib_bin() {
    _cb_name="$1"
    _cb_omc=$(e2e_resolve_omc) || return 1
    mkdir -p "$E2E_TOOLS_DIR"
    _cb_comb="$E2E_TOOLS_DIR/.${_cb_name}.src.$$"
    _cb_tmp="$E2E_TOOLS_DIR/${_cb_name}.tmp.$$"
    _cb_ok=1
    case "$_cb_name" in
        resir_cc|resir_cc_core)
            {
                printf 'om2\n'
                e2e_cat_mv_module "seed/ng/sha256.om" || exit 1
                e2e_cat_mv_module "seed/ng/target/target_desc.om" || exit 1
                e2e_cat_mv_module "om/encoder/bw_enc_sm121.om" || exit 1
                e2e_cat_sib_module "resir_cc.om" || exit 1
                e2e_cat_sib_module "resir_ores3.om" || exit 1
                e2e_cat_sib_module "resir_rv64.om" || exit 1
                e2e_cat_sib_module "resir_xe.om" || exit 1
                e2e_cat_sib_module "resir_sm121.om" || exit 1
            } > "$_cb_comb" || _cb_ok=0
            ;;
        resir_tool|resir_capsule|resir_live|resir_memo|resir_timetravel|resir_omtn|resir_run_linux)
            {
                printf 'om2\n'
                e2e_cat_mv_module "seed/ng/sha256.om" || exit 1
                e2e_cat_sib_module "${_cb_name}.om" || exit 1
            } > "$_cb_comb" || _cb_ok=0
            ;;
        resir_timer)
            {
                printf 'om2\n'
                e2e_cat_sib_module "resir_timer.om" || exit 1
            } > "$_cb_comb" || _cb_ok=0
            ;;
        monk_check)
            {
                printf 'om2\n'
                e2e_cat_mv_module "seed/ng/sha256.om" || exit 1
                e2e_cat_mv_module "gpu/nvidia/om/codegen/bw_hazard.om" || exit 1
                e2e_cat_mv_module "seed/helix/hx_dec_ext.om" || exit 1
                e2e_cat_mv_module "seed/helix/monk_check.om" || exit 1
            } > "$_cb_comb" || _cb_ok=0
            ;;
        intel_xe_isa)
            e2e_cat_mv_module "gpu/intel/xe/isa.om" > "$_cb_comb" || _cb_ok=0
            ;;
        *)
            _cb_ok=0
            ;;
    esac
    if [ "$_cb_ok" -eq 1 ] && "$_cb_omc" < "$_cb_comb" > "$_cb_tmp" 2>/dev/null; then
        chmod +x "$_cb_tmp"
        mv -f "$_cb_tmp" "$E2E_TOOLS_DIR/$_cb_name"
        rm -f "$_cb_comb"
        printf '%s\n' "$E2E_TOOLS_DIR/$_cb_name"
        return 0
    fi
    rm -f "$_cb_comb" "$_cb_tmp"
    return 1
}

e2e_resolve_bin() {
    _name="$1"
    _env_var="${2:-}"
    if [ -n "$_env_var" ]; then
        eval "_ev=\${${_env_var}:-}"
        if [ -n "$_ev" ] && [ -x "$_ev" ]; then
            printf '%s\n' "$_ev"
            return 0
        fi
    fi
    case "$_name" in
        resir_capgraph|resir_evolve|resir_baremetal|resir_r3_proof)
            for _cand in \
                "$E2E_TOOLS_DIR/$_name" \
                "$E2E_ROOT/build_autopoiesis/$_name" \
                "$E2E_ROOT/build_autopoiesis/bin/$_name" \
                "$E2E_ROOT/build_autopoiesis/m1/$_name" \
                "$E2E_ROOT/build_autopoiesis/m1/bin/$_name" \
                "$E2E_ROOT/build_autopoiesis/m2/$_name" \
                "$E2E_ROOT/build_autopoiesis/m2/bin/$_name" \
                "$E2E_ROOT/build_autopoiesis/m3/$_name" \
                "$E2E_ROOT/build_autopoiesis/m3/bin/$_name" \
                "$E2E_ROOT/build_autopoiesis/m4/$_name" \
                "$E2E_ROOT/build_autopoiesis/m4/bin/$_name"
            do
                if [ -x "$_cand" ]; then
                    printf '%s\n' "$_cand"
                    return 0
                fi
            done
            e2e_compile_own_bin "$_name" && return 0
            return 1
            ;;
    esac
    for _cand in \
        "$E2E_TOOLS_DIR/$_name" \
        "$E2E_ROOT/build_autopoiesis/$_name" \
        "$E2E_ROOT/build_autopoiesis/bin/$_name" \
        "$E2E_ROOT/build_autopoiesis/m4/sib/$_name" \
        "$E2E_ROOT/build_autopoiesis/m4/bin/$_name" \
        "$E2E_ROOT/build_autopoiesis/m1/$_name" \
        "$E2E_ROOT/build_autopoiesis/m1/bin/$_name" \
        "$E2E_ROOT/build_autopoiesis/m2/$_name" \
        "$E2E_ROOT/build_autopoiesis/m2/bin/$_name" \
        "$E2E_ROOT/build_autopoiesis/m3/$_name" \
        "$E2E_ROOT/build_autopoiesis/m3/bin/$_name" \
        "$E2E_ROOT/build_autopoiesis/m4/$_name"
    do
        if [ -x "$_cand" ]; then
            printf '%s\n' "$_cand"
            return 0
        fi
    done
    if e2e_compile_sib_bin "$_name"; then
        return 0
    fi
    for _cand in "$E2E_ROOT/bin/$_name" "$E2E_ROOT/build/$_name"; do
        if [ -x "$_cand" ]; then
            printf '%s\n' "$_cand"
            return 0
        fi
    done
    if command -v git >/dev/null 2>&1 && git -C "$E2E_ROOT" rev-parse --git-dir >/dev/null 2>&1; then
        _wt_list=$(git -C "$E2E_ROOT" worktree list --porcelain 2>/dev/null | sed -n 's/^worktree //p')
        for _wt in $_wt_list; do
            case "$_wt" in
                */swarm-*)
                    for _sub in \
                        "bin/$_name" "build/$_name" \
                        "build_autopoiesis/$_name" "build_autopoiesis/bin/$_name" \
                        "build_autopoiesis/m4/sib/$_name" "build_autopoiesis/m4/bin/$_name"
                    do
                        if [ -x "$_wt/$_sub" ]; then
                            printf '%s\n' "$_wt/$_sub"
                            return 0
                        fi
                    done
                    ;;
            esac
        done
    fi
    if [ -x "$HOME/work/omega-resir/bin/$_name" ]; then
        printf '%s\n' "$HOME/work/omega-resir/bin/$_name"
        return 0
    fi
    return 1
}

e2e_require_bin() {
    _rb_name="$1"
    _rb_env="${2:-}"
    _rb_path=$(e2e_resolve_bin "$_rb_name" "$_rb_env") || {
        e2e_fail "required binary missing: $_rb_name"
        return 1
    }
    printf '%s\n' "$_rb_path"
}

e2e_read_u16_le() {
    od -An -tu1 -j "$2" -N 2 -v "$1" | awk '{printf "%.0f\n", $1 + $2*256}'
}

e2e_read_u32_le() {
    od -An -tu1 -j "$2" -N 4 -v "$1" | awk '{printf "%.0f\n", $1 + $2*256 + $3*65536 + $4*16777216}'
}

e2e_read_u64_le() {
    od -An -tu1 -j "$2" -N 8 -v "$1" | awk '{printf "%.0f\n", $1 + $2*256 + $3*65536 + $4*16777216 + $5*4294967296 + $6*1099511627776 + $7*281474976710656 + $8*72057594037927936}'
}

e2e_assert_u64_le_zero() {
    _az_file="$1"
    _az_off="$2"
    [ -f "$_az_file" ] || { e2e_fail "missing file for u64 check: $_az_file"; return 1; }
    _az_hex=$(od -An -tx1 -j "$_az_off" -N 8 -v "$_az_file" 2>/dev/null | tr -d ' \n')
    if [ "$_az_hex" != "0000000000000000" ]; then
        e2e_fail "non-zero u64 at offset $_az_off in $_az_file: hex=$_az_hex"
        return 1
    fi
    return 0
}

e2e_flip_byte() {
    _fb_in="$1"
    _fb_out="$2"
    _fb_off="$3"
    _fb_xor="${4:-1}"
    cp "$_fb_in" "$_fb_out" || return 1
    _fb_orig=$(od -An -tu1 -j "$_fb_off" -N 1 "$_fb_in" | tr -d ' \n')
    [ -n "$_fb_orig" ] || return 1
    _fb_new=$(awk -v a="$_fb_orig" -v b="$_fb_xor" 'BEGIN{
        r=0; p=1;
        for (i=0; i<8; i++) {
            abit = a % 2; bbit = b % 2;
            if (abit != bbit) r += p;
            a = int(a/2); b = int(b/2); p *= 2;
        }
        printf "%03o", r
    }')
    printf "\\$_fb_new" | dd of="$_fb_out" bs=1 seek="$_fb_off" count=1 conv=notrunc 2>/dev/null
}

e2e_patch_byte_octal() {
    _pb_file="$1"
    _pb_off="$2"
    _pb_oct="$3"
    printf "\\$_pb_oct" | dd of="$_pb_file" bs=1 seek="$_pb_off" count=1 conv=notrunc 2>/dev/null
}

e2e_magic_bytes_octal() {
    _mb_file="$1"
    _mb_len="$2"
    _mb_oct="$3"
    [ -f "$_mb_file" ] || { e2e_fail "missing file for magic check: $_mb_file"; return 1; }
    _mb_got=$(dd if="$_mb_file" bs=1 count="$_mb_len" 2>/dev/null | od -An -tx1 -v | tr -d ' \n')
    _mb_exp=$(printf "$_mb_oct" | od -An -tx1 -v | tr -d ' \n')
    if [ "$_mb_got" != "$_mb_exp" ]; then
        e2e_fail "magic mismatch on $_mb_file: got=$_mb_got expected=$_mb_exp"
        return 1
    fi
}

assert_magic() {
    _am_file="$1"
    _am_kind="$2"
    case "$_am_kind" in
        OMEF01) e2e_magic_bytes_octal "$_am_file" 8 '\117\115\105\106\060\061\000\000' ;;
        OMSP01) e2e_magic_bytes_octal "$_am_file" 8 '\117\115\123\120\060\061\000\000' ;;
        OMEM01) e2e_magic_bytes_octal "$_am_file" 8 '\117\115\105\115\060\061\000\000' ;;
        OMTN01) e2e_magic_bytes_octal "$_am_file" 8 '\117\115\124\116\060\061\000\000' ;;
        OMCG01) e2e_magic_bytes_octal "$_am_file" 8 '\117\115\103\107\060\061\000\000' ;;
        OMEV01) e2e_magic_bytes_octal "$_am_file" 8 '\117\115\105\126\060\061\000\000' ;;
        ORESSD01) e2e_magic_bytes_octal "$_am_file" 8 '\117\122\105\123\123\104\060\061' ;;
        OMCAPS01) e2e_magic_bytes_octal "$_am_file" 8 '\117\115\103\101\120\123\060\061' ;;
        MZ) e2e_magic_bytes_octal "$_am_file" 2 '\115\132' ;;
        ELF) e2e_magic_bytes_octal "$_am_file" 4 '\177\105\114\106' ;;
        MACHO64) e2e_magic_bytes_octal "$_am_file" 4 '\317\372\355\376' ;;
        *) e2e_fail "unknown magic kind: $_am_kind"; return 1 ;;
    esac
}

assert_exit() {
    _ae_exp="$1"
    _ae_got="$2"
    _ae_ctx="${3:-command}"
    if [ "$_ae_got" -ne "$_ae_exp" ]; then
        e2e_fail "$_ae_ctx: expected exit $_ae_exp, got $_ae_got"
        return 1
    fi
}

assert_nonzero() {
    _an_got="$1"
    _an_ctx="${2:-command}"
    if [ "$_an_got" -eq 0 ]; then
        e2e_fail "$_an_ctx: expected non-zero exit, got 0"
        return 1
    fi
}

assert_exit_range() {
    _ar_lo="$1"
    _ar_hi="$2"
    _ar_got="$3"
    _ar_ctx="${4:-command}"
    if [ "$_ar_got" -lt "$_ar_lo" ] || [ "$_ar_got" -gt "$_ar_hi" ]; then
        e2e_fail "$_ar_ctx: expected exit in [${_ar_lo}..${_ar_hi}], got $_ar_got"
        return 1
    fi
}

assert_file_size_lt() {
    _as_file="$1"
    _as_lim="$2"
    [ -f "$_as_file" ] || { e2e_fail "missing file: $_as_file"; return 1; }
    _as_sz=$(e2e_file_size "$_as_file")
    if [ "$_as_sz" -ge "$_as_lim" ]; then
        e2e_fail "$_as_file size $_as_sz >= $_as_lim"
        return 1
    fi
}

assert_file_size_eq() {
    _as_file="$1"
    _as_exp="$2"
    [ -f "$_as_file" ] || { e2e_fail "missing file: $_as_file"; return 1; }
    _as_sz=$(e2e_file_size "$_as_file")
    if [ "$_as_sz" -ne "$_as_exp" ]; then
        e2e_fail "$_as_file size $_as_sz != $_as_exp"
        return 1
    fi
}

assert_file_size_ge() {
    _as_file="$1"
    _as_min="$2"
    [ -f "$_as_file" ] || { e2e_fail "missing file: $_as_file"; return 1; }
    _as_sz=$(e2e_file_size "$_as_file")
    if [ "$_as_sz" -lt "$_as_min" ]; then
        e2e_fail "$_as_file size $_as_sz < $_as_min"
        return 1
    fi
}

assert_grep() {
    _ag_pat="$1"
    _ag_file="$2"
    [ -f "$_ag_file" ] || { e2e_fail "missing file for grep: $_ag_file"; return 1; }
    if ! grep -Eq "$_ag_pat" "$_ag_file"; then
        e2e_fail "pattern '$_ag_pat' not found in $_ag_file"
        return 1
    fi
}

assert_cmp() {
    _ac_a="$1"
    _ac_b="$2"
    if ! cmp -s "$_ac_a" "$_ac_b"; then
        e2e_fail "files differ: $_ac_a vs $_ac_b"
        return 1
    fi
}

e2e_write_omcg_spec() {
    _os_out="$1"
    _os_mw="$2"
    _os_ram="$3"
    shift 3
    {
        printf 'OMCG01\n'
        printf 'GRAPH_NAME e2e_graph\n'
        printf 'MAX_POWER_MW %s\n' "$_os_mw"
        printf 'MAX_RAM_BYTES %s\n' "$_os_ram"
        printf 'GRAPH_CAP_MASK 0x1f\n'
        for _line in "$@"; do
            printf '%s\n' "$_line"
        done
    } > "$_os_out"
}

e2e_write_omcg_spec_cap() {
    _osc_out="$1"
    _osc_mw="$2"
    _osc_ram="$3"
    _osc_cap="$4"
    shift 4
    {
        printf 'OMCG01\n'
        printf 'GRAPH_NAME e2e_graph\n'
        printf 'MAX_POWER_MW %s\n' "$_osc_mw"
        printf 'MAX_RAM_BYTES %s\n' "$_osc_ram"
        printf 'GRAPH_CAP_MASK %s\n' "$_osc_cap"
        for _line in "$@"; do
            printf '%s\n' "$_line"
        done
    } > "$_osc_out"
}

e2e_build_purity_regex() {
    _b01=$(printf 'py%s' 'thon')
    _b02=$(printf 'py%s3' 'thon')
    _b03=$(printf 'no%sjs' 'de')
    _b04=$(printf 'n%s' 'pm')
    _b05=$(printf '<scr%s' 'ipt')
    _b06=$(printf '<ht%s' 'ml')
    _b07=$(printf 'javas%s' 'cript')
    _b08=$(printf 'types%s' 'cript')
    _b09=$(printf 'elec%s' 'tron')
    _b10=$(printf 'chrom%s' 'ium')
    _b11=$(printf 'web%s' 'view')
    _b12=$(printf 'WebAssem%s' 'bly')
    _b13=$(printf 'ht%ss?://' 'tp')
    _b14=$(printf 'local%s:' 'host')
    _b15=$(printf 'cu%s' 'rl')
    _b16=$(printf 'JSON-%s' 'RPC')
    _b17=$(printf 'fas%s' 'tapi')
    _b18=$(printf 'fl%sk' 'as')
    _b19=$(printf 'g%s' 'cc')
    _b20=$(printf 'g%s' '\+\+')
    _b21=$(printf 'cla%s' 'ng')
    _b22=$(printf 'rus%s' 'tc')
    _b23=$(printf 'car%s' 'go')
    _b24=$(printf 'll%s' 'vm')
    _b25=$(printf 'ml%s' 'ir')
    _b26=$(printf 'nv%s' 'cc')
    _b27=$(printf 'ptx%s' 'as')
    _b28=$(printf 'doc%s' 'ker')
    _b29=$(printf '#inc%s <' 'lude')
    _b30=$(printf 'Anthro%s' 'pic')
    _b31=$(printf 'Clau%s' 'de')
    _b32=$(printf 'Opus %s' '5\.5')
    _b33=$(printf 'git%s\.com' 'hub')
    printf '(%s|%s|%s|\<%s\>|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|\<%s\>|%s|%s|%s|\<%s\>|%s|\<%s\>|\<%s\>|\<%s\>|%s|%s|%s|%s|\<%s\>|%s|%s|%s|%s|%s)' \
        "$_b02" "$_b01" "$_b03" "$_b04" "$_b05" "$_b06" "$_b07" "$_b08" \
        "$_b09" "$_b10" "$_b11" "$_b12" "$_b13" "$_b14" "$_b15" \
        "$_b16" "$_b17" "$_b18" "$_b19" "$_b20" "$_b21" "$_b22" \
        "$_b23" "$_b24" "$_b25" "$_b26" "$_b27" "$_b28" "$_b29" \
        "$_b30" "$_b31" "$_b32" "$_b33"
}

e2e_check_purity_file() {
    _pf_file="$1"
    _pf_allow_prose="${2:-0}"
    [ -f "$_pf_file" ] || { e2e_fail "purity scan missing file: $_pf_file"; return 1; }
    _pf_re=$(e2e_build_purity_regex)
    if [ "$_pf_allow_prose" = "0" ]; then
        if grep -Eni "$_pf_re" "$_pf_file" >/dev/null 2>&1; then
            _pf_hit=$(grep -Eni "$_pf_re" "$_pf_file" | head -n 1)
            e2e_fail "banned tech token in $_pf_file: $_pf_hit"
            return 1
        fi
        return 0
    fi
    _pf_exec_re=$(printf '(%s|%s|%s|%s)' \
        "$(printf 'ht%ss?://' 'tp')" \
        "$(printf 'local%s:' 'host')" \
        "$(printf '<scr%s' 'ipt')" \
        "$(printf '#inc%s' 'lude')")
    _pf_hit=$(awk -v expat="$_pf_exec_re" '
        {
            is_comment = ($0 ~ /^[[:space:]]*(#|note )/ && $0 !~ /^#!/)
            is_disclaimer = ($0 ~ /(Zero|zero|No |NO |never|banned|prohibit|forbid)/)
            has_exec = (tolower($0) ~ expat || $0 ~ /^#!\//)
            if (!(is_comment && is_disclaimer && !has_exec)) {
                printf "%d:%s\n", NR, $0
            }
        }
    ' "$_pf_file" | grep -Ei "$_pf_re" | head -n 1 || true)
    if [ -n "$_pf_hit" ]; then
        e2e_fail "banned tech token in $_pf_file: $_pf_hit"
        return 1
    fi
    return 0
}

e2e_check_tmp_file() {
    _tf_file="$1"
    [ -f "$_tf_file" ] || { e2e_fail "tmp scan missing file: $_tf_file"; return 1; }
    _tf_base=$(printf '/tm%s' 'p')
    if grep -En "(^|[^[:alnum:]_-])${_tf_base}(/|[\"'\''[:space:]]|$)" "$_tf_file" >/dev/null 2>&1; then
        _tf_hit=$(grep -En "(^|[^[:alnum:]_-])${_tf_base}(/|[\"'\''[:space:]]|$)" "$_tf_file" | head -n 1)
        e2e_fail "forbidden scratch literal in $_tf_file: $_tf_hit"
        return 1
    fi
    return 0
}

e2e_is_forbidden_path() {
    _fp="$1"
    case "$_fp" in
        AGENTS.md|README.md|SOVEREIGNTY.md|chips.tsv|.gitignore|\
        resir_cc.om|resir_ores3.om|resir_bk_legacy.om|resir_live.om|\
        resir_memo.om|resir_timetravel.om|resir_omtn.om|resir_run_linux.om|\
        resir_capsule.om|resir_tool.om|resir_rv64.om|resir_sm121.om|\
        resir_xe.om|resir_hud.om|resir_timer.om|verify_mac.sh|verify_spark.sh|\
        docs/*|assets/*)
            return 0
            ;;
        programs/sovereign_brain.ores|programs/qwen_layer_resident.ores|\
        programs/bad_over_regs.ores|programs/bad_over_smem.ores|\
        programs/bad_swap_in_loop.ores|programs/bad_transformer_swap.ores|\
        programs/auto_tiled_transformer.ores|programs/ores3_pareto_edge.ores|\
        programs/bad_underreported_smem.ores|programs/bad_aegis_overlap.ores|\
        programs/bad_aegis_bounds.ores|programs/bad_aegis_raw_ptr.ores|\
        programs/bad_impossible_physics.ores|programs/omega_ores3_w4.ores|\
        programs/omega_ores3_ternary.ores|programs/omega_ores3_nvfp4.ores|\
        programs/omega_ores3_bit1.ores)
            return 0
            ;;
        receipts/autopoiesis/*)
            return 1
            ;;
        receipts/*)
            return 0
            ;;
    esac
    return 1
}

e2e_check_collision_list() {
    for _cl_p in $1; do
        if e2e_is_forbidden_path "$_cl_p"; then
            e2e_fail "swarm/main collision detected on protected path: $_cl_p"
            return 1
        fi
    done
    return 0
}

e2e_git_branch_files() {
    _mb=$(git -C "$E2E_ROOT" merge-base HEAD main 2>/dev/null || git -C "$E2E_ROOT" rev-parse HEAD 2>/dev/null || true)
    if [ -n "$_mb" ]; then
        git -C "$E2E_ROOT" diff --name-only "$_mb" 2>/dev/null || true
    fi
    git -C "$E2E_ROOT" diff --name-only 2>/dev/null || true
    git -C "$E2E_ROOT" diff --name-only --cached 2>/dev/null || true
    git -C "$E2E_ROOT" ls-files --others --exclude-standard 2>/dev/null || true
}

e2e_find_by_ext() {
    _fe_dir="$1"
    _fe_ext="$2"
    for _fe_f in "$_fe_dir"/*."$_fe_ext" "$_fe_dir"_*."$_fe_ext" "${_fe_dir}.${_fe_ext}"; do
        if [ -f "$_fe_f" ]; then
            printf '%s\n' "$_fe_f"
            return 0
        fi
    done
    return 1
}

e2e_has_magic() {
    _hm_file="$1"
    _hm_kind="$2"
    [ -f "$_hm_file" ] || return 1
    case "$_hm_kind" in
        OMEF01) _hm_len=8; _hm_exp="4f4d454630310000" ;;
        OMSP01) _hm_len=8; _hm_exp="4f4d535030310000" ;;
        OMEM01) _hm_len=8; _hm_exp="4f4d454d30310000" ;;
        OMTN01) _hm_len=8; _hm_exp="4f4d544e30310000" ;;
        OMCG01) _hm_len=8; _hm_exp="4f4d434730310000" ;;
        OMEV01) _hm_len=8; _hm_exp="4f4d455630310000" ;;
        ORESSD01) _hm_len=8; _hm_exp="4f52455353443031" ;;
        OMCAPS01) _hm_len=8; _hm_exp="4f4d434150533031" ;;
        MZ) _hm_len=2; _hm_exp="4d5a" ;;
        ELF) _hm_len=4; _hm_exp="7f454c46" ;;
        MACHO64) _hm_len=4; _hm_exp="cffaedfe" ;;
        *) return 1 ;;
    esac
    _hm_got=$(od -An -tx1 -N "$_hm_len" -v "$_hm_file" 2>/dev/null | tr -d ' \n')
    [ "$_hm_got" = "$_hm_exp" ]
}

e2e_find_by_magic() {
    _fm_dir="$1"
    _fm_kind="$2"
    for _fm_f in "$_fm_dir"/* "$_fm_dir"_* "${_fm_dir}".*; do
        if [ -f "$_fm_f" ] && e2e_has_magic "$_fm_f" "$_fm_kind"; then
            printf '%s\n' "$_fm_f"
            return 0
        fi
    done
    return 1
}
