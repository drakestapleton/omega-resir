import Init

/- Arithmetic contracts for engine.om, tokens.om, paint.om, model.om,
   link.om and tools.om. Assumes accepted shapes and the declared sizes.
   Does not verify compiler output, the OS, floating point or model quality. -/
namespace PocketAndroid

-- Offsets relative to the page following the executable region in link.wrapper.
theorem arenas :
    16384 + 4096 * 8 = 49152 ∧
    49152 + 1024000 * 4 ≤ 4243456 ∧
    4243456 % 16384 = 0 ∧
    4243456 + 2700000 * 8 ≤ 16384 + 33554432 := by decide

-- In present, the frame is separate from the labels, advances, atlas and grid.
theorem surface :
    540 * 1200 = 648000 ∧ 648000 + 512 ≤ 649900 ∧
    649900 + 95 ≤ 650000 ∧ 650000 + 95 * 3360 ≤ 970000 ∧
    970000 + 224 * 240 ≤ 1024000 := by decide

-- The budget covers all prompt and generated slots including the start token.
theorem position (n i budget : Nat) (hn : n + budget ≤ 64) (hi : i < budget) :
    n + i < 64 := by omega

-- One independent KV history per logical layer including repeated weights.
theorem cache (l pos channel : Nat)
    (hl : l < 20) (hp : pos < 64) (hc : channel < 1024) :
    16384 + l * 65536 + pos * 1024 + channel < 1327104 ∧
    1327104 + l * 65536 + pos * 1024 + channel < 2700000 := by constructor <;> omega

-- A token expansion has at most 64 leaves. At most 32 such tokens are emitted.
theorem reply (token leaf : Nat) (ht : token < 32) (hl : leaf < 64) :
    1024 + 64 * token + leaf < 3072 ∧ 3072 ≤ 4096 := by constructor <;> omega

-- A matrix block contains 16 iterations of eight lanes. Each wide low byte
-- is 128 bytes after the corresponding high byte. The prefix is an f64 scale.
theorem lanes (blockIdx iter lane : Nat)
    (hb : blockIdx < 32) (hi : iter < 16) (hl : lane < 8) :
    8 + 8 * iter + lane < 136 ∧ 8 + 128 + 8 * iter + lane < 264 ∧
    4096 + 128 * blockIdx + 8 * iter + lane < 8192 := by
  exact ⟨by omega, by omega, by omega⟩

-- The zero sentinel is unknown. Every supplied value is encoded as KiB + 1.
theorem pressure (avail bytes : Nat) :
    (avail + 1 - 1 < 65536 + (bytes + 1023) / 1024) ↔
    avail * 1024 < 65536 * 1024 + bytes := by constructor <;> intro h <;> omega

-- millilitres uses integer division on valid inputs. Remainders stay unallocated.
theorem supply (hundredths people days : Nat) :
    (hundredths * 10 / (people * days)) * (people * days) ≤ hundredths * 10 :=
  Nat.div_mul_le_self _ _

-- addChar shifts the user draft from the end, excluding the prompt buffer.
theorem insert (n caret i : Nat) (hn : n < 128) (hi : i < n - caret) :
    384 ≤ 384 + (n - i) - 1 ∧ 384 + (n - i) < 512 := by
  constructor <;> omega

-- includeOutput copies only the selected prefix, after checking available space.
theorem append (n keep emitted i : Nat) (hn : n + keep ≤ 128)
    (hk : keep ≤ emitted) (he : emitted ≤ 2048) (hi : i < keep) :
    256 + n + i < 384 ∧ 1024 + i < 1024 + emitted ∧ 1024 + emitted ≤ 3072 := by
  exact ⟨by omega, by omega, by omega⟩

#print axioms insert
#print axioms append
#print axioms arenas
#print axioms surface
#print axioms position
#print axioms cache
#print axioms reply
#print axioms lanes
#print axioms pressure
#print axioms supply
end PocketAndroid
