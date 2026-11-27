/-!
# `ContainersMesh`: Formal Verification of `ORESSD01`, `OMCAPS01` v2, `OMEM01`, and `OMTN01`

## Model-to-System Link (commit `d34a39ce`)
- `resir_tool.om` (`ORESSD01` < 4 KB seed container):
  - `rt_build_seed` (L524-L567): `tot = 96 + on + cn + mlen`, rejects `tot >= 4096` (`RT_ERR_SEED`, `exit 74`).
  - `rt_seed_check_buf` (L687-L729): checks `96 ≤ n < 4096`, `flags ∈ {0, 1}`, `mlen = 0` or `32`, `on > 0 ∧ cn > 0 ∧ cc > 0`, `96 + on + cn + mlen = n`.
- `resir_capsule.om` (`OMCAPS01` v2 universal binary capsule):
  - Constants (L12-L14): `CP_HDR_SZ_V2 = 88`, `CP_TOC_SZ = 56`, `CP_MAX_SEC = 16`, `CP_ERR_CAPS = 75`.
  - `cp_verify_sec` (L522-L554) and `cp_verify_all` (L556-L619): contiguous non-overlapping sections (`off_0 = 88 + nsec * 56`, `off_{i+1} = off_i + len_i`, `len_i > 0`, final `expect_off = file_len`), unique tags (`cp_check_no_dup`), mandatory `ORES` section whose SHA-256 matches header `semantic_id`.
- `resir_memo.om` (`OMEM01` content-addressed pure memoization store):
  - `mm_check_same_entry` (L653-L665), `mm_do_put` (L682-L713), `mm_do_get` (L715-L757): rejects conflicting output for an existing `(sem_id, input_sha256)` key with `MM_ERR_TAMPER` (`exit 77`, `equivocation_mismatch`).
- `resir_omtn.om` (`OMTN01` authenticated encrypted point-to-point transport):
  - `ot_verify_decrypt` (L555-L589): lexicographic `(epoch, nonce_seq)` anti-replay check (`ep < min_ep ∨ (ep = min_ep ∧ nseq < min_seq)` -> reject `OT_ERR_AUTH = 77`), paired with monotonic watermark advance `(ep, nseq + 1)`.

Note: Lean is a verification oracle only (never in the runtime/product path).
-/

namespace OmegaResir.ContainersMesh

/-! ## 1. `ORESSD01` `< 4096 B` Strict Header + Payload Bound (`resir_tool.om` L524-L729) -/

structure SeedHeader where
  flags    : Nat  -- 0 = no OMWT digest, 1 = 32B OMWT digest
  oresLen  : Nat
  chipsLen : Nat
  chipCnt  : Nat
  metaLen  : Nat
  deriving DecidableEq, Repr

/-- Exact model of `rt_seed_check_buf` length and header bounds (`resir_tool.om` L687-L722). -/
def seedCheck (h : SeedHeader) (fileBytes : Nat) : Bool :=
  decide (96 ≤ fileBytes) &&
  decide (fileBytes < 4096) &&
  ((h.flags == 0 && h.metaLen == 0) || (h.flags == 1 && h.metaLen == 32)) &&
  decide (h.oresLen > 0) &&
  decide (h.chipsLen > 0) &&
  decide (h.chipCnt > 0) &&
  decide (96 + h.oresLen + h.chipsLen + h.metaLen = fileBytes)

theorem oressd01_strict_under_4kb (h : SeedHeader) (n : Nat) (hok : seedCheck h n = true) :
    96 ≤ n ∧ n < 4096 ∧
    h.oresLen + h.chipsLen + h.metaLen < 4000 ∧
    (h.metaLen = 0 ∨ h.metaLen = 32) := by
  unfold seedCheck at hok
  simp only [Bool.and_eq_true, Bool.or_eq_true, beq_iff_eq, decide_eq_true_eq] at hok
  obtain ⟨⟨⟨⟨⟨⟨hlo, hhi⟩, hfl⟩, _⟩, _⟩, _⟩, htot⟩ := hok
  refine ⟨hlo, hhi, by omega, ?_⟩
  rcases hfl with ⟨_, hm⟩ | ⟨_, hm⟩
  · exact Or.inl hm
  · exact Or.inr hm

