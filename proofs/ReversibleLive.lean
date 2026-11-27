/-!
# `ReversibleLive`: Formal Verification of `ORES01`/`OMEF01` Reversible Feistel Bijection and `resir_live.om` (`OMSP01`) `SLAB_MUTABLE_ALARMED` State Machine

## Model-to-System Link (commit `d34a39ce`)
- `resir_cc.om` (L142-L144): `feistel_gate`, `feistel_fwd_step`, `feistel_rev_step`, `verify_reversibility` (`ensures eq result 0`, `OM-2` Trap 10 -> `exit 110`).
- `resir_timetravel.om` (L406-L446): `tt_feistel_gate`, `tt_feistel_fwd`, `tt_feistel_rev` (16x `UInt64` = 128-byte state split into `L = st[0..7]` and `R = st[8..15]`).
- `resir_live.om`:
  - `lv_kernel_baseline` (L299-L308) and `lv_kernel_specialized` (L323-L334): exhaustive vs active-lane zero-skip W4 matvec.
  - `lv_guard_check` (L337-L355): `0=in-domain`, `1=sparsity_collapse`, `2=range_exceeded`.
  - `lv_dispatch_exec` (L358-L374): `SLAB_MUTABLE_ALARMED` atomic rollback guard (`lv_disp[0]=0`, `lv_disp[1]+=1`, `lv_disp[2]=3`, `lv_disp[3]+=1`, execute baseline).
  - `lv_verify_and_hotswap` (L728-L754): hot-swap permitted ONLY when `proved_flag = 1`, seals match, `dual_check_err_bits = 0`; otherwise fails closed with `LV_ERR_PROOF` (`exit 78`).

Note: Lean is a verification oracle only (never in the runtime/product path).
-/

namespace OmegaResir.ReversibleLive

/-! ## 1. Exact Algebraic Bijection of `ORES01` / `OMEF01` 128-Byte Feistel Step -/

/-- Exact 128-byte reversible state: 8 left 64-bit lanes `st[0..7]` + 8 right 64-bit lanes `st[8..15]`. -/
structure FeistelState where
  L : Fin 8 → UInt64
  R : Fin 8 → UInt64

theorem FeistelState.ext {s1 s2 : FeistelState}
    (hL : ∀ i, s1.L i = s2.L i) (hR : ∀ i, s1.R i = s2.R i) : s1 = s2 := by
  cases s1; cases s2
  congr
  · funext i; exact hL i
  · funext i; exact hR i

/-- Core involutive XOR cancellation on `UInt64`: `(a ^^^ g) ^^^ g = a`. -/
theorem uint64_xor_cancel (a g : UInt64) : (a ^^^ g) ^^^ g = a := by
  apply UInt64.eq_of_toBitVec_eq
  simp [UInt64.toBitVec_xor, BitVec.xor_assoc, BitVec.xor_self, BitVec.xor_zero]

/-- Neighbor lane indices modulo 8 (`and add ln 1 7` and `and add ln 7 7` in `resir_cc.om` L144 / `resir_timetravel.om` L417-L418). -/
def laneNext (ln : Fin 8) : Fin 8 := ⟨(ln.val + 1) % 8, Nat.mod_lt _ (by decide)⟩
def lanePrev (ln : Fin 8) : Fin 8 := ⟨(ln.val + 7) % 8, Nat.mod_lt _ (by decide)⟩

/-- Arbitrary 5-argument Feistel gate function (covers both `ORES01` `feistel_gate` and `OMEF01` `tt_feistel_gate`). -/
abbrev GateFn := UInt64 → UInt64 → UInt64 → UInt64 → UInt64 → UInt64

/-- Concrete `OMEF01` `tt_feistel_gate` (`resir_timetravel.om` L406-L412). -/
def ttFeistelGate (x xn xp stp ln : UInt64) : UInt64 :=
  let h0 := (x &&& xn) ||| ((~~~x) &&& xp)
  let rotr13 := (x >>> 13) ||| (x <<< 51)
  let rotl7  := (xn <<< 7) ||| (xn >>> 57)
  let h1 := h0 ^^^ (rotr13 ^^^ rotl7)
  let k  := (stp + 1 + ln * 17) * 0x9e3779b97f4a7c15
  let h2 := (h1 ^^^ k) * 0xbf58476d1ce4e5b9
  h2 ^^^ (h2 >>> 31)

