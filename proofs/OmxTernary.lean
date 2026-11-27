/-!
# `OmxTernary`: Formal Verification of OMX Dense 5-Trits/Byte Packing & Zero-Multiply Ternary Dot Product

## Model-to-System Link (commit `d34a39ce`)
- `resir_ores3.om` (`OMWT01` quant mode `5 = TERNARY`):
  - `o3_fill_row` (L94-L96): generates packed ternary bytes strictly in `0..242` (`b = rem z 243`).
  - `o3_check_trit_rows` (L278-L294) and `check_wt_trits` (L467): rejects any byte `b >= 243` with `ERR_OMX_BAD_TRIT` (`RS_ERR_OMWT = 76`).
  - `trit_at` (L469): iteratively divides `b` by `3` `k` times and maps `v % 3` to `{0 -> -1, 1 -> 0, 2 -> +1}` (`(v % 3) - 1`).
  - `omwt_dot_row` (L469, `O3_QUANT == 5` branch): zero-multiply ternary inner product (`t == 1 -> acc + sv`, `t == -1 -> acc - sv`, `t == 0 -> acc`).

Note: Lean is a verification oracle only (never in the runtime/product path).
-/

namespace OmegaResir.OmxTernary

/-! ## 1. Trit Encoding & Exact Bijection `(Fin 5 → Trit) ≃ Fin 243` -/

inductive Trit where
  | neg  -- -1 (digit 0)
  | zero --  0 (digit 1)
  | pos  -- +1 (digit 2)
  deriving DecidableEq, Repr

def Trit.toInt : Trit → Int
  | .neg  => -1
  | .zero => 0
  | .pos  => 1

def Trit.toDigit : Trit → Nat
  | .neg  => 0
  | .zero => 1
  | .pos  => 2

def Trit.ofDigit : Nat → Trit
  | 0 => .neg
  | 1 => .zero
  | _ => .pos

theorem Trit.toDigit_lt_3 (t : Trit) : t.toDigit < 3 := by
  cases t <;> decide

theorem Trit.ofDigit_toDigit (t : Trit) : Trit.ofDigit t.toDigit = t := by
  cases t <;> rfl

theorem Trit.toDigit_ofDigit (d : Nat) (hd : d < 3) : (Trit.ofDigit d).toDigit = d := by
  match d with
  | 0 => rfl
  | 1 => rfl
  | 2 => rfl
  | _ + 3 => omega

theorem Trit.toDigit_eq_toInt_add_one (t : Trit) : (t.toDigit : Int) = t.toInt + 1 := by
  cases t <;> rfl

/-- Dense OMX 5-trit encoding: `∑_{i=0}^{4} (t_i + 1) * 3^i`. -/
def encodeTrits (t : Fin 5 → Trit) : Nat :=
  (t ⟨0, by decide⟩).toDigit +
  3  * (t ⟨1, by decide⟩).toDigit +
  9  * (t ⟨2, by decide⟩).toDigit +
  27 * (t ⟨3, by decide⟩).toDigit +
  81 * (t ⟨4, by decide⟩).toDigit

theorem encodeTrits_lt_243 (t : Fin 5 → Trit) : encodeTrits t < 243 := by
  unfold encodeTrits
  have h0 := (t ⟨0, by decide⟩).toDigit_lt_3
  have h1 := (t ⟨1, by decide⟩).toDigit_lt_3
  have h2 := (t ⟨2, by decide⟩).toDigit_lt_3
  have h3 := (t ⟨3, by decide⟩).toDigit_lt_3
  have h4 := (t ⟨4, by decide⟩).toDigit_lt_3
  omega

def encodeFin (t : Fin 5 → Trit) : Fin 243 :=
  ⟨encodeTrits t, encodeTrits_lt_243 t⟩

/-- Iterative base-3 division loop matching `trit_at` in `resir_ores3.om` L469. -/
def div3Iter (b : Nat) : Nat → Nat
  | 0     => b
  | k + 1 => div3Iter (b / 3) k

theorem div3Iter_eq_div_pow (b k : Nat) : div3Iter b k = b / (3 ^ k) := by
  induction k generalizing b with
  | zero => simp [div3Iter]
  | succ k ih =>
      simp only [div3Iter, ih, Nat.div_div_eq_div_mul]
      rw [Nat.pow_succ, Nat.mul_comm]