/-! ## 2. `OMCAPS01` v2 Contiguous Non-Overlapping Section Layout (`resir_capsule.om` L522-L619) -/

def cpHdrSzV2 : Nat := 88
def cpTocSz   : Nat := 56
def cpMaxSec  : Nat := 16

structure CapSection where
  tag : Nat
  off : Nat
  len : Nat
  sha : Nat
  deriving DecidableEq, Repr

/-- Inductive layout verifier matching `cp_verify_sec` loop (`resir_capsule.om` L522-L554, L604-L609). -/
def sectionsContiguous : Nat → List CapSection → Nat → Prop
  | expectOff, [], fileLen => expectOff = fileLen
  | expectOff, s :: rest, fileLen =>
      s.off = expectOff ∧ s.len > 0 ∧ s.off + s.len ≤ fileLen ∧
      sectionsContiguous (s.off + s.len) rest fileLen

/-- Tag uniqueness predicate matching `cp_check_no_dup` (`resir_capsule.om` L320-L328). -/
def tagsUnique : List CapSection → Prop
  | [] => True
  | s :: rest => (∀ t ∈ rest, s.tag ≠ t.tag) ∧ tagsUnique rest

/-- Full `OMCAPS01` v2 layout + mandatory `ORES` semantic_id predicate (`resir_capsule.om` L556-L619). -/
def CapsuleV2Valid (oresTag semanticId fileLen : Nat) (secs : List CapSection) : Prop :=
  0 < secs.length ∧ secs.length ≤ cpMaxSec ∧
  let hdrSz := cpHdrSzV2 + secs.length * cpTocSz
  hdrSz ≤ fileLen ∧
  sectionsContiguous hdrSz secs fileLen ∧
  tagsUnique secs ∧
  (∃ s ∈ secs, s.tag = oresTag ∧ s.sha = semanticId)

private theorem contiguous_lower_bound (startOff fileLen : Nat) (secs : List CapSection)
    (hc : sectionsContiguous startOff secs fileLen) :
    ∀ s ∈ secs, startOff ≤ s.off ∧ s.len > 0 ∧ s.off + s.len ≤ fileLen := by
  induction secs generalizing startOff with
  | nil => simp
  | cons x xs ih =>
      obtain ⟨hoff, hlen, hle, hrest⟩ := hc
      intro s hs
      rcases List.mem_cons.mp hs with rfl | hmem
      · exact ⟨Nat.le_of_eq hoff.symm, hlen, hle⟩
      · have hsub := ih (x.off + x.len) hrest s hmem
        exact ⟨by omega, hsub.2.1, hsub.2.2⟩

