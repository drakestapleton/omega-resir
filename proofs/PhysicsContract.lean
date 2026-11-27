/-!
# `PhysicsContract`: Formal Verification of `omega-resir` Zero-Swap, Anti-Underreporting, Auto-Tiling, 24-Chip Dictionary, and SI2 Pareto Solver

## Model-to-System Link (commit `d34a39ce`)
- `resir_cc.om`:
  - `rs_handle_op` (L1165-L1238): rejects `DRAM_LOAD` and `DRAM_STORE` inside `BEGIN_RESIDENT_LOOP` with `RS_ERR_SWAP` (`exit 71`).
  - `rs_align256` (L1569-L1571), `rs_weight_bytes` (L1573-L1591), `rs_derive_physics_nn` (L1670-L1690), `rs_derive_physics` (L1692-L1717): derives SMEM/register footprint from IR geometry and enforces `eff = max(explicit, derived)`.
  - `rs_negotiate_tile` (L1807-L1858): 8-step halving auto-tiling loop (`tm /= 2, tk /= 2` down to `max(subgroup, 8)`), then `eff_smem = max(explicit_smem, cand)`.
  - `rs_check_contract` (L1860-L1892) + `~/canon/omega-mv/seed/ng/target/target_desc.om` `tdCheckKernelContract` (L235-L258): enforces `req_smem ≤ chip_smem` (`TDK_ERR_SMEM`), `req_regs ≤ chip_ngpr` (`TDK_ERR_REGS`), `RS_ERR_CONTRACT` (`exit 72`).
- `chips.tsv` (L25-L48): all 24 concrete silicon profiles (`grace-x925` through `spirv-vulkan`).
- `resir_ores3.om`:
  - `o3_proved_err_q16` (L691-L708), `o3_quant_lat_mul` (L710-L730), `o3_quant_pwr_pct` (L732-L749), `o3_chip_base_mw` (L751-L766), `o3_chip_tp` (L768-L790), `o3_est_lat_us` (L792-L813).
  - `o3_cand_qm_at` (L815-L832): candidate order `[BF16, FP8, NVFP4, W4, TERNARY, BIT1]`.
  - `o3_eval_cand` (L834-L865), `o3_sp_is_better` (L943-L956), `o3_solve_physics` (L965-L1018): SI2 Pareto solver minimizing `(err_q16, est_lat_us)` lexicographically over feasible candidates; refuses with `RS_ERR_CONTRACT` (`exit 72`) when none feasible.
- Concrete program receipts checked against `programs/auto_tiled_transformer.ores`, `programs/bad_underreported_smem.ores`, `programs/ores3_pareto_edge.ores`, `programs/bad_impossible_physics.ores`, and `receipts/spark_ores03_contract.txt`.

Note: Lean is a verification oracle only (never in the runtime/product path). Proofs establish properties of this explicit model checked against commit `d34a39ce`.
-/

namespace OmegaResir.PhysicsContract

/-! ## 1. Zero-Swap Resident Loop Invariant (`resir_cc.om` L1165-L1238) -/

inductive ResirOp where
  | dramLoad
  | dramStore
  | rawPtr
  | matmulWave
  | leakyRcStep
  | nonlinearMux
  | rmsnorm
  | rope
  | gemmW4
  | gemmQuant
  | attentionGqa
  | swiglu
  | residualAdd
  | tokenEmbed
  | kvCacheStep
  | lmHeadArgmax
  deriving DecidableEq, Repr

def isSwapOp : ResirOp → Bool
  | .dramLoad  => true
  | .dramStore => true
  | _          => false

/-- Models `rs_handle_op` (L1170-L1177): rejects DRAM swaps (`exit 71`) and `RAW_PTR` (`exit 77`). -/
def admitLoopOp : ResirOp → Bool
  | .dramLoad  => false
  | .dramStore => false
  | .rawPtr    => false
  | _          => true

def admitLoop (ops : List ResirOp) : Bool :=
  ops.all admitLoopOp

theorem zero_swap_loop_invariant (ops : List ResirOp) (h : admitLoop ops = true) :
    ∀ op ∈ ops, isSwapOp op = false := by
  intro op hmem
  have hall : admitLoopOp op = true := List.all_eq_true.mp h op hmem
  cases op <;> simp_all [admitLoopOp, isSwapOp]

/-! ## 2. Anti-Underreporting `max(explicit, derived)` & Auto-Tiling (`resir_cc.om` L1569-L1892) -/

inductive QuantMode where
  | w4       -- 0
  | fp8      -- 1
  | bf16     -- 2
  | bit1     -- 3
  | nvfp4    -- 4
  | ternary  -- 5
  deriving DecidableEq, Repr