/-- Exact model of `feistel_fwd_step` / `tt_feistel_fwd` (`resir_cc.om` L144, `resir_timetravel.om` L414-L429). -/
def feistelFwd (gate : GateFn) (st : FeistelState) (stp : UInt64) : FeistelState :=
  let L' : Fin 8 → UInt64 := fun ln =>
    st.L ln ^^^ gate (st.R ln) (st.R (laneNext ln)) (st.R (lanePrev ln)) stp (UInt64.ofNat ln.val)
  let R' : Fin 8 → UInt64 := fun ln =>
    st.R ln ^^^ gate (L' ln) (L' (laneNext ln)) (L' (lanePrev ln)) stp (UInt64.ofNat (8 + ln.val))
  { L := L', R := R' }

/-- Exact model of `feistel_rev_step` / `tt_feistel_rev` (`resir_cc.om` L144, `resir_timetravel.om` L431-L446). -/
def feistelRev (gate : GateFn) (st : FeistelState) (stp : UInt64) : FeistelState :=
  let R₀ : Fin 8 → UInt64 := fun ln =>
    st.R ln ^^^ gate (st.L ln) (st.L (laneNext ln)) (st.L (lanePrev ln)) stp (UInt64.ofNat (8 + ln.val))
  let L₀ : Fin 8 → UInt64 := fun ln =>
    st.L ln ^^^ gate (R₀ ln) (R₀ (laneNext ln)) (R₀ (lanePrev ln)) stp (UInt64.ofNat ln.val)
  { L := L₀, R := R₀ }

/-- **Single-Step Left Inverse**: `rev (fwd st stp) stp = st` for ALL states, steps, and gate functions! -/
theorem feistel_rev_fwd (gate : GateFn) (st : FeistelState) (stp : UInt64) :
    feistelRev gate (feistelFwd gate st stp) stp = st := by
  have hR : ∀ ln : Fin 8, (feistelRev gate (feistelFwd gate st stp) stp).R ln = st.R ln := by
    intro ln
    simp only [feistelRev, feistelFwd]
    exact uint64_xor_cancel _ _
  apply FeistelState.ext
  · intro ln
    simp only [feistelRev, feistelFwd]
    have h0 : (st.R ln ^^^ gate (st.L ln ^^^ gate (st.R ln) (st.R (laneNext ln)) (st.R (lanePrev ln)) stp (UInt64.ofNat ln.val))
                  (st.L (laneNext ln) ^^^ gate (st.R (laneNext ln)) (st.R (laneNext (laneNext ln))) (st.R (lanePrev (laneNext ln))) stp (UInt64.ofNat (laneNext ln).val))
                  (st.L (lanePrev ln) ^^^ gate (st.R (lanePrev ln)) (st.R (laneNext (lanePrev ln))) (st.R (lanePrev (lanePrev ln))) stp (UInt64.ofNat (lanePrev ln).val))
                  stp (UInt64.ofNat (8 + ln.val))) ^^^
              gate (st.L ln ^^^ gate (st.R ln) (st.R (laneNext ln)) (st.R (lanePrev ln)) stp (UInt64.ofNat ln.val))
                  (st.L (laneNext ln) ^^^ gate (st.R (laneNext ln)) (st.R (laneNext (laneNext ln))) (st.R (lanePrev (laneNext ln))) stp (UInt64.ofNat (laneNext ln).val))
                  (st.L (lanePrev ln) ^^^ gate (st.R (lanePrev ln)) (st.R (laneNext (lanePrev ln))) (st.R (lanePrev (lanePrev ln))) stp (UInt64.ofNat (lanePrev ln).val))
                  stp (UInt64.ofNat (8 + ln.val)) = st.R ln := uint64_xor_cancel _ _
    have h1 : ∀ j : Fin 8,
      ((feistelRev gate (feistelFwd gate st stp) stp).R j) = st.R j := hR
    simp only [feistelRev, feistelFwd] at h1
    rw [h1 ln, h1 (laneNext ln), h1 (lanePrev ln)]
    exact uint64_xor_cancel _ _
  · exact hR

/-- **Single-Step Right Inverse**: `fwd (rev st stp) stp = st`, establishing a full algebraic bijection! -/
theorem feistel_fwd_rev (gate : GateFn) (st : FeistelState) (stp : UInt64) :
    feistelFwd gate (feistelRev gate st stp) stp = st := by
  have hL : ∀ ln : Fin 8, (feistelFwd gate (feistelRev gate st stp) stp).L ln = st.L ln := by
    intro ln
    simp only [feistelFwd, feistelRev]
    exact uint64_xor_cancel _ _
  apply FeistelState.ext
  · exact hL
  · intro ln
    have h1 : ∀ j : Fin 8,
      ((feistelFwd gate (feistelRev gate st stp) stp).L j) = st.L j := hL
    simp only [feistelFwd, feistelRev] at h1 ⊢
    rw [h1 ln, h1 (laneNext ln), h1 (lanePrev ln)]
    exact uint64_xor_cancel _ _

/-- Multi-step forward execution (`s = 0, 1, ..., n-1`, matching `run_exp1` in `resir_cc.om` L150-L152). -/
def feistelRun (gate : GateFn) : Nat → FeistelState → FeistelState
  | 0,     st => st
  | n + 1, st => feistelFwd gate (feistelRun gate n st) (UInt64.ofNat n)

/-- Multi-step backward unwinding (`s = n-1, ..., 0`, matching `run_exp1` and `bisect-back`). -/
def feistelUnwind (gate : GateFn) : Nat → FeistelState → FeistelState
  | 0,     st => st
  | n + 1, st => feistelUnwind gate n (feistelRev gate st (UInt64.ofNat n))

/-- **Multi-Step Exact Unwind Induction**: `∀ n st, unwind n (run n st) = st` for ALL `n : Nat` and ALL 128B states! -/
theorem feistel_multistep_unwind (gate : GateFn) (n : Nat) (st : FeistelState) :
    feistelUnwind gate n (feistelRun gate n st) = st := by
  induction n generalizing st with
  | zero => rfl
  | succ k ih =>
      simp only [feistelRun, feistelUnwind]
      rw [feistel_rev_fwd]
      exact ih st

/-- Bit-error metric: number of mismatched bit positions across all 16 x 64-bit = 1024 bits. -/
def pop64 (x : UInt64) : Nat :=
  (List.range 64).foldl (fun acc b => acc + if ((x >>> UInt64.ofNat b) &&& 1) == 1 then 1 else 0) 0

theorem pop64_zero : pop64 0 = 0 := by decide

def errBits (s1 s2 : FeistelState) : Nat :=
  (List.range 8).foldl (fun acc i =>
    if h : i < 8 then
      acc + pop64 (s1.L ⟨i, h⟩ ^^^ s2.L ⟨i, h⟩) + pop64 (s1.R ⟨i, h⟩ ^^^ s2.R ⟨i, h⟩)
    else acc) 0

theorem errBits_self (s : FeistelState) : errBits s s = 0 := by
  unfold errBits
  have hzero : ∀ x : UInt64, x ^^^ x = 0 := by
    intro x
    apply UInt64.eq_of_toBitVec_eq
    simp
  simp only [hzero, pop64_zero, Nat.add_zero]
  decide

/-- **Universal Zero Error Bits**: `err_bits = 0` for EVERY `n : Nat`, EVERY state, and EVERY gate (including `ttFeistelGate`). -/
theorem feistel_zero_err_bits (gate : GateFn) (n : Nat) (st : FeistelState) :
    errBits (feistelUnwind gate n (feistelRun gate n st)) st = 0 := by
  rw [feistel_multistep_unwind]
  exact errBits_self st

theorem omef01_concrete_zero_err_bits (n : Nat) (st : FeistelState) :
    errBits (feistelUnwind ttFeistelGate n (feistelRun ttFeistelGate n st)) st = 0 :=
  feistel_zero_err_bits ttFeistelGate n st

/-! ## 2. `SLAB_MUTABLE_ALARMED` (`resir_live.om` / `OMSP01`) State Machine -/

inductive SlabMode where
  | baseline       -- lv_disp[2] = 0
  | specialized    -- lv_disp[2] = 2 (active proved fast-path)
  | mutableAlarmed -- lv_disp[2] = 3 (`SLAB_MUTABLE_ALARMED` rolled back to baseline)
  deriving DecidableEq, Repr

structure ProofCert where
  proved          : Bool  -- `lv_get32 28 == 1` (`resir_live.om` L654)
  sealValid       : Bool  -- body + seal + weights + slab + witness SHA-256 checks (L662-L750)
  dualCheckErrBits : Nat  -- `lv_get64 56 == 0` & `lv_dual_check == 0` (L657, L743)
  deriving DecidableEq, Repr

structure LiveState where
  mode       : SlabMode
  activeSpec : Bool  -- `lv_disp[0] == 1`
  gen        : Nat   -- `lv_disp[1]`
  rollbacks  : Nat   -- `lv_disp[3]`
  deriving DecidableEq, Repr

def initLiveState : LiveState :=
  { mode := .baseline, activeSpec := false, gen := 0, rollbacks := 0 }

/-- Exact model of `lv_verify_and_hotswap` (`resir_live.om` L728-L754):
    permits hot-swap ONLY when `proved = true ∧ sealValid = true ∧ dualCheckErrBits = 0`; else refuses (`exit 78`). -/
def hotswap (st : LiveState) (cert : ProofCert) : Option LiveState :=
  if cert.proved && cert.sealValid && (cert.dualCheckErrBits == 0) then
    some { st with mode := .specialized, activeSpec := true, gen := st.gen + 1 }
  else
    none

theorem hotswap_requires_proof (st st' : LiveState) (cert : ProofCert)
    (h : hotswap st cert = some st') :
    cert.proved = true ∧ cert.sealValid = true ∧ cert.dualCheckErrBits = 0 ∧
    st'.activeSpec = true ∧ st'.mode = .specialized ∧ st'.gen = st.gen + 1 := by
  unfold hotswap at h
  split at h
  · rename_i hcond
    simp only [Option.some.injEq] at h
    subst h
    simp only [Bool.and_eq_true, beq_iff_eq] at hcond
    exact ⟨hcond.1.1, hcond.1.2, hcond.2, rfl, rfl, rfl⟩
  · simp at h

/-- Exact model of `lv_dispatch_exec` (`resir_live.om` L358-L374):
    if specialized and `x ∈ D`, runs specialized kernel; if `x ∉ D`, atomically rolls back to
    `SLAB_MUTABLE_ALARMED` baseline and runs reference kernel. -/
def dispatchExec {α β : Type} (refKernel specKernel : α → β) (inDomain : α → Bool)
    (st : LiveState) (x : α) : β × LiveState :=
  if st.activeSpec then
    if inDomain x then
      (specKernel x, st)
    else
      (refKernel x,
        { mode := .mutableAlarmed, activeSpec := false,
          gen := st.gen + 1, rollbacks := st.rollbacks + 1 })
  else
    (refKernel x, st)

/-- **Universal Exactness of `SLAB_MUTABLE_ALARMED`**:
    If `specKernel` is proved equivalent to `refKernel` on domain `D`, then for EVERY input `x`
    (both `x ∈ D` and `x ∉ D`) and EVERY state `st`, `dispatchExec` outputs `refKernel x` (`err_bits = 0` universally!). -/
theorem live_universal_exactness {α β : Type}
    (refKernel specKernel : α → β) (inDomain : α → Bool)
    (hEquiv : ∀ x, inDomain x = true → specKernel x = refKernel x)
    (st : LiveState) (x : α) :
    (dispatchExec refKernel specKernel inDomain st x).1 = refKernel x := by
  unfold dispatchExec
  cases st.activeSpec with
  | false => rfl
  | true =>
      cases hdom : inDomain x with
      | true => exact hEquiv x hdom
      | false => rfl

/-- Out-of-domain input on a specialized slab atomically disarms specialization and increments rollback counters. -/
theorem live_rollback_transitions_to_alarmed {α β : Type}
    (refKernel specKernel : α → β) (inDomain : α → Bool)
    (st : LiveState) (x : α)
    (hspec : st.activeSpec = true) (hout : inDomain x = false) :
    let st' := (dispatchExec refKernel specKernel inDomain st x).2
    st'.mode = .mutableAlarmed ∧
    st'.activeSpec = false ∧
    st'.gen = st.gen + 1 ∧
    st'.rollbacks = st.rollbacks + 1 := by
  simp [dispatchExec, hspec, hout]

/-- Concrete sparse zero-skip dot-product equivalence (`lv_kernel_specialized` = `lv_kernel_baseline`, `resir_live.om` L299-L334):
    skipping inactive lanes where `x i = 0` produces bit-identical sums! -/
def fullDot (x w : List Int) : Int :=
  match x, w with
  | xi :: xs, wi :: ws => xi * wi + fullDot xs ws
  | _, _               => 0

def sparseDot (mask : List Bool) (x w : List Int) : Int :=
  match mask, x, w with
  | m :: ms, xi :: xs, wi :: ws => (if m then xi * wi else 0) + sparseDot ms xs ws
  | _, _, _                     => 0

def respectsMask : List Bool → List Int → Prop
  | [], []           => True
  | m :: ms, xi :: xs => (m = false → xi = 0) ∧ respectsMask ms xs
  | _, _             => False

theorem sparse_dot_eq_full_dot (mask : List Bool) (x w : List Int)
    (hmask : respectsMask mask x) :
    sparseDot mask x w = fullDot x w := by
  induction mask generalizing x w with
  | nil =>
      cases x with
      | nil => simp [sparseDot, fullDot]
      | cons => simp [respectsMask] at hmask
  | cons m ms ih =>
      cases x with
      | nil => simp [respectsMask] at hmask
      | cons xi xs =>
          cases w with
          | nil => simp [sparseDot, fullDot]
          | cons wi ws =>
              obtain ⟨hm, hrest⟩ := hmask
              simp only [sparseDot, fullDot]
              rw [ih xs ws hrest]
              cases m with
              | true => simp
              | false =>
                  have hxi := hm rfl
                  simp [hxi]

/-! ## 3. Broken-Model Negative Controls (Proving Non-Vacuity) -/

/-- Negative control 1 (1-bit reverse Feistel mutant -> `OM-2` Trap 10 `exit 110`, `verify_mac.sh` 6.4):
    a mutated reverse step XORing 1 extra bit on lane 0 breaks exact unwinding (`errBits > 0`). -/
def mutatedFeistelRev (gate : GateFn) (st : FeistelState) (stp : UInt64) : FeistelState :=
  let s := feistelRev gate st stp
  { s with L := fun ln => if ln.val == 0 then s.L ln ^^^ 1 else s.L ln }

def zeroState : FeistelState := { L := fun _ => 0, R := fun _ => 0 }

theorem neg_mutated_rev_step_fails (gate : GateFn) :
    mutatedFeistelRev gate (feistelFwd gate zeroState 0) 0 ≠ zeroState ∧
    errBits (mutatedFeistelRev gate (feistelFwd gate zeroState 0) 0) zeroState = 1 := by
  have hrev := feistel_rev_fwd gate zeroState 0
  have hmut : mutatedFeistelRev gate (feistelFwd gate zeroState 0) 0 =
      { L := fun ln => if ln.val == 0 then 1 else 0, R := fun _ => 0 } := by
    unfold mutatedFeistelRev
    rw [hrev]
    apply FeistelState.ext
    · intro ln
      simp only [zeroState]
      cases h : (ln.val == 0) <;> simp
    · intro ln; rfl
  constructor
  · intro heq
    rw [hmut] at heq
    have h0 := congrArg (fun s => s.L ⟨0, by decide⟩) heq
    simp [zeroState] at h0
  · rw [hmut]
    decide

/-- Negative control 2 (`resir_live emit-unproved` -> `exit 78`):
    unproved certificate is refused by `hotswap`, whereas a broken `brokenHotswap` omitting `cert.proved`
    admits an unsound fast-path producing wrong output! -/
def unprovedCert : ProofCert := { proved := false, sealValid := true, dualCheckErrBits := 0 }

def brokenHotswap (st : LiveState) (cert : ProofCert) : Option LiveState :=
  if cert.sealValid then some { st with mode := .specialized, activeSpec := true, gen := st.gen + 1 }
  else none

theorem neg_unproved_hotswap_refused :
    hotswap initLiveState unprovedCert = none ∧
    ∃ stBad, brokenHotswap initLiveState unprovedCert = some stBad ∧
      (dispatchExec (fun x : Nat => x + 1) (fun x : Nat => x + 2) (fun _ => true) stBad 0).1 ≠ (0 + 1) := by
  refine ⟨by decide, ?_⟩
  refine ⟨{ mode := .specialized, activeSpec := true, gen := 1, rollbacks := 0 }, by decide, by decide⟩

end OmegaResir.ReversibleLive

#print axioms OmegaResir.ReversibleLive.FeistelState.ext
#print axioms OmegaResir.ReversibleLive.uint64_xor_cancel
#print axioms OmegaResir.ReversibleLive.feistel_rev_fwd
#print axioms OmegaResir.ReversibleLive.feistel_fwd_rev
#print axioms OmegaResir.ReversibleLive.feistel_multistep_unwind
#print axioms OmegaResir.ReversibleLive.pop64_zero
#print axioms OmegaResir.ReversibleLive.errBits_self
#print axioms OmegaResir.ReversibleLive.feistel_zero_err_bits
#print axioms OmegaResir.ReversibleLive.omef01_concrete_zero_err_bits
#print axioms OmegaResir.ReversibleLive.hotswap_requires_proof
#print axioms OmegaResir.ReversibleLive.live_universal_exactness
#print axioms OmegaResir.ReversibleLive.live_rollback_transitions_to_alarmed
#print axioms OmegaResir.ReversibleLive.sparse_dot_eq_full_dot
#print axioms OmegaResir.ReversibleLive.neg_mutated_rev_step_fails
#print axioms OmegaResir.ReversibleLive.neg_unproved_hotswap_refused