/-- Exact model of `trit_at` (`resir_ores3.om` L469). -/
def tritAt (b : Nat) (k : Fin 5) : Trit :=
  Trit.ofDigit (div3Iter b k.val % 3)

def decodeFin (b : Fin 243) : Fin 5 → Trit :=
  tritAt b.val

/-- **Left Inverse (`decode ∘ encode = id`)** for ALL 5-trit tuples. -/
theorem decode_encode_id (t : Fin 5 → Trit) : decodeFin (encodeFin t) = t := by
  funext k
  unfold decodeFin encodeFin tritAt
  rw [div3Iter_eq_div_pow]
  unfold encodeTrits
  have h0 := (t ⟨0, by decide⟩).toDigit_lt_3
  have h1 := (t ⟨1, by decide⟩).toDigit_lt_3
  have h2 := (t ⟨2, by decide⟩).toDigit_lt_3
  have h3 := (t ⟨3, by decide⟩).toDigit_lt_3
  have h4 := (t ⟨4, by decide⟩).toDigit_lt_3
  match k with
  | ⟨0, _⟩ =>
      have hmod : ((t ⟨0, by decide⟩).toDigit + 3 * (t ⟨1, by decide⟩).toDigit +
        9 * (t ⟨2, by decide⟩).toDigit + 27 * (t ⟨3, by decide⟩).toDigit +
        81 * (t ⟨4, by decide⟩).toDigit) / 3 ^ 0 % 3 = (t ⟨0, by decide⟩).toDigit := by omega
      rw [hmod]; exact Trit.ofDigit_toDigit _
  | ⟨1, _⟩ =>
      have hmod : ((t ⟨0, by decide⟩).toDigit + 3 * (t ⟨1, by decide⟩).toDigit +
        9 * (t ⟨2, by decide⟩).toDigit + 27 * (t ⟨3, by decide⟩).toDigit +
        81 * (t ⟨4, by decide⟩).toDigit) / 3 ^ 1 % 3 = (t ⟨1, by decide⟩).toDigit := by omega
      rw [hmod]; exact Trit.ofDigit_toDigit _
  | ⟨2, _⟩ =>
      have hmod : ((t ⟨0, by decide⟩).toDigit + 3 * (t ⟨1, by decide⟩).toDigit +
        9 * (t ⟨2, by decide⟩).toDigit + 27 * (t ⟨3, by decide⟩).toDigit +
        81 * (t ⟨4, by decide⟩).toDigit) / 3 ^ 2 % 3 = (t ⟨2, by decide⟩).toDigit := by omega
      rw [hmod]; exact Trit.ofDigit_toDigit _
  | ⟨3, _⟩ =>
      have hmod : ((t ⟨0, by decide⟩).toDigit + 3 * (t ⟨1, by decide⟩).toDigit +
        9 * (t ⟨2, by decide⟩).toDigit + 27 * (t ⟨3, by decide⟩).toDigit +
        81 * (t ⟨4, by decide⟩).toDigit) / 3 ^ 3 % 3 = (t ⟨3, by decide⟩).toDigit := by omega
      rw [hmod]; exact Trit.ofDigit_toDigit _
  | ⟨4, _⟩ =>
      have hmod : ((t ⟨0, by decide⟩).toDigit + 3 * (t ⟨1, by decide⟩).toDigit +
        9 * (t ⟨2, by decide⟩).toDigit + 27 * (t ⟨3, by decide⟩).toDigit +
        81 * (t ⟨4, by decide⟩).toDigit) / 3 ^ 4 % 3 = (t ⟨4, by decide⟩).toDigit := by omega
      rw [hmod]; exact Trit.ofDigit_toDigit _

/-- **Right Inverse (`encode ∘ decode = id`)** for ALL 243 valid bytes `Fin 243`. -/
theorem encode_decode_id (b : Fin 243) : encodeFin (decodeFin b) = b := by
  cases b with
  | mk v hv =>
      apply Fin.ext
      unfold encodeFin decodeFin encodeTrits tritAt
      simp only [div3Iter_eq_div_pow]
      rw [Trit.toDigit_ofDigit _ (Nat.mod_lt _ (by decide)),
          Trit.toDigit_ofDigit _ (Nat.mod_lt _ (by decide)),
          Trit.toDigit_ofDigit _ (Nat.mod_lt _ (by decide)),
          Trit.toDigit_ofDigit _ (Nat.mod_lt _ (by decide)),
          Trit.toDigit_ofDigit _ (Nat.mod_lt _ (by decide))]
      omega