/-- Exact model of `rs_align256` (`resir_cc.om` L1569-L1571). -/
def align256 (v : Nat) : Nat := ((v + 255) / 256) * 256

/-- Exact model of `rs_weight_bytes` (`resir_cc.om` L1573-L1591). -/
def weightBytes (rows cols : Nat) (qm : QuantMode) : Nat :=
  let el := rows * cols
  match qm with
  | .w4      => (el + 1) / 2
  | .nvfp4   => (el + 1) / 2
  | .fp8     => el
  | .bf16    => el * 2
  | .bit1    => (el + 7) / 8
  | .ternary => (el + 4) / 5

/-- Anti-underreporting effective requirement (`resir_cc.om` L1707-L1716, L1844-L1855). -/
def effReq (explicit derived : Nat) : Nat := Nat.max explicit derived

theorem anti_underreport_ge_derived (explicit derived : Nat) :
    derived ≤ effReq explicit derived :=
  Nat.le_max_right explicit derived

theorem anti_underreport_ge_explicit (explicit derived : Nat) :
    explicit ≤ effReq explicit derived :=
  Nat.le_max_left explicit derived

/-- If `effReq explicit derived ≤ limit`, neither explicit nor derived can exceed `limit`. -/
theorem contract_fit_implies_both_fit (explicit derived limit : Nat)
    (h : effReq explicit derived ≤ limit) :
    explicit ≤ limit ∧ derived ≤ limit :=
  Nat.max_le.mp h

/-- Hardware profile row from `chips.tsv` (15 columns; numeric contract fields). -/
structure ChipSpec where
  id       : String
  exec     : Nat   -- 0=CPU scalar+SIMD, 1=GPU SIMT warp, 2=NPU systolic
  isa      : Nat
  ngpr     : Nat
  smem     : Nat
  subgroup : Nat
  mma      : Nat
  feat     : Nat
  deriving DecidableEq, Repr

/-- Concrete 24-chip dictionary copied verbatim from `chips.tsv` L25-L48 at `d34a39ce`. -/
def chips24 (i : Fin 24) : ChipSpec :=
  match i.val with
  | 0  => { id := "grace-x925",        exec := 0, isa := 1,  ngpr := 30,  smem := 0,      subgroup := 4,  mma := 4,   feat := 399 }
  | 1  => { id := "grace-a725",        exec := 0, isa := 1,  ngpr := 30,  smem := 0,      subgroup := 4,  mma := 4,   feat := 399 }
  | 2  => { id := "apple-m",           exec := 0, isa := 1,  ngpr := 29,  smem := 0,      subgroup := 4,  mma := 260, feat := 399 }
  | 3  => { id := "arm-linux-a64",     exec := 0, isa := 1,  ngpr := 30,  smem := 0,      subgroup := 4,  mma := 4,   feat := 399 }
  | 4  => { id := "qualcomm-oryon",    exec := 0, isa := 1,  ngpr := 30,  smem := 0,      subgroup := 4,  mma := 4,   feat := 399 }
  | 5  => { id := "intel-x64",         exec := 0, isa := 2,  ngpr := 15,  smem := 0,      subgroup := 8,  mma := 0,   feat := 1049489 }
  | 6  => { id := "intel-xeon-avx512", exec := 0, isa := 2,  ngpr := 15,  smem := 0,      subgroup := 16, mma := 8,   feat := 1049529 }
  | 7  => { id := "amd-zen5",          exec := 0, isa := 2,  ngpr := 15,  smem := 0,      subgroup := 16, mma := 0,   feat := 1049529 }
  | 8  => { id := "x64-linux",         exec := 0, isa := 2,  ngpr := 15,  smem := 0,      subgroup := 8,  mma := 0,   feat := 1049489 }
  | 9  => { id := "rv64-rvv",          exec := 0, isa := 3,  ngpr := 30,  smem := 0,      subgroup := 8,  mma := 0,   feat := 65 }
  | 10 => { id := "cortex-m55",        exec := 0, isa := 4,  ngpr := 12,  smem := 65536,  subgroup := 4,  mma := 0,   feat := 3 }
  | 11 => { id := "ethos-u55",         exec := 2, isa := 17, ngpr := 8,   smem := 65536,  subgroup := 16, mma := 0,   feat := 2 }
  | 12 => { id := "sm121",             exec := 1, isa := 16, ngpr := 64,  smem := 101376, subgroup := 32, mma := 19,  feat := 31753 }
  | 13 => { id := "apu-gb10",          exec := 1, isa := 16, ngpr := 64,  smem := 101376, subgroup := 32, mma := 23,  feat := 31759 }
  | 14 => { id := "spark-ring",        exec := 1, isa := 16, ngpr := 64,  smem := 101376, subgroup := 32, mma := 23,  feat := 31759 }
  | 15 => { id := "rtx5090",           exec := 1, isa := 18, ngpr := 64,  smem := 101376, subgroup := 32, mma := 19,  feat := 15369 }
  | 16 => { id := "h100-sxm",          exec := 1, isa := 24, ngpr := 64,  smem := 232448, subgroup := 32, mma := 3,   feat := 3081 }
  | 17 => { id := "intel-xe2",         exec := 1, isa := 21, ngpr := 128, smem := 131072, subgroup := 16, mma := 128, feat := 393225 }
  | 18 => { id := "intel-xe3-ptl",     exec := 1, isa := 22, ngpr := 128, smem := 131072, subgroup := 16, mma := 128, feat := 393225 }
  | 19 => { id := "amd-mi300x",        exec := 1, isa := 19, ngpr := 104, smem := 65536,  subgroup := 64, mma := 32,  feat := 33801 }
  | 20 => { id := "amd-strix-halo",    exec := 1, isa := 20, ngpr := 106, smem := 65536,  subgroup := 32, mma := 64,  feat := 65545 }
  | 21 => { id := "amd-rdna4",         exec := 1, isa := 23, ngpr := 106, smem := 65536,  subgroup := 32, mma := 64,  feat := 65545 }
  | 22 => { id := "wasm-universal",    exec := 0, isa := 32, ngpr := 64,  smem := 65536,  subgroup := 1,  mma := 0,   feat := 524288 }
  | _  => { id := "spirv-vulkan",      exec := 1, isa := 32, ngpr := 64,  smem := 32768,  subgroup := 32, mma := 0,   feat := 786441 }