private theorem contiguous_disjoint_indexed (startOff fileLen : Nat) (secs : List CapSection)
    (hc : sectionsContiguous startOff secs fileLen) :
    ∀ (i j : Nat) (hi : i < secs.length) (hj : j < secs.length), i < j →
      secs[i].off + secs[i].len ≤ secs[j].off := by
  induction secs generalizing startOff with
  | nil => intro i _ hi; simp at hi
  | cons x xs ih =>
      obtain ⟨hoff, hlen, hle, hrest⟩ := hc
      intro i j hi hj hij
      cases i with
      | zero =>
          cases j with
          | zero => omega
          | succ j' =>
              simp only [List.getElem_cons_zero, List.getElem_cons_succ]
              have hmem : xs[j']'(Nat.lt_of_succ_lt_succ hj) ∈ xs := List.getElem_mem _
              exact (contiguous_lower_bound (x.off + x.len) fileLen xs hrest _ hmem).1
      | succ i' =>
          cases j with
          | zero => omega
          | succ j' =>
              simp only [List.getElem_cons_succ]
              exact ih (x.off + x.len) hrest i' j' (Nat.lt_of_succ_lt_succ hi)
                (Nat.lt_of_succ_lt_succ hj) (Nat.lt_of_succ_lt_succ hij)

private theorem contiguous_step_eq (startOff fileLen : Nat) (secs : List CapSection)
    (hc : sectionsContiguous startOff secs fileLen) :
    ∀ (i : Nat) (hi : i + 1 < secs.length),
      secs[i + 1].off = (secs[i]'(Nat.lt_of_succ_lt hi)).off + (secs[i]'(Nat.lt_of_succ_lt hi)).len := by
  induction secs generalizing startOff with
  | nil => intro i hi; simp at hi
  | cons x xs ih =>
      obtain ⟨hoff, hlen, hle, hrest⟩ := hc
      intro i hi
      cases i with
      | zero =>
          cases xs with
          | nil => simp at hi
          | cons y ys =>
              simp only [List.getElem_cons_zero, List.getElem_cons_succ]
              exact hrest.1
      | succ i' =>
          simp only [List.getElem_cons_succ]
          exact ih (x.off + x.len) hrest i' (Nat.lt_of_succ_lt_succ hi)

private theorem tagsUnique_indexed (secs : List CapSection) (hu : tagsUnique secs) :
    ∀ (i j : Nat) (hi : i < secs.length) (hj : j < secs.length), i ≠ j →
      secs[i].tag ≠ secs[j].tag := by
  induction secs with
  | nil => intro i _ hi; simp at hi
  | cons x xs ih =>
      obtain ⟨hhead, htail⟩ := hu
      intro i j hi hj hne
      cases i with
      | zero =>
          cases j with
          | zero => exact absurd rfl hne
          | succ j' =>
              simp only [List.getElem_cons_zero, List.getElem_cons_succ]
              exact hhead _ (List.getElem_mem _)
      | succ i' =>
          cases j with
          | zero =>
              simp only [List.getElem_cons_zero, List.getElem_cons_succ]
              exact Ne.symm (hhead _ (List.getElem_mem _))
          | succ j' =>
              simp only [List.getElem_cons_succ]
              exact ih htail i' j' (Nat.lt_of_succ_lt_succ hi) (Nat.lt_of_succ_lt_succ hj) (by omega)

/-- **OMCAPS01 v2 Complete Structural Safety Theorem**:
    Every valid capsule has contiguous sections (`off_{i+1} = off_i + len_i`), strictly bounded inside
    `[hdrSz, fileLen]`, pairwise non-overlapping, unique tags, and a unique `ORES` section matching `semanticId`. -/
theorem omcaps_v2_layout_sound (oresTag semanticId fileLen : Nat) (secs : List CapSection)
    (hv : CapsuleV2Valid oresTag semanticId fileLen secs) :
    (∀ s ∈ secs, cpHdrSzV2 + secs.length * cpTocSz ≤ s.off ∧ s.len > 0 ∧ s.off + s.len ≤ fileLen) ∧
    (∀ (i : Nat) (hi : i + 1 < secs.length),
      secs[i + 1].off = (secs[i]'(Nat.lt_of_succ_lt hi)).off + (secs[i]'(Nat.lt_of_succ_lt hi)).len) ∧
    (∀ (i j : Nat) (hi : i < secs.length) (hj : j < secs.length), i < j →
      secs[i].off + secs[i].len ≤ secs[j].off) ∧
    (∀ (i j : Nat) (hi : i < secs.length) (hj : j < secs.length), i ≠ j →
      secs[i].tag ≠ secs[j].tag) ∧
    (∃ s ∈ secs, s.tag = oresTag ∧ s.sha = semanticId ∧
      ∀ s' ∈ secs, s'.tag = oresTag → s' = s) := by
  obtain ⟨_, _, _, hcont, huniq, ⟨sores, hsmem, hstag, hssha⟩⟩ := hv
  refine ⟨contiguous_lower_bound _ _ _ hcont,
          contiguous_step_eq _ _ _ hcont,
          contiguous_disjoint_indexed _ _ _ hcont,
          tagsUnique_indexed _ huniq,
          ⟨sores, hsmem, hstag, hssha, ?_⟩⟩
  intro s' hs'mem hs'tag
  obtain ⟨i, hi, rfl⟩ := List.getElem_of_mem hsmem
  obtain ⟨j, hj, rfl⟩ := List.getElem_of_mem hs'mem
  by_cases hij : j = i
  · subst hij; rfl
  · exfalso
    have hneq := tagsUnique_indexed secs huniq j i hj hi hij
    exact hneq (hs'tag.trans hstag.symm)

/-! ## 3. `OMEM01` Content-Addressed Pure Memoization Determinism (`resir_memo.om` L653-L757) -/

structure MemoEntry (H : Type) where
  semId    : H
  inSha    : H
  outBytes : List UInt8
  outSha   : H
  deriving DecidableEq

/-- Lookup matching `mm_find_key` (`resir_memo.om` L570-L589). -/
def memoLookup {H : Type} [DecidableEq H] (store : List (MemoEntry H)) (sem inSha : H) :
    Option (MemoEntry H) :=
  store.find? (fun e => decide (e.semId = sem ∧ e.inSha = inSha))

/-- Exact model of `mm_do_put` + `mm_check_same_entry` (`resir_memo.om` L653-L702):
    if `(semHash, inSha)` exists, requires exact `(outBytes.length, outSha)` match or refuses (`none`, `exit 77`). -/
def memoPut {H : Type} [DecidableEq H] (hash : List UInt8 → H)
    (store : List (MemoEntry H)) (semHash : H) (inBytes outBytes : List UInt8) :
    Option (List (MemoEntry H)) :=
  let inSha := hash inBytes
  let outSha := hash outBytes
  match memoLookup store semHash inSha with
  | some existing =>
      if existing.outBytes.length == outBytes.length && existing.outSha == outSha then
        some store
      else
        none
  | none =>
      some (store ++ [{ semId := semHash, inSha := inSha, outBytes := outBytes, outSha := outSha }])

/-- Store integrity invariant: every stored entry's `outSha` equals `hash outBytes`, and keys are functional. -/
def MemoStoreValid {H : Type} (hash : List UInt8 → H) (store : List (MemoEntry H)) : Prop :=
  (∀ e ∈ store, e.outSha = hash e.outBytes) ∧
  (∀ e1 ∈ store, ∀ e2 ∈ store, e1.semId = e2.semId → e1.inSha = e2.inSha → e1.outBytes = e2.outBytes)

theorem memo_empty_valid {H : Type} (hash : List UInt8 → H) :
    MemoStoreValid hash ([] : List (MemoEntry H)) := by
  simp [MemoStoreValid]

/-- **OMEM01 Functional Determinism (No Equivocation)** under collision-resistant hash hypothesis. -/
theorem omem_put_preserves_determinism {H : Type} [DecidableEq H] (hash : List UInt8 → H)
    (hCR : ∀ x y, hash x = hash y → x = y)
    (store store' : List (MemoEntry H)) (semHash : H) (inBytes outBytes : List UInt8)
    (hv : MemoStoreValid hash store)
    (hput : memoPut hash store semHash inBytes outBytes = some store') :
    MemoStoreValid hash store' ∧
    ∀ e ∈ store', e.semId = semHash → e.inSha = hash inBytes → e.outBytes = outBytes := by
  unfold memoPut at hput
  cases hlk : memoLookup store semHash (hash inBytes) with
  | some existing =>
      simp only [hlk] at hput
      split at hput
      · rename_i heq
        simp only [Option.some.injEq] at hput
        subst hput
        simp only [Bool.and_eq_true, beq_iff_eq] at heq
        have hexMem : existing ∈ store := List.mem_of_find?_eq_some hlk
        have hexKey : existing.semId = semHash ∧ existing.inSha = hash inBytes := by
          have := List.find?_some hlk
          simpa using this
        have hexOut : existing.outBytes = outBytes := by
          apply hCR
          rw [← hv.1 existing hexMem, heq.2]
        refine ⟨hv, ?_⟩
        intro e he hsem hin
        have hsame := hv.2 e he existing hexMem (hsem.trans hexKey.1.symm) (hin.trans hexKey.2.symm)
        exact hsame.trans hexOut
      · simp at hput
  | none =>
      simp only [hlk, Option.some.injEq] at hput
      subst hput
      have hnotMem : ∀ e ∈ store, ¬ (e.semId = semHash ∧ e.inSha = hash inBytes) := by
        intro e he hk
        have hres := List.find?_eq_none.mp hlk e he
        simp [hk.1, hk.2] at hres
      refine ⟨⟨?_, ?_⟩, ?_⟩
      · intro e he
        rcases List.mem_append.mp he with h1 | h2
        · exact hv.1 e h1
        · simp at h2; subst h2; rfl
      · intro e1 he1 e2 he2 hs hi
        rcases List.mem_append.mp he1 with h1 | h1 <;> rcases List.mem_append.mp he2 with h2 | h2
        · exact hv.2 e1 h1 e2 h2 hs hi
        · simp at h2; subst h2; exact absurd ⟨hs, hi⟩ (hnotMem e1 h1)
        · simp at h1; subst h1; exact absurd ⟨hs.symm, hi.symm⟩ (hnotMem e2 h2)
        · simp at h1 h2; subst h1; subst h2; rfl
      · intro e he hsem hin
        rcases List.mem_append.mp he with h1 | h2
        · exact absurd ⟨hsem, hin⟩ (hnotMem e h1)
        · simp at h2; subst h2; rfl

theorem omem_put_rejects_equivocation {H : Type} [DecidableEq H] (hash : List UInt8 → H)
    (store : List (MemoEntry H)) (semHash : H) (inBytes outBytes : List UInt8)
    (existing : MemoEntry H)
    (hlk : memoLookup store semHash (hash inBytes) = some existing)
    (hdiff : existing.outSha ≠ hash outBytes) :
    memoPut hash store semHash inBytes outBytes = none := by
  unfold memoPut
  simp [hlk, hdiff]

/-! ## 4. `OMTN01` Monotonic `(epoch, nonce_seq)` Anti-Replay State Machine (`resir_omtn.om` L555-L589) -/

/-- Strict lexicographic order on `(epoch, nonce_seq)`. -/
def tsLt (a b : Nat × Nat) : Prop :=
  a.1 < b.1 ∨ (a.1 = b.1 ∧ a.2 < b.2)

def tsLe (a b : Nat × Nat) : Prop :=
  tsLt a b ∨ a = b

def tsLeBool (a b : Nat × Nat) : Bool :=
  decide (a.1 < b.1 ∨ (a.1 = b.1 ∧ a.2 ≤ b.2))

theorem tsLeBool_iff (a b : Nat × Nat) : tsLeBool a b = true ↔ tsLe a b := by
  unfold tsLeBool tsLe tsLt
  simp only [decide_eq_true_eq]
  cases a; cases b
  simp only [Prod.mk.injEq]
  omega

theorem tsLt_trans {a b c : Nat × Nat} (h1 : tsLt a b) (h2 : tsLt b c) : tsLt a c := by
  unfold tsLt at *; omega

theorem tsLt_irrefl (a : Nat × Nat) : ¬ tsLt a a := by
  unfold tsLt; omega

theorem tsLe_lt_trans {a b c : Nat × Nat} (h1 : tsLe a b) (h2 : tsLt b c) : tsLt a c := by
  unfold tsLe tsLt at *
  rcases h1 with h1 | rfl
  · omega
  · exact h2

theorem tsLt_le_not {a b : Nat × Nat} (h : tsLt a b) : ¬ tsLe b a := by
  cases a; cases b
  unfold tsLe tsLt at *
  simp only [Prod.mk.injEq] at *
  omega

structure ReplayState where
  minEpoch : Nat
  minSeq   : Nat
  accepted : List (Nat × Nat)
  deriving DecidableEq, Repr

def initReplayState : ReplayState :=
  { minEpoch := 0, minSeq := 0, accepted := [] }

/-- Exact model of `ot_verify_decrypt` anti-replay gate (`resir_omtn.om` L561-L568)
    combined with strict watermark advance `(ep, nseq + 1)`. -/
def acceptFrame (st : ReplayState) (ep nseq : Nat) : Option ReplayState :=
  if tsLeBool (st.minEpoch, st.minSeq) (ep, nseq) then
    some { minEpoch := ep, minSeq := nseq + 1, accepted := (ep, nseq) :: st.accepted }
  else
    none

/-- Reachable state invariant: every accepted `(ep, nseq)` is strictly below the current watermark. -/
def ReplayInv (st : ReplayState) : Prop :=
  ∀ p ∈ st.accepted, tsLt p (st.minEpoch, st.minSeq)

theorem initReplayState_inv : ReplayInv initReplayState := by
  simp [ReplayInv, initReplayState]

/-- **Strict Watermark Advance**: acceptance strictly advances `(minEpoch, minSeq)` past both the
    previous watermark and the accepted frame `(ep, nseq)`. -/
theorem omtn_watermark_strictly_advances (st st' : ReplayState) (ep nseq : Nat)
    (hacc : acceptFrame st ep nseq = some st') :
    tsLt (ep, nseq) (st'.minEpoch, st'.minSeq) ∧
    tsLt (st.minEpoch, st.minSeq) (st'.minEpoch, st'.minSeq) := by
  unfold acceptFrame at hacc
  split at hacc
  · rename_i hle
    simp only [Option.some.injEq] at hacc
    subst hacc
    have hle' := (tsLeBool_iff _ _).mp hle
    have h1 : tsLt (ep, nseq) (ep, nseq + 1) := Or.inr ⟨rfl, Nat.lt_succ_self nseq⟩
    exact ⟨h1, tsLe_lt_trans hle' h1⟩
  · simp at hacc

theorem omtn_accept_preserves_inv (st st' : ReplayState) (ep nseq : Nat)
    (hinv : ReplayInv st) (hacc : acceptFrame st ep nseq = some st') :
    ReplayInv st' := by
  have ⟨h1, h2⟩ := omtn_watermark_strictly_advances st st' ep nseq hacc
  unfold acceptFrame at hacc
  split at hacc
  · simp only [Option.some.injEq] at hacc
    subst hacc
    intro p hp
    rcases List.mem_cons.mp hp with rfl | hmem
    · exact h1
    · exact tsLt_trans (hinv p hmem) h2
  · simp at hacc

/-- **Universal Anti-Replay Guarantee**: any previously accepted `(ep, nseq)` or any older `(ep', nseq')`
    is ALWAYS rejected (`none` -> `OT_ERR_AUTH = 77`). -/
theorem omtn_replay_always_rejected (st : ReplayState) (hinv : ReplayInv st)
    (ep nseq ep' nseq' : Nat)
    (hseen : (ep, nseq) ∈ st.accepted)
    (holder : tsLe (ep', nseq') (ep, nseq)) :
    acceptFrame st ep' nseq' = none := by
  have hlt_seen : tsLt (ep, nseq) (st.minEpoch, st.minSeq) := hinv (ep, nseq) hseen
  have hlt_old : tsLt (ep', nseq') (st.minEpoch, st.minSeq) := tsLe_lt_trans holder hlt_seen
  have hnotle : ¬ tsLe (st.minEpoch, st.minSeq) (ep', nseq') := tsLt_le_not hlt_old
  unfold acceptFrame
  have hbf : tsLeBool (st.minEpoch, st.minSeq) (ep', nseq') = false := by
    cases h : tsLeBool (st.minEpoch, st.minSeq) (ep', nseq') with
    | false => rfl
    | true => exact absurd ((tsLeBool_iff _ _).mp h) hnotle
  simp [hbf]

/-! ## 5. Broken-Model Negative Controls (Proving Non-Vacuity) -/

/-- Negative control 1: overlapping `OMCAPS01` sections fail `CapsuleV2Valid`; a broken verifier
    that only checks `off + len ≤ fileLen` admits overlapping sections. -/
def secOresBad : CapSection := { tag := 1, off := 200, len := 100, sha := 42 }
def secChipBad : CapSection := { tag := 2, off := 250, len := 100, sha := 99 }

def brokenCapsuleCheck (fileLen : Nat) (secs : List CapSection) : Bool :=
  secs.all (fun s => decide (s.off + s.len ≤ fileLen))

theorem neg_overlapping_capsule_rejected :
    ¬ CapsuleV2Valid 1 42 350 [secOresBad, secChipBad] ∧
    brokenCapsuleCheck 350 [secOresBad, secChipBad] = true ∧
    secChipBad.off < secOresBad.off + secOresBad.len := by
  refine ⟨?_, by decide, by decide⟩
  intro hv
  have hcont := hv.2.2.2.1
  have h1 := hcont.2.2.2.1
  simp [secOresBad, secChipBad] at h1

/-- Negative control 2: `OMEM01` rejects conflicting output (`equivocation_mismatch`, `exit 77`),
    whereas a broken store that blindly appends violates `MemoStoreValid`. -/
def brokenMemoPut {H : Type} (hash : List UInt8 → H) (store : List (MemoEntry H))
    (semHash : H) (inBytes outBytes : List UInt8) : List (MemoEntry H) :=
  store ++ [{ semId := semHash, inSha := hash inBytes, outBytes := outBytes, outSha := hash outBytes }]

theorem neg_omem_equivocation_rejected :
    let idHash : List UInt8 → List UInt8 := id
    let s1 : List (MemoEntry (List UInt8)) :=
      [{ semId := [1], inSha := [2], outBytes := [3], outSha := [3] }]
    memoPut idHash s1 [1] [2] [4] = none ∧
    ¬ MemoStoreValid idHash (brokenMemoPut idHash s1 [1] [2] [4]) := by
  refine ⟨by decide, ?_⟩
  intro hv
  have heq := hv.2
    { semId := [1], inSha := [2], outBytes := [3], outSha := [3] } (by simp [brokenMemoPut])
    { semId := [1], inSha := [2], outBytes := [4], outSha := [4] } (by simp [brokenMemoPut])
    rfl rfl
  simp at heq

/-- Negative control 3: `OMTN01` rejects replaying `(1, 5)`; a broken state machine setting
    `minSeq := nseq` instead of `nseq + 1` admits an exact replay! -/
def brokenAcceptFrame (st : ReplayState) (ep nseq : Nat) : Option ReplayState :=
  if tsLeBool (st.minEpoch, st.minSeq) (ep, nseq) then
    some { minEpoch := ep, minSeq := nseq, accepted := (ep, nseq) :: st.accepted }
  else
    none

theorem neg_omtn_replay_rejected :
    (match acceptFrame initReplayState 1 5 with
     | some st1 => acceptFrame st1 1 5 = none
     | none => False) ∧
    (match brokenAcceptFrame initReplayState 1 5 with
     | some st1 => (brokenAcceptFrame st1 1 5).isSome = true
     | none => False) := by
  simp [acceptFrame, brokenAcceptFrame, initReplayState, tsLeBool]

end OmegaResir.ContainersMesh

#print axioms OmegaResir.ContainersMesh.oressd01_strict_under_4kb
#print axioms OmegaResir.ContainersMesh.omcaps_v2_layout_sound
#print axioms OmegaResir.ContainersMesh.memo_empty_valid
#print axioms OmegaResir.ContainersMesh.omem_put_preserves_determinism
#print axioms OmegaResir.ContainersMesh.omem_put_rejects_equivocation
#print axioms OmegaResir.ContainersMesh.tsLeBool_iff
#print axioms OmegaResir.ContainersMesh.tsLt_trans
#print axioms OmegaResir.ContainersMesh.tsLt_irrefl
#print axioms OmegaResir.ContainersMesh.tsLe_lt_trans
#print axioms OmegaResir.ContainersMesh.tsLt_le_not
#print axioms OmegaResir.ContainersMesh.initReplayState_inv
#print axioms OmegaResir.ContainersMesh.omtn_watermark_strictly_advances
#print axioms OmegaResir.ContainersMesh.omtn_accept_preserves_inv
#print axioms OmegaResir.ContainersMesh.omtn_replay_always_rejected
#print axioms OmegaResir.ContainersMesh.neg_overlapping_capsule_rejected
#print axioms OmegaResir.ContainersMesh.neg_omem_equivocation_rejected
#print axioms OmegaResir.ContainersMesh.neg_omtn_replay_rejected
