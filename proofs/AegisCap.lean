/-!
# `AegisCap`: Formal Verification of OM-3 Strand 5 Aegis Erased Memory Safety & `OMCG01` Capability-Contracted Compositional Algebra

## Model-to-System Link (commit `d34a39ce`)
- `resir_cc.om`:
  - `rs_handle_op` (L1174-L1177): rejects `RAW_PTR` with `RS_ERR_AEGIS` (`exit 77`).
  - `rs_aeg_check_disjoint` (L1273-L1294): enforces `sz > 0`, non-wrapping 64-bit address range (`e1 = base + sz >= base` in `u64`, i.e., `base + sz < 2^64`), and pairwise disjointness `¬(base < e2 ∧ ob < e1)` across all 16 region slots.
  - `rs_parse_region` (L1296-L1316): enforces `rid < 16`, `dom ≤ 3`, unique `rid`, disjointness.
  - `rs_parse_access` (L1318-L1345): enforces `rid < 16`, declared `rid`, `ln > 0`, non-wrapping `off + ln < 2^64`, `off + ln ≤ size`, and forbids DRAM-domain (`dom = 0`) accesses inside resident loops (`rs_cfg[5] = 1`), exiting `RS_ERR_AEGIS` (`exit 77`).
- Negative test programs in repo at `d34a39ce`:
  - `programs/bad_aegis_overlap.ores` (`REGION 0 1 0 16384`, `REGION 1 1 8192 16384`)
  - `programs/bad_aegis_bounds.ores` (`REGION 0 1 0 4096`, `ACCESS 0 2048 4096`)
  - `programs/bad_aegis_raw_ptr.ores` (`OP RAW_PTR`)
- `OMCG01` Capability-Contracted Compositional Algebra:
  - **Model status**: formal design-specification model for OM-3 / Verdant capability-attenuated DAG composition (`PURE`/`ZERO_SWAP`/`NO_NET`/`NO_FS` capability masks, additive power/RAM budgets, and topological cycle-freedom). No separate `OMCG01` binary container emitter exists in `d34a39ce` yet; this module verifies the algebraic invariants the container & linker must enforce.

Note: Lean is a verification oracle only (never in the runtime/product path).
-/

namespace OmegaResir.AegisCap

/-! ## 1. OM-3 Strand 5 Aegis Erased Memory Safety (`resir_cc.om` L1174-L1345) -/

def u64Limit : Nat := 2 ^ 64

structure Region where
  rid  : Nat
  dom  : Nat  -- 0=DRAM, 1=SMEM/scratchpad, 2=SRAM/regfile, 3=ROM/weights
  base : Nat
  size : Nat
  deriving DecidableEq, Repr

structure Access where
  rid    : Nat
  off    : Nat
  len    : Nat
  inLoop : Bool
  deriving DecidableEq, Repr

/-- Two half-open address intervals `[base, base+size)` are disjoint. -/
def regionsDisjoint (r1 r2 : Region) : Prop :=
  r1.base + r1.size ≤ r2.base ∨ r2.base + r2.size ≤ r1.base

/-- Exact boolean check used in `rs_aeg_check_disjoint` (`resir_cc.om` L1288). -/
def aegOverlapCheck (r1 r2 : Region) : Bool :=
  decide (r1.base < r2.base + r2.size ∧ r2.base < r1.base + r1.size)

theorem aegOverlapCheck_false_iff_disjoint (r1 r2 : Region) :
    aegOverlapCheck r1 r2 = false ↔ regionsDisjoint r1 r2 := by
  unfold aegOverlapCheck regionsDisjoint
  simp only [decide_eq_false_iff_not]
  omega

/-- A single region is well-formed (non-empty, non-wrapping in `u64`, valid `rid`/`dom`). -/
def RegionValid (r : Region) : Prop :=
  r.rid < 16 ∧ r.dom ≤ 3 ∧ 0 < r.size ∧ r.base + r.size < u64Limit

/-- A region table has all regions well-formed, unique `rid`, and pairwise disjoint address intervals. -/
def TableValid (tbl : List Region) : Prop :=
  (∀ r ∈ tbl, RegionValid r) ∧
  (∀ r1 ∈ tbl, ∀ r2 ∈ tbl, r1.rid = r2.rid → r1 = r2) ∧
  (∀ r1 ∈ tbl, ∀ r2 ∈ tbl, r1.rid ≠ r2.rid → regionsDisjoint r1 r2)