def chipGraceX925   : ChipSpec := chips24 ⟨0,  by decide⟩
def chipSm121       : ChipSpec := chips24 ⟨12, by decide⟩
def chipStrixHalo   : ChipSpec := chips24 ⟨20, by decide⟩

theorem chips24_all_positive_gpr : ∀ i : Fin 24, 0 < (chips24 i).ngpr := by decide

theorem chips24_all_positive_subgroup : ∀ i : Fin 24, 0 < (chips24 i).subgroup := by decide

theorem chips24_gpu_npu_have_smem : ∀ i : Fin 24, (chips24 i).exec ≠ 0 → 0 < (chips24 i).smem := by
  decide

/-- Exact model of the 8-step halving loop in `rs_negotiate_tile` (`resir_cc.om` L1826-L1842). -/
def tileLoop (baseSm csm subgFloor : Nat) (qm : QuantMode) : Nat → Nat → Nat → Nat × Bool
  | 0,     tm, tk => (align256 (baseSm + 7 * weightBytes tm tk qm), false)
  | n + 1, tm, tk =>
      let cand := align256 (baseSm + 7 * weightBytes tm tk qm)
      if cand ≤ csm then
        (cand, true)
      else if tm ≤ subgFloor then
        (cand, false)
      else
        tileLoop baseSm csm subgFloor qm n (tm / 2) (tk / 2)

theorem tileLoop_tiled_fits (baseSm csm subgFloor : Nat) (qm : QuantMode)
    (steps tm tk : Nat) :
    (tileLoop baseSm csm subgFloor qm steps tm tk).2 = true →
    (tileLoop baseSm csm subgFloor qm steps tm tk).1 ≤ csm := by
  induction steps generalizing tm tk with
  | zero =>
      simp [tileLoop]
  | succ n ih =>
      simp only [tileLoop]
      split
      · rename_i hle
        intro _
        exact hle
      · split
        · simp
        · exact ih (tm / 2) (tk / 2)

/-- Models `rs_negotiate_tile` SMEM negotiation (`resir_cc.om` L1815-L1848). -/
def negotiateSmem (chip : ChipSpec) (irVer hidden baseSm dsm explicitSm : Nat) (qm : QuantMode) :
    Nat × Bool :=
  let (negSm, tiled) :=
    if irVer ≥ 2 ∧ chip.smem > 0 ∧ dsm > chip.smem then
      let subgFloor := if chip.subgroup < 8 then 8 else chip.subgroup
      tileLoop baseSm chip.smem subgFloor qm 8 hidden hidden
    else
      (dsm, false)
  (effReq explicitSm negSm, tiled)

/-- Models `rs_check_contract` + `tdCheckKernelContract` SMEM & GPR checks (`resir_cc.om` L1860-L1892). -/
def hwContractOk (chip : ChipSpec) (effSm effRegs : Nat) : Bool :=
  let smOk := if chip.exec == 0 ∧ chip.smem == 0 then true else decide (effSm ≤ chip.smem)
  smOk && decide (effRegs ≤ chip.ngpr)

