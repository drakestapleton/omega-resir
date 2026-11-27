# `omega-resir` Lean 4 Formal Verification Suite (`proofs/`)

Machine-checked formal proofs for the core safety, physics-contract, reversibility, container, transport, and ternary-encoding invariants of `omega-resir` (commit `d34a39ce`).

**Sovereignty Notice:** Lean 4 is a standalone offline **verification oracle only** — it never enters the `omega-resir` compiler, runtime, binary capsule, or product path, preserving 100% pure seeded `OM-2` sovereignty.

## Toolchain & Zero-Dependency Profile

- **Pinned Toolchain:** `leanprover/lean4:v4.35.0` (matches Spark `~/workspace/lean-verify/lean-toolchain`).
- **Dependencies:** Pure Lean 4 Core/Init only — **zero external packages**, **zero network calls**, **~6 s cold build**.
- **Trust Boundary:**
  - **ZERO** `sorry` / `sorryAx`
  - **ZERO** `native_decide` / `Lean.ofReduceBool` / `Lean.trustCompiler`
  - **ZERO** custom `axiom`, `unsafe`, `@[implemented_by]`, or `@[extern]`
  - Every public theorem is checked with `#print axioms` (strictly empty or a subset of `[propext, Classical.choice, Quot.sound]`) and re-verified by the standalone kernel checker `leanchecker All`.
  - Every module carries explicit **model-to-system links** (exact file, function, line range at `d34a39ce`) and **broken-model negative controls** proving non-vacuity.

## Proof Modules

| Module | Scope & Key Theorems | System Source (`d34a39ce`) | Negative Controls |
|---|---|---|---|
| `PhysicsContract.lean` | Zero-swap resident loop invariant (`zero_swap_loop_invariant`); `max(explicit, derived)` anti-underreporting & auto-tiling fit; concrete 24-chip `chips.tsv` model; Pillar 3 SI2 Pareto solver soundness (`pareto_sound`), lexicographic optimality (`pareto_optimal`), and infeasibility refusal (`pareto_infeasible_refuses`, `exit 72`). | `resir_cc.om` (L1165-1238, L1569-1892), `chips.tsv` (L25-48), `resir_ores3.om` (L691-1018), `target_desc.om` (L235-258) | Broken swap checker admitting `DRAM_STORE`; under-reported SMEM (`bad_underreported_smem`); impossible SI2 triple (`bad_impossible_physics`). |
| `AegisCap.lean` | OM-3 Strand 5 Aegis pairwise disjoint regions (`addRegion_preserves_valid`), non-wrapping static bounds & isolation (`aegis_access_safe_and_isolated`), zero DRAM in loop, zero `RAW_PTR` (`aegis_zero_raw_ptr`); `OMCG01` design-spec capability attenuation (`omcg_cap_attenuation_transitive`), DAG cycle-freedom (`omcg_dag_acyclic`), and budget additivity (`omcg_budget_additive`, `omcg_budget_sound`). | `resir_cc.om` (L1174-1177, L1273-1345); `OMCG01` formal design-spec model | Overlapping regions (`bad_aegis_overlap`); OOB/64-bit wrapping access (`bad_aegis_bounds`); capability escalation; `max`-based budget overflow. |
| `ReversibleLive.lean` | Two-sided algebraic bijection of 128B `ORES01`/`OMEF01` Feistel step (`feistel_rev_fwd`, `feistel_fwd_rev`), multi-step unwind induction (`feistel_multistep_unwind`, `feistel_zero_err_bits` for all `n : Nat` and all states); `OMSP01` `SLAB_MUTABLE_ALARMED` hot-swap proof gate (`hotswap_requires_proof`), universal zero-error exactness (`live_universal_exactness`), atomic rollback, and sparse zero-skip matvec equivalence (`sparse_dot_eq_full_dot`). | `resir_cc.om` (L142-144), `resir_timetravel.om` (L406-446), `resir_live.om` (L299-374, L533-572, L728-754) | 1-bit mutated reverse Feistel step (`errBits = 1`, `exit 110`); unproved hot-swap (`proved = false`, `exit 78`). |
| `ContainersMesh.lean` | `ORESSD01` `< 4096 B` strict bound (`oressd01_strict_under_4kb`); `OMCAPS01` v2 contiguous non-overlapping sections, tag uniqueness, and mandatory `ORES` `semantic_id` (`omcaps_v2_layout_sound`); `OMEM01` content-addressed functional determinism (`omem_put_preserves_determinism`, `omem_put_rejects_equivocation`); `OMTN01` strict monotonic `(epoch, nonce_seq)` anti-replay state machine (`omtn_watermark_strictly_advances`, `omtn_replay_always_rejected`). | `resir_tool.om` (L524-729), `resir_capsule.om` (L522-619), `resir_memo.om` (L653-757), `resir_omtn.om` (L555-589) | Overlapping capsule sections; `OMEM01` blind-append equivocation; `OMTN01` non-advancing watermark replay. |
| `OmxTernary.lean` | OMX dense 5-trits/byte exact bijection `(Fin 5 → Trit) ≃ Fin 243` (`decode_encode_id`, `encode_decode_id`, `omx_encode_bijective`, `omx_decode_bijective`); exact zero-multiply ternary dot-product equivalence to integer multiplication (`ternary_dot_eq_int_mul`, `packed_byte_dot_eq_int_mul`); out-of-range rejection (`omx_rejects_ge_243`). | `resir_ores3.om` (L94-96, L278-294, L467, L469) | Malformed bytes `243..255` rejected (`exit 76`) and proved to alias to `b - 243` without guard. |
| `All.lean` | Root aggregator importing all 5 modules. | All of the above | Checked via `lake build` and `leanchecker All`. |

## Reproducing Verification (Offline)

```bash
cd proofs
PATH="$HOME/.elan/bin:$PATH" taskset -c 0,1 nice -n 10 lake clean
PATH="$HOME/.elan/bin:$PATH" taskset -c 0,1 nice -n 10 lake build
PATH="$HOME/.elan/bin:$PATH" taskset -c 0,1 nice -n 10 lake env leanchecker All
```

Check for forbidden constructs across all proof sources:
```bash
grep -rnE '\b(sorry|admit|native_decide|axiom|unsafe)\b|@\[implemented_by|@\[extern' proofs/*.lean
```
(Must match zero code lines outside explanatory comments.)

Immutable kernel verification log + full `#print axioms` output: `../receipts/lean4_verify_receipt.txt`.
