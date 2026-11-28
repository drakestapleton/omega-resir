import OmxTernary

/-!
# `ResidentMathPhys`: Formal Safety Proofs for Direct-to-the-Metal L2-Resident Math & Physics Engine

## Model-to-System Link
- `resir_helix_pack.om` (`OMWT01` W4 & OMX 5-trits/byte Ternary quantization of 16-layer 30.0M Math & Physics Helix, `HP_L2_BYTES = 25165824`, `HP_ERR_OMWT = 76`, `HP_ERR_SP2 = 61`).
- `programs/mathphys_resident_ternary.ores` (`QUANT TERNARY`, `POWER_MW 40000`, `loop_ldg = 0`).
- `programs/mathphys_resident_w4.ores` (`QUANT W4`, `POWER_MW 75000`, `loop_ldg = 0`).
- `OmxTernary.lean`: exact bijection `(Fin 5 → Trit) ≃ Fin 243`.

Zero `sorry`, zero `native_decide`, standard core axioms only, plus explicit broken-model negative controls.
-/

namespace OmegaResir.ResidentMathPhys

open OmegaResir.OmxTernary

/-! ## 1. Hardware & Model Geometry Constants (DGX Spark GB10 + 16L 30.0M Helix) -/

def gb10L2Bytes : Nat := 24 * 1024 * 1024 -- 25,165,824 B (24 MiB on-die GPU L2)
def wattCbfLimitMw : Nat := 80000        -- 80.0 W hard WattCBF envelope (< 88-92 W Spark cutoff)

/-- OMX 5-trits/byte row byte size: 2-byte scale + ceil(cols / 5). -/
def omxRowBytes (cols : Nat) : Nat := 2 + (cols + 4) / 5

/-- W4 / NVFP4 row byte size: 2-byte scale + ceil(cols / 2). -/
def w4RowBytes (cols : Nat) : Nat := 2 + (cols + 1) / 2

/-- Matrix payload bytes for an L-layer Helix model (`V=4096, D=384, F=1536`). -/
def helixMatrixBytes (rowFn : Nat → Nat) (L : Nat) : Nat :=
  4096 * rowFn 384 + L * (4 * 384 * rowFn 384 + 1536 * rowFn 384 + 384 * rowFn 1536)

def helix16OmxTernaryBytes : Nat := helixMatrixBytes omxRowBytes 16
def helix16W4Bytes : Nat := helixMatrixBytes w4RowBytes 16

/-- `OLLMSP02` W4 crystal size (`F=64, D=384`: 80B hdr + D*8 centroid + F*D/2 W4 + F*D/32*2 scales). -/
def crystalF64D384W4Bytes : Nat := 80 + 384 * 8 + (64 * 384) / 2 + ((64 * 384) / 32) * 2

/-- Exact byte identities matching WolframLanguageEvaluator & `resir_helix_pack.om`. -/
theorem helix16_omx_ternary_exact : helix16OmxTernaryBytes = 6111232 := by
  unfold helix16OmxTernaryBytes helixMatrixBytes omxRowBytes
  omega

theorem helix16_w4_exact : helix16W4Bytes = 15060992 := by
  unfold helix16W4Bytes helixMatrixBytes w4RowBytes
  omega

theorem crystal_w4_exact : crystalF64D384W4Bytes = 16976 := by
  unfold crystalF64D384W4Bytes
  omega

/-! ## 2. L2 Cache Residency Invariants -/

def L2Fits (bytes : Nat) : Prop := bytes ≤ gb10L2Bytes

/-- Theorem 1a: The entire 16-layer 30.0M Math & Physics Helix (OMX Ternary) plus up to `1,122`
    co-resident `OLLMSP02` W4 crystals fits strictly inside GB10's 24 MiB on-die L2 cache. -/
theorem helix16_ternary_l2_resident (k : Nat) (hk : k ≤ 1122) :
    L2Fits (helix16OmxTernaryBytes + k * crystalF64D384W4Bytes) := by
  unfold L2Fits gb10L2Bytes
  rw [helix16_omx_ternary_exact, crystal_w4_exact]
  omega

/-- Theorem 1b: The entire 16-layer 30.0M Math & Physics Helix (`W4` precision profile)
    plus `256` co-resident `OLLMSP02` W4 crystals fits strictly inside GB10's 24 MiB L2 cache. -/
theorem helix16_w4_with_256_crystals_l2_resident :
    L2Fits (helix16W4Bytes + 256 * crystalF64D384W4Bytes) := by
  unfold L2Fits gb10L2Bytes
  rw [helix16_w4_exact, crystal_w4_exact]
  omega

/-- Theorem 1c: Strict compression > 110x versus the 687 MiB `f64` AdamW checkpoint. -/
theorem ternary_compression_gt_110x :
    110 * helix16OmxTernaryBytes < 687 * 1024 * 1024 := by
  rw [helix16_omx_ternary_exact]
  omega

/-! ## 3. Dual-Profile Pareto & WattCBF (< 80 W) + Zero-Swap Safety Invariant -/

inductive QuantProfile where
  | w4Precision
  | omxTernaryLowPower
  deriving DecidableEq, Repr

structure SiliconContract where
  profile : QuantProfile
  powerMw : Nat
  loopDramLoads : Nat
  weightsBytes : Nat
  deriving DecidableEq, Repr

def contractSafe (c : SiliconContract) : Prop :=
  c.powerMw < wattCbfLimitMw ∧ c.loopDramLoads = 0 ∧ L2Fits c.weightsBytes