theorem hwContractOk_implies_limits (chip : ChipSpec) (explicitSm negSm explicitRegs derivedRegs : Nat)
    (h : hwContractOk chip (effReq explicitSm negSm) (effReq explicitRegs derivedRegs) = true) :
    (chip.smem > 0 → explicitSm ≤ chip.smem ∧ negSm ≤ chip.smem) ∧
    (explicitRegs ≤ chip.ngpr ∧ derivedRegs ≤ chip.ngpr) := by
  unfold hwContractOk at h
  simp only [Bool.and_eq_true, decide_eq_true_eq] at h
  obtain ⟨hsm, hrg⟩ := h
  constructor
  · intro hpos
    have hnot : ¬ (chip.exec == 0 ∧ chip.smem == 0) := by
      intro ⟨_, hzero⟩
      simp at hzero
      omega
    simp only [hnot, ↓reduceIte, decide_eq_true_eq] at hsm
    exact contract_fit_implies_both_fit explicitSm negSm chip.smem hsm
  · exact contract_fit_implies_both_fit explicitRegs derivedRegs chip.ngpr hrg

/-- Concrete verification matching `receipts/spark_ores03_contract.txt` L2-L12 (`auto_tiled_transformer`). -/
theorem auto_tiled_transformer_sm121_exact :
    let act := 8 * 256 * 8
    let kvb := 2 * 4 * 256 * 8
    let baseSm := act + kvb
    let dsm := align256 (baseSm + 7 * weightBytes 256 256 .w4)
    negotiateSmem chipSm121 2 256 baseSm dsm 0 .w4 = (90112, true) ∧
    hwContractOk chipSm121 90112 30 = true := by
  decide

theorem auto_tiled_transformer_strix_halo_exact :
    let act := 8 * 256 * 8
    let kvb := 2 * 4 * 256 * 8
    let baseSm := act + kvb
    let dsm := align256 (baseSm + 7 * weightBytes 256 256 .w4)
    negotiateSmem chipStrixHalo 2 256 baseSm dsm 0 .w4 = (47104, true) ∧
    hwContractOk chipStrixHalo 47104 30 = true := by
  decide

/-! ## 3. Pillar 3 SI2 Pareto Realization Solver (`resir_ores3.om` L691-L1018) -/

structure Ores3Spec where
  irVer        : Nat
  layers       : Nat
  hidden       : Nat
  heads        : Nat
  kvSlots      : Nat
  vocab        : Nat
  maxTokens    : Nat
  explicitSmem : Nat
  explicitRegs : Nat
  derivedRegs  : QuantMode → Nat

structure Si2Budget where
  powerMw   : Nat   -- 0 = unconstrained (`resir_ores3.om` L857)
  deadlineUs : Nat  -- 0 = unconstrained (`resir_ores3.om` L854)
  maxErrQ16 : Nat
  hasMaxErr : Bool  -- `rs_si2[4] == 1` (`resir_ores3.om` L851)

/-- Exact model of `o3_proved_err_q16` (`resir_ores3.om` L691-L708). -/
def provedErrQ16 : QuantMode → Nat
  | .bf16    => 256
  | .fp8     => 1024
  | .nvfp4   => 2560
  | .w4      => 3072
  | .ternary => 4608
  | .bit1    => 8192

/-- Exact model of `o3_quant_lat_mul` (`resir_ores3.om` L710-L730). -/
def quantLatMul (chip : ChipSpec) : QuantMode → Nat
  | .bf16    => 16
  | .fp8     => 9
  | .nvfp4   => if (chip.mma &&& 16) ≠ 0 then 3 else 5
  | .w4      => 6
  | .ternary => 4
  | .bit1    => 2

/-- Exact model of `o3_quant_pwr_pct` (`resir_ores3.om` L732-L749). -/
def quantPwrPct : QuantMode → Nat
  | .bf16    => 100
  | .fp8     => 75
  | .nvfp4   => 52
  | .w4      => 55
  | .ternary => 38
  | .bit1    => 25

/-- Exact model of `o3_chip_base_mw` (`resir_ores3.om` L751-L766). -/
def chipBaseMw (chip : ChipSpec) : Nat :=
  if chip.exec == 2 then 2000
  else if chip.exec == 0 then
    if chip.smem > 0 then 1500 else 15000
  else if chip.smem ≥ 131072 then 50000
  else 45000

/-- Exact model of `o3_chip_tp` (`resir_ores3.om` L768-L790). -/
def chipTp (chip : ChipSpec) : Nat :=
  let sg := if chip.subgroup == 0 then 1 else chip.subgroup
  if chip.exec == 1 then
    sg * 4 + (if chip.mma > 0 then 64 else 0)
  else if chip.exec == 2 then
    sg * 2
  else
    sg * 2 + (if chip.mma > 0 then 8 else 0)

