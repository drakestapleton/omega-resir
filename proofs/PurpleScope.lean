-- SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-- proofs/PurpleScope.lean -- Formal verification of OMCG01 Network Lab-Scope Attenuation & Anti-Escalation.
-- Audit constraints: 0 sorry, 0 native_decide, standard core axioms only + broken-model negative controls.

namespace OmegaResirPurple

structure NetScope where
  capMask : Nat
  rateCap : Nat
  expEpoch : Nat
  deriving DecidableEq

/-- Strict OMCG01 attenuation predicate: child scope can only shrink relative to parent. -/
def attenuates (parent child : NetScope) : Bool :=
  decide ((child.capMask &&& parent.capMask) = child.capMask) &&
  decide (child.rateCap ≤ parent.rateCap) &&
  decide (child.expEpoch ≤ parent.expEpoch)

/-- Theorem 1: Attenuation is reflexive (a scope attenuates itself). -/
theorem attenuates_refl (s : NetScope) : attenuates s s = true := by
  unfold attenuates
  simp [Nat.and_self]

/-- Theorem 2: Attenuation guarantees child rateCap <= parent rateCap and child expEpoch <= parent expEpoch. -/
theorem attenuates_bounds (p c : NetScope) (h : attenuates p c = true) :
    c.rateCap ≤ p.rateCap ∧ c.expEpoch ≤ p.expEpoch := by
  unfold attenuates at h
  simp only [Bool.and_eq_true, decide_eq_true_eq] at h
  exact ⟨h.1.2, h.2⟩

/-- Theorem 3: Attenuation is transitive across delegation chains (rateCap and expEpoch). -/
theorem attenuates_rate_trans (a b c : NetScope)
    (hab : attenuates a b = true) (hbc : attenuates b c = true) :
    c.rateCap ≤ a.rateCap ∧ c.expEpoch ≤ a.expEpoch := by
  have h1 := attenuates_bounds a b hab
  have h2 := attenuates_bounds b c hbc
  exact ⟨Nat.le_trans h2.1 h1.1, Nat.le_trans h2.2 h1.2⟩

/-- Concrete escalation attempt (parent mask=3, child mask=7) is strictly rejected. -/
theorem neg_ctrl_escalation_rejected :
    attenuates ⟨3, 100, 200⟩ ⟨7, 50, 150⟩ = false := by
  decide

/-- Broken-model negative control: a broken checker ignoring rateCap permits rate escalation. -/
def brokenAttenuates (parent child : NetScope) : Bool :=
  decide (child.expEpoch ≤ parent.expEpoch)

theorem neg_ctrl_broken_model_allows_rate_escalation :
    ∃ p c : NetScope, brokenAttenuates p c = true ∧ ¬(c.rateCap ≤ p.rateCap) := by
  exact ⟨⟨3, 100, 200⟩, ⟨3, 999, 150⟩, by decide, by decide⟩

#print axioms attenuates_refl
#print axioms attenuates_bounds
#print axioms attenuates_rate_trans
#print axioms neg_ctrl_escalation_rejected
#print axioms neg_ctrl_broken_model_allows_rate_escalation

end OmegaResirPurple