/-- **Exact Bijection**: `encodeFin` and `decodeFin` are mutual two-sided inverses (both injective and surjective). -/
theorem omx_encode_bijective :
    (∀ t1 t2, encodeFin t1 = encodeFin t2 → t1 = t2) ∧
    (∀ b : Fin 243, ∃ t : Fin 5 → Trit, encodeFin t = b) := by
  constructor
  · intro t1 t2 heq
    have := congrArg decodeFin heq
    rw [decode_encode_id, decode_encode_id] at this
    exact this
  · intro b
    exact ⟨decodeFin b, encode_decode_id b⟩

theorem omx_decode_bijective :
    (∀ b1 b2, decodeFin b1 = decodeFin b2 → b1 = b2) ∧
    (∀ t : Fin 5 → Trit, ∃ b : Fin 243, decodeFin b = t) := by
  constructor
  · intro b1 b2 heq
    have := congrArg encodeFin heq
    rw [encode_decode_id, encode_decode_id] at this
    exact this
  · intro t
    exact ⟨encodeFin t, decode_encode_id t⟩

/-! ## 2. Exact Zero-Multiply Ternary Dot-Product Equivalence (`resir_ores3.om` L469) -/

/-- Exact branch-only accumulator step (`omwt_dot_row` `O3_QUANT == 5` branch, zero multiply ops). -/
def ternaryAccStep (acc x : Int) (t : Trit) : Int :=
  match t with
  | .pos  => acc + x
  | .neg  => acc - x
  | .zero => acc

theorem ternary_step_eq_mul (acc x : Int) (t : Trit) :
    ternaryAccStep acc x t = acc + x * t.toInt := by
  cases t <;> simp [ternaryAccStep, Trit.toInt] <;> omega

def ternaryDotZeroMulAux (acc : Int) : List Int → List Trit → Int
  | x :: xs, t :: ts => ternaryDotZeroMulAux (ternaryAccStep acc x t) xs ts
  | _, _             => acc

def ternaryDotZeroMul (xs : List Int) (ts : List Trit) : Int :=
  ternaryDotZeroMulAux 0 xs ts

def intDotMul : List Int → List Trit → Int
  | x :: xs, t :: ts => x * t.toInt + intDotMul xs ts
  | _, _             => 0

private theorem ternaryDotZeroMulAux_shift (acc : Int) (xs : List Int) (ts : List Trit) :
    ternaryDotZeroMulAux acc xs ts = acc + intDotMul xs ts := by
  induction xs generalizing acc ts with
  | nil => simp [ternaryDotZeroMulAux, intDotMul]
  | cons x xs ih =>
      cases ts with
      | nil => simp [ternaryDotZeroMulAux, intDotMul]
      | cons t ts =>
          simp only [ternaryDotZeroMulAux, intDotMul]
          rw [ih (ternaryAccStep acc x t) ts, ternary_step_eq_mul]
          omega

/-- **Zero-Multiply Ternary Dot-Product Equivalence**:
    add/sub/skip accumulation equals exact signed integer dot product `∑ x_i * t_i` for ALL vectors. -/
theorem ternary_dot_eq_int_mul (xs : List Int) (ts : List Trit) :
    ternaryDotZeroMul xs ts = intDotMul xs ts := by
  unfold ternaryDotZeroMul
  rw [ternaryDotZeroMulAux_shift]
  omega

/-- Packed 5-trit byte dot product (5 activations against 1 valid OMX byte) equals exact `∑ x_i * t_i`. -/
def unpack5 (b : Fin 243) : List Trit :=
  [tritAt b.val ⟨0, by decide⟩,
   tritAt b.val ⟨1, by decide⟩,
   tritAt b.val ⟨2, by decide⟩,
   tritAt b.val ⟨3, by decide⟩,
   tritAt b.val ⟨4, by decide⟩]

theorem packed_byte_dot_eq_int_mul (xs : List Int) (b : Fin 243) :
    ternaryDotZeroMul xs (unpack5 b) = intDotMul xs (unpack5 b) :=
  ternary_dot_eq_int_mul xs (unpack5 b)