/-- Exact model of `o3_est_lat_us` (`resir_ores3.om` L792-L813). -/
def estLatUs (chip : ChipSpec) (ir : Ores3Spec) (qm : QuantMode) : Nat :=
  let kvs := if ir.kvSlots == 0 then 4 else ir.kvSlots
  let mtk := if ir.maxTokens == 0 then 1 else ir.maxTokens
  let w1 := ir.layers * (7 * (ir.hidden * ir.hidden) + 4 * (kvs * ir.hidden))
  let w2 := ir.vocab * ir.hidden
  let work := (w1 + w2) * mtk
  let lm := quantLatMul chip qm
  let tp := chipTp chip
  let us := (work * lm) / (tp * 100)
  if us == 0 then 1 else us

/-- Exact model of `est_pwr` in `o3_eval_cand` (`resir_ores3.om` L840). -/
def estPwrMw (chip : ChipSpec) (qm : QuantMode) : Nat :=
  (chipBaseMw chip * quantPwrPct qm) / 100

/-- Derived SMEM + auto-tiling hardware contract check for a candidate quantization mode. -/
def candHwOk (chip : ChipSpec) (ir : Ores3Spec) (qm : QuantMode) : Bool :=
  let kvs := if ir.kvSlots == 0 then 4 else ir.kvSlots
  let act := 8 * (ir.hidden * 8)
  let kvb := if ir.irVer == 3 then ir.layers * (2 * (kvs * (ir.hidden * 4)))
             else 2 * (kvs * (ir.hidden * 8))
  let baseSm := act + kvb
  let dsm := align256 (baseSm + 7 * weightBytes ir.hidden ir.hidden qm)
  let effSm := (negotiateSmem chip ir.irVer ir.hidden baseSm dsm ir.explicitSmem qm).1
  let effRg := effReq ir.explicitRegs (ir.derivedRegs qm)
  hwContractOk chip effSm effRg

/-- Feasibility predicate matching `o3_eval_cand` returning `st = 0` (`resir_ores3.om` L847-L864). -/
def isFeasible (chip : ChipSpec) (ir : Ores3Spec) (b : Si2Budget) (qm : QuantMode) : Bool :=
  candHwOk chip ir qm &&
  (!b.hasMaxErr || decide (provedErrQ16 qm ≤ b.maxErrQ16)) &&
  (b.deadlineUs == 0 || decide (estLatUs chip ir qm ≤ b.deadlineUs)) &&
  (b.powerMw == 0 || decide (estPwrMw chip qm ≤ b.powerMw))

/-- Strict lexicographic Pareto preference `o3_sp_is_better` (`resir_ores3.om` L943-L956). -/
def paretoLt (chip : ChipSpec) (ir : Ores3Spec) (a b : QuantMode) : Bool :=
  decide (provedErrQ16 a < provedErrQ16 b) ||
  (decide (provedErrQ16 a = provedErrQ16 b) && decide (estLatUs chip ir a < estLatUs chip ir b))

/-- Non-strict lexicographic Pareto dominance `a ≼ b`. -/
def paretoLe (chip : ChipSpec) (ir : Ores3Spec) (a b : QuantMode) : Prop :=
  provedErrQ16 a < provedErrQ16 b ∨
  (provedErrQ16 a = provedErrQ16 b ∧ estLatUs chip ir a ≤ estLatUs chip ir b)

theorem paretoLe_refl (chip : ChipSpec) (ir : Ores3Spec) (a : QuantMode) :
    paretoLe chip ir a a :=
  Or.inr ⟨rfl, Nat.le_refl _⟩

theorem paretoLe_trans (chip : ChipSpec) (ir : Ores3Spec) {a b c : QuantMode}
    (h1 : paretoLe chip ir a b) (h2 : paretoLe chip ir b c) :
    paretoLe chip ir a c := by
  unfold paretoLe at *
  rcases h1 with h1 | ⟨he1, hl1⟩ <;> rcases h2 with h2 | ⟨he2, hl2⟩
  · left; omega
  · left; omega
  · left; omega
  · right; exact ⟨he1.trans he2, Nat.le_trans hl1 hl2⟩

theorem paretoLe_of_lt (chip : ChipSpec) (ir : Ores3Spec) {a b : QuantMode}
    (h : paretoLt chip ir a b = true) : paretoLe chip ir a b := by
  unfold paretoLt at h
  unfold paretoLe
  simp only [Bool.or_eq_true, Bool.and_eq_true, decide_eq_true_eq] at h
  rcases h with h | ⟨he, hl⟩
  · exact Or.inl h
  · exact Or.inr ⟨he, Nat.le_of_lt hl⟩

