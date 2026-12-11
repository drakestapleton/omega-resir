import Init

/- Arithmetic model for the field UI. Slot numbers refer to field-layout.om
and engine.om. These are index and value bounds for accepted inputs, not a
proof of text interpretation, Android events or generated machine code. -/
namespace PocketField

-- A 32-token reply writes at most 32 * 64 bytes starting at 1024.
theorem separate (emitted byteInQuestion : Nat)
    (he : emitted < 2048) (hb : byteInQuestion < 128) :
    1024 + emitted < 3072 + byteInQuestion ∧
    3072 + byteInQuestion < 3200 := by constructor <;> omega

-- readTerms has at most 64 slots. Seven distinct units follow it.
theorem terms (i unitId : Nat) (hi : i < 64) (hu : unitId ≤ 7) :
    3200 + i < 3264 ∧ 3264 + unitId < 3328 := by constructor <;> omega

-- fitTerm rejects an index at or above 256 before writing either array.
theorem dictionary (i : Nat) (hi : i < 256) :
    3328 + i < 3584 ∧ 3584 + i < 4096 := by constructor <;> omega

-- The per-class word counts each fit into one byte for 12 training phrases.
theorem votes (x y z : Nat) (hx : x ≤ 12) (hy : y ≤ 12) (hz : z ≤ 12) :
    x + 256 * y + 65536 * z < 16777216 := by omega

-- A quantity is at most 9999.99. Its payload fits below bit 20, without
-- reaching either of the separate numeric flags at bits 62 and 63.
theorem cents (whole a b : Nat) (hw : whole ≤ 9999) (ha : a ≤ 9) (hb : b ≤ 9) :
    whole * 100 + 10 * a + b ≤ 999999 ∧
    whole * 100 + 10 * a + b < 1048576 := by constructor <;> omega

-- Only the three numeric states pass the confirmTool write branch.
-- No field index can reach adjacent UI state at slot 89.
theorem applyIndex (result field : Nat) (lo : 4 ≤ result)
    (hi : result ≤ 6) (hf : field < 3) :
    (result - 1) % 3 = result - 4 ∧
    80 + 3 * ((result - 1) % 3) + field < 89 := by
  constructor <;> omega

-- Equal shares are floored to whole millilitres. The undistributed
-- remainder is smaller than the number of shares for nonzero counts.
theorem remainder (amount people days : Nat) (hp : 0 < people)
    (hd : 0 < days) :
    amount * 10 % (people * days) < people * days :=
  Nat.mod_lt _ (Nat.mul_pos hp hd)

#print axioms separate
#print axioms terms
#print axioms dictionary
#print axioms votes
#print axioms cents
#print axioms applyIndex
#print axioms remainder

end PocketField