/-! ## 3. Out-of-Range Rejection (`b >= 243`) & Broken-Model Negative Control -/

/-- Exact byte admission guard from `o3_check_trit_rows` (`resir_ores3.om` L286) & `check_wt_trits` (L467). -/
def admitOmxByte (b : Nat) : Bool := decide (b < 243)

theorem omx_admit_iff_in_image (b : Nat) :
    admitOmxByte b = true ↔ ∃ t : Fin 5 → Trit, encodeTrits t = b := by
  unfold admitOmxByte
  simp only [decide_eq_true_eq]
  constructor
  · intro hlt
    refine ⟨decodeFin ⟨b, hlt⟩, ?_⟩
    have heq := congrArg Fin.val (encode_decode_id ⟨b, hlt⟩)
    exact heq
  · rintro ⟨t, rfl⟩
    exact encodeTrits_lt_243 t

theorem omx_rejects_ge_243 (b : Nat) (h : b ≥ 243) :
    admitOmxByte b = false ∧ ∀ t : Fin 5 → Trit, encodeTrits t ≠ b := by
  constructor
  · unfold admitOmxByte; simp only [decide_eq_false_iff_not]; omega
  · intro t heq
    have hlt := encodeTrits_lt_243 t
    omega

/-- Negative control: every malformed byte `b ∈ [243, 255]` is rejected (`ERR_OMX_BAD_TRIT`, `exit 76`),
    and decoding it without the `b < 243` guard silently aliases it to `b - 243 ≠ b`! -/
theorem neg_malformed_bytes_243_255_rejected (b : Nat) (hlo : 243 ≤ b) (hhi : b ≤ 255) :
    admitOmxByte b = false ∧
    encodeTrits (tritAt b) = b - 243 ∧
    encodeTrits (tritAt b) ≠ b := by
  refine ⟨(omx_rejects_ge_243 b hlo).1, ?_, ?_⟩
  · unfold encodeTrits tritAt
    simp only [div3Iter_eq_div_pow]
    rw [Trit.toDigit_ofDigit _ (Nat.mod_lt _ (by decide)),
        Trit.toDigit_ofDigit _ (Nat.mod_lt _ (by decide)),
        Trit.toDigit_ofDigit _ (Nat.mod_lt _ (by decide)),
        Trit.toDigit_ofDigit _ (Nat.mod_lt _ (by decide)),
        Trit.toDigit_ofDigit _ (Nat.mod_lt _ (by decide))]
    omega
  · unfold encodeTrits tritAt
    simp only [div3Iter_eq_div_pow]
    rw [Trit.toDigit_ofDigit _ (Nat.mod_lt _ (by decide)),
        Trit.toDigit_ofDigit _ (Nat.mod_lt _ (by decide)),
        Trit.toDigit_ofDigit _ (Nat.mod_lt _ (by decide)),
        Trit.toDigit_ofDigit _ (Nat.mod_lt _ (by decide)),
        Trit.toDigit_ofDigit _ (Nat.mod_lt _ (by decide))]
    omega

end OmegaResir.OmxTernary

#print axioms OmegaResir.OmxTernary.Trit.toDigit_lt_3
#print axioms OmegaResir.OmxTernary.Trit.ofDigit_toDigit
#print axioms OmegaResir.OmxTernary.Trit.toDigit_ofDigit
#print axioms OmegaResir.OmxTernary.Trit.toDigit_eq_toInt_add_one
#print axioms OmegaResir.OmxTernary.encodeTrits_lt_243
#print axioms OmegaResir.OmxTernary.div3Iter_eq_div_pow
#print axioms OmegaResir.OmxTernary.decode_encode_id
#print axioms OmegaResir.OmxTernary.encode_decode_id
#print axioms OmegaResir.OmxTernary.omx_encode_bijective
#print axioms OmegaResir.OmxTernary.omx_decode_bijective
#print axioms OmegaResir.OmxTernary.ternary_step_eq_mul
#print axioms OmegaResir.OmxTernary.ternary_dot_eq_int_mul
#print axioms OmegaResir.OmxTernary.packed_byte_dot_eq_int_mul
#print axioms OmegaResir.OmxTernary.omx_admit_iff_in_image
#print axioms OmegaResir.OmxTernary.omx_rejects_ge_243
#print axioms OmegaResir.OmxTernary.neg_malformed_bytes_243_255_rejected