theorem paretoLe_of_not_lt (chip : ChipSpec) (ir : Ores3Spec) {a b : QuantMode}
    (h : paretoLt chip ir b a = false) : paretoLe chip ir a b := by
  unfold paretoLt at h
  unfold paretoLe
  simp only [Bool.or_eq_false_iff, Bool.and_eq_false_iff, decide_eq_false_iff_not] at h
  obtain ⟨h1, h2⟩ := h
  by_cases he : provedErrQ16 a = provedErrQ16 b
  · right
    refine ⟨he, ?_⟩
    rcases h2 with hne | hnl
    · exact absurd he.symm hne
    · omega
  · left; omega

/-- Candidate evaluation order `o3_cand_qm_at` (`resir_ores3.om` L815-L832). -/
def candOrder : List QuantMode := [.bf16, .fp8, .nvfp4, .w4, .ternary, .bit1]

/-- Exact fold of `o3_solve_physics` (`resir_ores3.om` L984-L993). -/
def solveStep (chip : ChipSpec) (ir : Ores3Spec) (b : Si2Budget)
    (best : Option QuantMode) (qm : QuantMode) : Option QuantMode :=
  if isFeasible chip ir b qm then
    match best with
    | none => some qm
    | some cur => if paretoLt chip ir qm cur then some qm else some cur
  else
    best

def solveParetoList (chip : ChipSpec) (ir : Ores3Spec) (b : Si2Budget)
    (cands : List QuantMode) : Option QuantMode :=
  cands.foldl (solveStep chip ir b) none

def solvePareto (chip : ChipSpec) (ir : Ores3Spec) (b : Si2Budget) : Option QuantMode :=
  solveParetoList chip ir b candOrder

private theorem foldl_solveStep_inv (chip : ChipSpec) (ir : Ores3Spec) (b : Si2Budget)
    (cands : List QuantMode) (init : Option QuantMode)
    (hinit_feas : ∀ q, init = some q → isFeasible chip ir b q = true)
    (hinit_opt : ∀ q, init = some q → ∀ r, init = some r → paretoLe chip ir q r) :
    match cands.foldl (solveStep chip ir b) init with
    | none => init = none ∧ ∀ c ∈ cands, isFeasible chip ir b c = false
    | some best =>
        isFeasible chip ir b best = true ∧
        (∀ q, init = some q → paretoLe chip ir best q) ∧
        (∀ c ∈ cands, isFeasible chip ir b c = true → paretoLe chip ir best c) := by
  induction cands generalizing init with
  | nil =>
      cases init with
      | none => simp
      | some q =>
          simp only [List.foldl_nil]
          refine ⟨hinit_feas q rfl, ?_, ?_⟩
          · intro r hr; cases hr; exact paretoLe_refl chip ir q
          · intro c hc; cases hc
  | cons x xs ih =>
      simp only [List.foldl_cons]
      have hstep_feas : ∀ q, solveStep chip ir b init x = some q → isFeasible chip ir b q = true := by
        intro q hq
        unfold solveStep at hq
        split at hq
        · rename_i hfx
          cases init with
          | none => simp at hq; subst hq; exact hfx
          | some cur =>
              simp only at hq
              split at hq
              · simp at hq; subst hq; exact hfx
              · simp at hq; subst hq; exact hinit_feas cur rfl
        · exact hinit_feas q hq
      have hstep_opt : ∀ q, solveStep chip ir b init x = some q → ∀ r, solveStep chip ir b init x = some r → paretoLe chip ir q r := by
        intro q hq r hr
        rw [hq] at hr; cases hr; exact paretoLe_refl chip ir q
      have hrec := ih (solveStep chip ir b init x) hstep_feas hstep_opt
      cases hfold : xs.foldl (solveStep chip ir b) (solveStep chip ir b init x) with
      | none =>
          rw [hfold] at hrec
          obtain ⟨hstep_none, hxs_infeas⟩ := hrec
          unfold solveStep at hstep_none
          split at hstep_none
          · cases init <;> simp at hstep_none
            rename_i cur
            split at hstep_none <;> simp at hstep_none
          · rename_i hfx
            have hfx_false : isFeasible chip ir b x = false := by
              cases h : isFeasible chip ir b x <;> simp_all
            refine ⟨hstep_none, ?_⟩
            intro c hc
            rcases List.mem_cons.mp hc with rfl | hmem
            · exact hfx_false
            · exact hxs_infeas c hmem
      | some best =>
          rw [hfold] at hrec
          obtain ⟨hbest_feas, hbest_le_step, hbest_le_xs⟩ := hrec
          refine ⟨hbest_feas, ?_, ?_⟩
          · intro q hq
            unfold solveStep at hbest_le_step
            simp only [hq] at hbest_le_step
            split at hbest_le_step
            · split at hbest_le_step
              · rename_i hlt
                exact paretoLe_trans chip ir (hbest_le_step x rfl) (paretoLe_of_lt chip ir hlt)
              · exact hbest_le_step q rfl
            · exact hbest_le_step q rfl
          · intro c hc hfc
            rcases List.mem_cons.mp hc with rfl | hmem
            · unfold solveStep at hbest_le_step
              simp only [hfc, ↓reduceIte] at hbest_le_step
              cases init with
              | none => exact hbest_le_step c rfl
              | some cur =>
                  simp only at hbest_le_step
                  split at hbest_le_step
                  · exact hbest_le_step c rfl
                  · rename_i hnotlt
                    have hltf : paretoLt chip ir c cur = false := by
                      cases h : paretoLt chip ir c cur <;> simp_all
                    exact paretoLe_trans chip ir (hbest_le_step cur rfl) (paretoLe_of_not_lt chip ir hltf)
            · exact hbest_le_xs c hmem hfc

