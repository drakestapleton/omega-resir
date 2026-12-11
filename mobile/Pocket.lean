import Init

/- Arithmetic model of physical, attention, forward and the streamed weight offsets.
   This checks index arithmetic, not the compiler, file contents or floating point. -/
namespace Pocket
def physical (l : Nat) := if l < 10 then l else l - 8

theorem loopOrder :
    (List.range 20).map physical =
      [0,1,2,3,4,5,6,7,8,9,2,3,4,5,6,7,8,9,10,11] := by decide

theorem kvBound (l pos channel : Nat)
    (hl : l < 20) (hp : pos < 64) (hc : channel < 1024) :
    l * 65536 + pos * 1024 + channel < 1310720 := by omega

theorem weightsBound (l : Nat) (hl : l < 20) :
    4456448 + physical l * 12584960 + 8390656 + 4096 * 1024
    ≤ 155476992 - 1024 := by
  unfold physical
  split <;> omega

theorem packedSize :
    8 + 155476992 / 128 * 136 + 8 = 165194320 ∧
    8 + 155476992 / 128 * 264 + 8 = 320671312 ∧
    4194304 / 128 * 264 = 8650752 := by decide

#print axioms loopOrder
#print axioms kvBound
#print axioms weightsBound
#print axioms packedSize
end Pocket