def mathPhysW4Contract : SiliconContract :=
  { profile := .w4Precision
    powerMw := 75000
    loopDramLoads := 0
    weightsBytes := helix16W4Bytes }

def mathPhysTernaryContract : SiliconContract :=
  { profile := .omxTernaryLowPower
    powerMw := 40000
    loopDramLoads := 0
    weightsBytes := helix16OmxTernaryBytes }

def selectDualProfile (availPowerMw : Nat) : Option SiliconContract :=
  if availPowerMw ≥ 75000 ∧ availPowerMw < wattCbfLimitMw then
    some mathPhysW4Contract
  else if availPowerMw ≥ 40000 ∧ availPowerMw < wattCbfLimitMw then
    some mathPhysTernaryContract
  else
    none

/-- Theorem 2: Every profile admitted by `selectDualProfile` satisfies `WattCBF < 80 W`,
    `Zero-Swap (loopDramLoads = 0)`, and `L2Fits`. -/
theorem pareto_wattcbf_dominance (p : Nat) (c : SiliconContract)
    (h : selectDualProfile p = some c) : contractSafe c := by
  unfold selectDualProfile at h
  split at h
  · injection h with hc
    subst hc
    unfold contractSafe mathPhysW4Contract wattCbfLimitMw L2Fits gb10L2Bytes
    rw [helix16_w4_exact]
    dsimp
    omega
  · split at h
    · injection h with hc
      subst hc
      unfold contractSafe mathPhysTernaryContract wattCbfLimitMw L2Fits gb10L2Bytes
      rw [helix16_omx_ternary_exact]
      dsimp
      omega
    · cases h

/-! ## 4. Fail-Closed OMX Trit & Crystal Integrity Guard -/

/-- Runtime dispatch guard mirroring `resir_helix_pack.om` + `resir_mp_gb10.om`:
    rejects any OMX byte `>= 243` (rc=76) or tampered `OLLMSP02` digest (rc=61). -/
def dispatchGuard (omxBytes : List Nat) (hdrHashOk payloadHashOk : Bool) : Bool :=
  hdrHashOk && payloadHashOk && omxBytes.all (fun b => decide (b < 243))

/-- Theorem 3: If `dispatchGuard` accepts, every OMX byte lies strictly in `Fin 243`
    (hence bijectively decodable via `OmxTernary.decodeFin`) and both crystal hashes hold. -/
theorem crystal_trit_fail_closed (bs : List Nat) (hh ph : Bool)
    (h : dispatchGuard bs hh ph = true) :
    hh = true ∧ ph = true ∧ ∀ b ∈ bs, b < 243 := by
  unfold dispatchGuard at h
  simp only [Bool.and_eq_true, List.all_eq_true, decide_eq_true_eq] at h
  exact ⟨h.1.1, h.1.2, h.2⟩

/-- Composition with `OmxTernary.encodeTrits_lt_243`: every quantized 5-trit tuple
    passes the byte guard without false rejections. -/
theorem encoded_trits_always_admitted (t : Fin 5 → Trit) :
    dispatchGuard [encodeTrits t] true true = true := by
  unfold dispatchGuard
  simp [encodeTrits_lt_243 t]

/-! ## 5. Mandatory Broken-Model Negative Controls (Rule Out Vacuous Theorems) -/

/-- Broken-Model Control 1: `k = 1123` co-resident crystals strictly overflows GB10's 24 MiB L2. -/
theorem neg_l2_overflow_k1123 :
    ¬ L2Fits (helix16OmxTernaryBytes + 1123 * crystalF64D384W4Bytes) := by
  unfold L2Fits gb10L2Bytes
  rw [helix16_omx_ternary_exact, crystal_w4_exact]
  omega

/-- Broken-Model Control 2: An `85 W` thermal breach is strictly rejected by `contractSafe`
    and never admitted by `selectDualProfile`. -/
theorem neg_wattcbf_breach_85w :
    ¬ contractSafe { profile := .w4Precision, powerMw := 85000, loopDramLoads := 0, weightsBytes := helix16W4Bytes } ∧
    selectDualProfile 85000 = none := by
  constructor
  · intro h
    unfold contractSafe wattCbfLimitMw at h
    dsimp at h
    omega
  · unfold selectDualProfile wattCbfLimitMw
    simp

/-- Broken-Model Control 3: An illegal OMX trit byte `b = 243` causes `dispatchGuard` to fail closed. -/
theorem neg_illegal_trit_243 :
    dispatchGuard [0, 121, 243, 42] true true = false := by
  unfold dispatchGuard
  decide

/-- Broken-Model Control 4: A 1-bit tampered `OLLMSP02` payload (`payloadHashOk = false`)
    causes `dispatchGuard` to fail closed even when all OMX bytes are valid. -/
theorem neg_tampered_crystal_refused :
    dispatchGuard [0, 121, 242] true false = false := by
  unfold dispatchGuard
  rfl

/-- Broken-Model Control 5: A DRAM swap inside the resident loop (`loopDramLoads = 1`)
    is strictly refuted by `contractSafe`. -/
theorem neg_swap_in_loop_refused :
    ¬ contractSafe { profile := .omxTernaryLowPower, powerMw := 40000, loopDramLoads := 1, weightsBytes := helix16OmxTernaryBytes } := by
  intro h
  unfold contractSafe at h
  dsimp at h
  omega

end OmegaResir.ResidentMathPhys