/-- **SI2 Pareto Soundness**: any selected realization satisfies hardware contract + all active SI2 bounds. -/
theorem pareto_sound (chip : ChipSpec) (ir : Ores3Spec) (b : Si2Budget) (q : QuantMode)
    (h : solvePareto chip ir b = some q) :
    candHwOk chip ir q = true ∧
    (b.hasMaxErr = true → provedErrQ16 q ≤ b.maxErrQ16) ∧
    (b.deadlineUs > 0 → estLatUs chip ir q ≤ b.deadlineUs) ∧
    (b.powerMw > 0 → estPwrMw chip q ≤ b.powerMw) := by
  have hinv := foldl_solveStep_inv chip ir b candOrder none (by simp) (by simp)
  unfold solvePareto solveParetoList at h
  rw [h] at hinv
  have hfeas := hinv.1
  unfold isFeasible at hfeas
  simp only [Bool.and_eq_true, Bool.or_eq_true, Bool.not_eq_true', beq_iff_eq,
    decide_eq_true_eq] at hfeas
  obtain ⟨⟨⟨hhw, herr⟩, hlat⟩, hpwr⟩ := hfeas
  refine ⟨hhw, ?_, ?_, ?_⟩
  · intro he
    rcases herr with hne | hle
    · simp [he] at hne
    · exact hle
  · intro hd
    rcases hlat with hz | hle
    · omega
    · exact hle
  · intro hp
    rcases hpwr with hz | hle
    · omega
    · exact hle

/-- **SI2 Pareto Optimality**: selected realization dominates every feasible candidate in `(err_q16, est_lat_us)`. -/
theorem pareto_optimal (chip : ChipSpec) (ir : Ores3Spec) (b : Si2Budget) (q : QuantMode)
    (h : solvePareto chip ir b = some q) :
    ∀ c ∈ candOrder, isFeasible chip ir b c = true → paretoLe chip ir q c := by
  have hinv := foldl_solveStep_inv chip ir b candOrder none (by simp) (by simp)
  unfold solvePareto solveParetoList at h
  rw [h] at hinv
  exact hinv.2.2

/-- **SI2 Infeasibility Refusal (`exit 72`)**: solver refuses iff no candidate is feasible. -/
theorem pareto_infeasible_refuses (chip : ChipSpec) (ir : Ores3Spec) (b : Si2Budget) :
    solvePareto chip ir b = none ↔ ∀ c ∈ candOrder, isFeasible chip ir b c = false := by
  have hinv := foldl_solveStep_inv chip ir b candOrder none (by simp) (by simp)
  unfold solvePareto solveParetoList
  cases h : candOrder.foldl (solveStep chip ir b) none with
  | none =>
      rw [h] at hinv
      exact ⟨fun _ => hinv.2, fun _ => rfl⟩
  | some q =>
      rw [h] at hinv
      constructor
      · intro hc; simp at hc
      · intro hall
        have hq_mem : q ∈ candOrder := by
          -- Every QuantMode is in candOrder
          cases q <;> decide
        have h1 := hinv.1
        have h2 := hall q hq_mem
        rw [h1] at h2; simp at h2

/-- Concrete match with `receipts/spark_ores03_contract.txt` L13-L30 (`programs/ores3_pareto_edge.ores`). -/
def paretoEdgeIr : Ores3Spec :=
  { irVer := 3, layers := 2, hidden := 32, heads := 4, kvSlots := 16, vocab := 64, maxTokens := 8,
    explicitSmem := 0, explicitRegs := 0,
    derivedRegs := fun qm => if qm == .bf16 then 44 else 36 }

def paretoEdgeBudget : Si2Budget :=
  { powerMw := 20000, deadlineUs := 2000, maxErrQ16 := 5000, hasMaxErr := true }