/-- Exact model of `rs_parse_region` + `rs_aeg_check_disjoint` (`resir_cc.om` L1273-L1316). -/
def addRegion (tbl : List Region) (r : Region) : Option (List Region) :=
  if r.rid < 16 ∧ r.dom ≤ 3 ∧ 0 < r.size ∧ r.base + r.size < u64Limit then
    if tbl.all (fun o => decide (o.rid ≠ r.rid) && !aegOverlapCheck r o) then
      some (r :: tbl)
    else
      none
  else
    none

theorem empty_table_valid : TableValid [] := by
  simp [TableValid]

theorem addRegion_preserves_valid (tbl : List Region) (r : Region) (tbl' : List Region)
    (hvalid : TableValid tbl) (hadd : addRegion tbl r = some tbl') :
    TableValid tbl' := by
  unfold addRegion at hadd
  split at hadd
  · rename_i hrvalid
    split at hadd
    · rename_i hall
      simp only [Option.some.injEq] at hadd
      subst hadd
      obtain ⟨hv, huniq, hdisj⟩ := hvalid
      refine ⟨?_, ?_, ?_⟩
      · intro x hx
        rcases List.mem_cons.mp hx with rfl | hmem
        · exact hrvalid
        · exact hv x hmem
      · intro x hx y hy hrid
        rcases List.mem_cons.mp hx with rfl | hxm <;> rcases List.mem_cons.mp hy with rfl | hym
        · rfl
        · have hchk := List.all_eq_true.mp hall y hym
          simp only [Bool.and_eq_true, decide_eq_true_eq] at hchk
          exact absurd hrid.symm hchk.1
        · have hchk := List.all_eq_true.mp hall x hxm
          simp only [Bool.and_eq_true, decide_eq_true_eq] at hchk
          exact absurd hrid hchk.1
        · exact huniq x hxm y hym hrid
      · intro x hx y hy hne
        rcases List.mem_cons.mp hx with rfl | hxm <;> rcases List.mem_cons.mp hy with rfl | hym
        · exact absurd rfl hne
        · have hchk := List.all_eq_true.mp hall y hym
          simp only [Bool.and_eq_true, Bool.not_eq_true'] at hchk
          exact (aegOverlapCheck_false_iff_disjoint x y).mp hchk.2
        · have hchk := List.all_eq_true.mp hall x hxm
          simp only [Bool.and_eq_true, Bool.not_eq_true'] at hchk
          have hd := (aegOverlapCheck_false_iff_disjoint y x).mp hchk.2
          unfold regionsDisjoint at *
          omega
        · exact hdisj x hxm y hym hne
    · simp at hadd
  · simp at hadd

def findRegion (tbl : List Region) (rid : Nat) : Option Region :=
  tbl.find? (fun r => r.rid == rid)

/-- Exact model of `rs_parse_access` (`resir_cc.om` L1318-L1345). -/
def checkAccess (tbl : List Region) (acc : Access) : Bool :=
  if acc.rid ≥ 16 then false
  else if acc.len == 0 then false
  else
    match findRegion tbl acc.rid with
    | none => false
    | some r =>
        decide (acc.off + acc.len < u64Limit) &&
        decide (acc.off + acc.len ≤ r.size) &&
        !(acc.inLoop && (r.dom == 0))

/-- **Aegis Static Bounds, Non-Wrapping, and Isolation Theorem**:
    Any admitted access touches ONLY addresses strictly inside its declared region `[r.base, r.base + r.size)`,
    never wraps 64-bit arithmetic (so zero runtime bounds checks are needed), and is disjoint from every other region. -/
theorem aegis_access_safe_and_isolated (tbl : List Region) (acc : Access)
    (hvalid : TableValid tbl) (hok : checkAccess tbl acc = true) :
    ∃ r ∈ tbl,
      r.rid = acc.rid ∧
      0 < acc.len ∧
      acc.off + acc.len ≤ r.size ∧
      r.base + acc.off + acc.len ≤ r.base + r.size ∧
      r.base + acc.off + acc.len < u64Limit ∧
      (acc.inLoop = true → r.dom ≠ 0) ∧
      (∀ a, r.base + acc.off ≤ a → a < r.base + acc.off + acc.len →
        ∀ r' ∈ tbl, r'.rid ≠ r.rid → ¬ (r'.base ≤ a ∧ a < r'.base + r'.size)) := by
  unfold checkAccess at hok
  split at hok
  · simp at hok
  · split at hok
    · simp at hok
    · rename_i hrid hlen
      cases hfind : findRegion tbl acc.rid with
      | none => simp [hfind] at hok
      | some r =>
          simp only [hfind, Bool.and_eq_true, Bool.not_eq_true', Bool.and_eq_false_iff,
            decide_eq_true_eq] at hok
          obtain ⟨⟨hnowrap, hle⟩, hnodram⟩ := hok
          have hmem : r ∈ tbl := List.mem_of_find?_eq_some hfind
          have hrid_eq : r.rid = acc.rid := by
            have := List.find?_some hfind
            simpa using this
          have hrv : RegionValid r := hvalid.1 r hmem
          have hpos : 0 < acc.len := by simp at hlen; omega
          refine ⟨r, hmem, hrid_eq, hpos, hle, ?_, ?_, ?_, ?_⟩
          · omega
          · have := hrv.2.2.2; omega
          · intro hloop
            rcases hnodram with hfl | hdom
            · simp [hloop] at hfl
            · intro hzero; simp [hzero] at hdom
          · intro a ha1 ha2 r' hr'mem hne
            have hdisj := hvalid.2.2 r hmem r' hr'mem (Ne.symm hne)
            unfold regionsDisjoint at hdisj
            omega

/-- **Aegis Zero `RAW_PTR` Theorem** (`resir_cc.om` L1174-L1177). -/
inductive AegisOp where
  | rawPtr
  | tokenEmbed
  | rmsnorm
  | rope
  | gemmQuant
  | attentionGqa
  | kvCacheStep
  | swiglu
  | residualAdd
  | lmHeadArgmax
  deriving DecidableEq, Repr

def admitAegisOp : AegisOp → Bool
  | .rawPtr => false
  | _       => true

theorem aegis_zero_raw_ptr (ops : List AegisOp) (h : ops.all admitAegisOp = true) :
    AegisOp.rawPtr ∉ ops := by
  intro hmem
  have := List.all_eq_true.mp h .rawPtr hmem
  simp [admitAegisOp] at this

/-! ## 2. `OMCG01` Capability-Contracted Compositional Algebra -/

/-- The 4 orthogonal `OMCG01` capability-mask flags. -/
inductive CapFlag where
  | pure      -- bit 0: PURE (referentially transparent)
  | zeroSwap  -- bit 1: ZERO_SWAP (resident loop, zero DRAM swap)
  | noNet     -- bit 2: NO_NET (zero network authority)
  | noFs      -- bit 3: NO_FS (zero ambient filesystem authority)
  deriving DecidableEq, Repr

/-- Capability mask modeled as a predicate over `CapFlag`.
    Bit `c = true` represents an authority/capability bit held by the module. -/
structure CapMask where
  pure     : Bool
  zeroSwap : Bool
  noNet    : Bool
  noFs     : Bool
  deriving DecidableEq, Repr

def CapMask.has (m : CapMask) : CapFlag → Bool
  | .pure     => m.pure
  | .zeroSwap => m.zeroSwap
  | .noNet    => m.noNet
  | .noFs     => m.noFs

/-- Attenuation subset relation `imported_caps ⊆ caller_caps`. -/
def CapMask.subset (imp caller : CapMask) : Prop :=
  ∀ f : CapFlag, imp.has f = true → caller.has f = true

def CapMask.subsetBool (imp caller : CapMask) : Bool :=
  (!imp.pure || caller.pure) &&
  (!imp.zeroSwap || caller.zeroSwap) &&
  (!imp.noNet || caller.noNet) &&
  (!imp.noFs || caller.noFs)

theorem capMask_subsetBool_iff (imp caller : CapMask) :
    imp.subsetBool caller = true ↔ imp.subset caller := by
  unfold CapMask.subsetBool CapMask.subset
  rcases imp with ⟨p1, z1, n1, f1⟩
  rcases caller with ⟨p2, z2, n2, f2⟩
  constructor
  · intro h f hf
    cases f <;> simp_all [CapMask.has]
  · intro h
    have h0 := h .pure
    have h1 := h .zeroSwap
    have h2 := h .noNet
    have h3 := h .noFs
    simp only [CapMask.has] at h0 h1 h2 h3
    simp only [Bool.and_eq_true, Bool.or_eq_true, Bool.not_eq_true']
    refine ⟨⟨⟨?_, ?_⟩, ?_⟩, ?_⟩
    · cases p1 <;> simp_all
    · cases z1 <;> simp_all
    · cases n1 <;> simp_all
    · cases f1 <;> simp_all

theorem capMask_subset_refl (m : CapMask) : m.subset m :=
  fun _ h => h

theorem capMask_subset_trans {a b c : CapMask} (h1 : a.subset b) (h2 : b.subset c) :
    a.subset c :=
  fun f hf => h2 f (h1 f hf)

/-- `OMCG01` module contract node in a compositional DAG. -/
structure ModuleNode where
  id       : Nat
  rank     : Nat     -- topological rank; every imported callee has strictly smaller rank
  caps     : CapMask
  powerMw  : Nat
  ramBytes : Nat
  deriving DecidableEq, Repr

/-- Directed dependency edge `caller → callee` is valid under `OMCG01`. -/
def EdgeValid (caller callee : ModuleNode) : Prop :=
  callee.caps.subset caller.caps ∧ callee.rank < caller.rank

/-- Reachability of length ≥ 1 in an `OMCG01` import graph. -/
inductive DepPath (edges : ModuleNode → ModuleNode → Prop) : ModuleNode → ModuleNode → Prop where
  | single {u v : ModuleNode} : edges u v → DepPath edges u v
  | step   {u v w : ModuleNode} : edges u v → DepPath edges v w → DepPath edges u w

/-- **Transitive Capability Attenuation**: no transitive import can escalate beyond the caller's mask. -/
theorem omcg_cap_attenuation_transitive (edges : ModuleNode → ModuleNode → Prop)
    (hvalid : ∀ u v, edges u v → EdgeValid u v)
    {u v : ModuleNode} (hp : DepPath edges u v) :
    v.caps.subset u.caps := by
  induction hp with
  | single he => exact (hvalid _ _ he).1
  | step he _ ih => exact capMask_subset_trans ih (hvalid _ _ he).1

private theorem omcg_path_rank_lt (edges : ModuleNode → ModuleNode → Prop)
    (hvalid : ∀ u v, edges u v → EdgeValid u v)
    {u v : ModuleNode} (hp : DepPath edges u v) :
    v.rank < u.rank := by
  induction hp with
  | single he => exact (hvalid _ _ he).2
  | step he _ ih => exact Nat.lt_trans ih (hvalid _ _ he).2

/-- **DAG Cycle-Freedom**: no valid `OMCG01` composition graph can contain a directed cycle `u →⁺ u`. -/
theorem omcg_dag_acyclic (edges : ModuleNode → ModuleNode → Prop)
    (hvalid : ∀ u v, edges u v → EdgeValid u v)
    (u : ModuleNode) : ¬ DepPath edges u u := by
  intro hcyc
  have hlt := omcg_path_rank_lt edges hvalid hcyc
  omega

/-- Additive power and RAM budgets over a module list (DAG nodes in topological order). -/
def totalPowerMw (ms : List ModuleNode) : Nat :=
  ms.foldl (fun acc m => acc + m.powerMw) 0

def totalRamBytes (ms : List ModuleNode) : Nat :=
  ms.foldl (fun acc m => acc + m.ramBytes) 0

private theorem foldl_add_shift (f : ModuleNode → Nat) (ms : List ModuleNode) (k : Nat) :
    ms.foldl (fun acc m => acc + f m) k = k + ms.foldl (fun acc m => acc + f m) 0 := by
  induction ms generalizing k with
  | nil => simp
  | cons x xs ih =>
      simp only [List.foldl_cons, Nat.zero_add]
      rw [ih (k + f x), ih (f x)]
      omega

/-- **Exact Budget Additivity across DAG Composition**:
    composing subgraphs `A` and `B` sums their power and RAM budgets exactly. -/
theorem omcg_budget_additive (a b : List ModuleNode) :
    totalPowerMw (a ++ b) = totalPowerMw a + totalPowerMw b ∧
    totalRamBytes (a ++ b) = totalRamBytes a + totalRamBytes b := by
  unfold totalPowerMw totalRamBytes
  simp only [List.foldl_append]
  exact ⟨foldl_add_shift ModuleNode.powerMw b _, foldl_add_shift ModuleNode.ramBytes b _⟩

def budgetAdmit (ms : List ModuleNode) (maxPowerMw maxRamBytes : Nat) : Bool :=
  decide (totalPowerMw ms ≤ maxPowerMw) && decide (totalRamBytes ms ≤ maxRamBytes)

theorem omcg_budget_sound (a b : List ModuleNode) (maxP maxR : Nat)
    (h : budgetAdmit (a ++ b) maxP maxR = true) :
    totalPowerMw a + totalPowerMw b ≤ maxP ∧
    totalRamBytes a + totalRamBytes b ≤ maxR := by
  unfold budgetAdmit at h
  simp only [Bool.and_eq_true, decide_eq_true_eq] at h
  have hadd := omcg_budget_additive a b
  rw [hadd.1, hadd.2] at h
  exact h

/-! ## 3. Broken-Model Negative Controls (Proving Non-Vacuity) -/

/-- Negative control 1 (`programs/bad_aegis_overlap.ores`): overlapping regions `[0,16384)` and `[8192,24576)`
    are rejected by `addRegion`; a broken `addRegion` omitting overlap checks breaks `TableValid`. -/
def regOverlap0 : Region := { rid := 0, dom := 1, base := 0,    size := 16384 }
def regOverlap1 : Region := { rid := 1, dom := 1, base := 8192, size := 16384 }

theorem neg_overlapping_regions_rejected :
    addRegion [regOverlap0] regOverlap1 = none ∧ ¬ TableValid [regOverlap1, regOverlap0] := by
  constructor
  · decide
  · intro hv
    have hd := hv.2.2 regOverlap0 (by simp) regOverlap1 (by simp) (by decide)
    simp [regionsDisjoint, regOverlap0, regOverlap1] at hd

/-- Negative control 2 (`programs/bad_aegis_bounds.ores` + 64-bit wrap):
    out-of-bounds and wrapping accesses are rejected by `checkAccess`; a broken checker omitting
    overflow/bounds checks violates `off + len ≤ size`. -/
def regSmall : Region := { rid := 0, dom := 1, base := 0, size := 4096 }
def accOob   : Access := { rid := 0, off := 2048, len := 4096, inLoop := true }
def accWrap  : Access := { rid := 0, off := u64Limit - 16, len := 32, inLoop := true }

def brokenCheckAccess (tbl : List Region) (acc : Access) : Bool :=
  (findRegion tbl acc.rid).isSome

theorem neg_wrapping_and_oob_access_rejected :
    checkAccess [regSmall] accOob = false ∧
    checkAccess [regSmall] accWrap = false ∧
    brokenCheckAccess [regSmall] accOob = true ∧
    ¬ (accOob.off + accOob.len ≤ regSmall.size) := by
  refine ⟨by decide, by decide, by decide, ?_⟩
  simp [accOob, regSmall]

/-- Negative control 3: capability escalation (`imported_caps ⊈ caller_caps`) fails `CapMask.subset`. -/
def callerCaps : CapMask := { pure := true, zeroSwap := true, noNet := false, noFs := false }
def escalatedCaps : CapMask := { pure := true, zeroSwap := true, noNet := true, noFs := false }

theorem neg_cap_escalation_rejected :
    escalatedCaps.subsetBool callerCaps = false ∧ ¬ escalatedCaps.subset callerCaps := by
  constructor
  · decide
  · intro h
    have hno := h .noNet (by decide)
    simp [callerCaps, CapMask.has] at hno

/-- Negative control 4: budget overflow is rejected by `budgetAdmit`, whereas a broken `max`-based
    budget checker falsely admits an aggregate overflow. -/
def modA : ModuleNode := { id := 1, rank := 1, caps := callerCaps, powerMw := 12000, ramBytes := 65536 }
def modB : ModuleNode := { id := 2, rank := 0, caps := callerCaps, powerMw := 11000, ramBytes := 65536 }

def brokenMaxBudgetAdmit (a b : ModuleNode) (maxP maxR : Nat) : Bool :=
  decide (Nat.max a.powerMw b.powerMw ≤ maxP) && decide (Nat.max a.ramBytes b.ramBytes ≤ maxR)

theorem neg_budget_overflow_rejected :
    budgetAdmit [modA, modB] 20000 100000 = false ∧
    brokenMaxBudgetAdmit modA modB 20000 100000 = true ∧
    totalPowerMw [modA, modB] > 20000 := by
  decide

end OmegaResir.AegisCap

#print axioms OmegaResir.AegisCap.aegOverlapCheck_false_iff_disjoint
#print axioms OmegaResir.AegisCap.empty_table_valid
#print axioms OmegaResir.AegisCap.addRegion_preserves_valid
#print axioms OmegaResir.AegisCap.aegis_access_safe_and_isolated
#print axioms OmegaResir.AegisCap.aegis_zero_raw_ptr
#print axioms OmegaResir.AegisCap.capMask_subsetBool_iff
#print axioms OmegaResir.AegisCap.capMask_subset_refl
#print axioms OmegaResir.AegisCap.capMask_subset_trans
#print axioms OmegaResir.AegisCap.omcg_cap_attenuation_transitive
#print axioms OmegaResir.AegisCap.omcg_dag_acyclic
#print axioms OmegaResir.AegisCap.omcg_budget_additive
#print axioms OmegaResir.AegisCap.omcg_budget_sound
#print axioms OmegaResir.AegisCap.neg_overlapping_regions_rejected
#print axioms OmegaResir.AegisCap.neg_wrapping_and_oob_access_rejected
#print axioms OmegaResir.AegisCap.neg_cap_escalation_rejected
#print axioms OmegaResir.AegisCap.neg_budget_overflow_rejected