theorem pareto_edge_sm121_selects_ternary :
    solvePareto chipSm121 paretoEdgeIr paretoEdgeBudget = some .ternary ∧
    provedErrQ16 .ternary = 4608 ∧
    estLatUs chipSm121 paretoEdgeIr .ternary = 34 ∧
    estPwrMw chipSm121 .ternary = 17100 := by
  decide

theorem pareto_edge_grace_selects_bf16 :
    solvePareto chipGraceX925 { paretoEdgeIr with derivedRegs := fun _ => 12 } paretoEdgeBudget = some .bf16 ∧
    provedErrQ16 .bf16 = 256 ∧
    estLatUs chipGraceX925 paretoEdgeIr .bf16 = 1638 ∧
    estPwrMw chipGraceX925 .bf16 = 15000 := by
  decide

/-! ## 4. Broken-Model Negative Controls (Proving Non-Vacuity) -/

/-- Broken swap checker that forgets `dramStore`. -/
def brokenAdmitLoopOp : ResirOp → Bool
  | .dramLoad => false
  | .rawPtr   => false
  | _         => true

def brokenAdmitLoop (ops : List ResirOp) : Bool :=
  ops.all brokenAdmitLoopOp

/-- Negative control 1: broken swap checker admits `DRAM_STORE`, violating zero-swap! -/
theorem neg_broken_swap_checker_violates_invariant :
    ¬ (∀ ops, brokenAdmitLoop ops = true → ∀ op ∈ ops, isSwapOp op = false) := by
  intro h
  have h1 := h [.dramStore] (by decide) .dramStore (by simp)
  simp [isSwapOp] at h1

/-- Broken under-reporting checker that trusts explicit `REQ_SMEM` without `max(explicit, derived)`. -/
def brokenEffReq (explicit _derived : Nat) : Nat := explicit

/-- Negative control 2 (`programs/bad_underreported_smem.ores`): trusting explicit SMEM admits overflow,
    whereas real `effReq` refuses it on `sm121` (`101376 B`). -/
theorem neg_broken_underreport_admits_overflow :
    let explicitSm := 1024
    let derivedSm  := 262144
    hwContractOk chipSm121 (brokenEffReq explicitSm derivedSm) 30 = true ∧
    hwContractOk chipSm121 (effReq explicitSm derivedSm) 30 = false := by
  decide

/-- Negative control 3 (`programs/bad_impossible_physics.ores`): impossible SI2 triple refused (`exit 72`). -/
def impossibleBudget : Si2Budget :=
  { powerMw := 10000, deadlineUs := 50, maxErrQ16 := 512, hasMaxErr := true }

theorem neg_impossible_physics_refused :
    solvePareto chipSm121 paretoEdgeIr impossibleBudget = none := by
  decide

end OmegaResir.PhysicsContract

#print axioms OmegaResir.PhysicsContract.zero_swap_loop_invariant
#print axioms OmegaResir.PhysicsContract.anti_underreport_ge_derived
#print axioms OmegaResir.PhysicsContract.anti_underreport_ge_explicit
#print axioms OmegaResir.PhysicsContract.contract_fit_implies_both_fit
#print axioms OmegaResir.PhysicsContract.chips24_all_positive_gpr
#print axioms OmegaResir.PhysicsContract.chips24_all_positive_subgroup
#print axioms OmegaResir.PhysicsContract.chips24_gpu_npu_have_smem
#print axioms OmegaResir.PhysicsContract.tileLoop_tiled_fits
#print axioms OmegaResir.PhysicsContract.hwContractOk_implies_limits
#print axioms OmegaResir.PhysicsContract.auto_tiled_transformer_sm121_exact
#print axioms OmegaResir.PhysicsContract.auto_tiled_transformer_strix_halo_exact
#print axioms OmegaResir.PhysicsContract.paretoLe_refl
#print axioms OmegaResir.PhysicsContract.paretoLe_trans
#print axioms OmegaResir.PhysicsContract.paretoLe_of_lt
#print axioms OmegaResir.PhysicsContract.paretoLe_of_not_lt
#print axioms OmegaResir.PhysicsContract.pareto_sound
#print axioms OmegaResir.PhysicsContract.pareto_optimal
#print axioms OmegaResir.PhysicsContract.pareto_infeasible_refuses
#print axioms OmegaResir.PhysicsContract.pareto_edge_sm121_selects_ternary
#print axioms OmegaResir.PhysicsContract.pareto_edge_grace_selects_bf16
#print axioms OmegaResir.PhysicsContract.neg_broken_swap_checker_violates_invariant
#print axioms OmegaResir.PhysicsContract.neg_broken_underreport_admits_overflow
#print axioms OmegaResir.PhysicsContract.neg_impossible_physics_refused
