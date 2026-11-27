# Launch Thread Draft — `omega-resir` (Public Lighthouse Style)

*Visuals ready (< 1 MB JPEG, checked with `ls -lh`):*
- Tweet 1 attachment: `assets/omega-resir-hero-twitter.jpg` (`278 KB`)
- GitHub Social Preview / Tweet 4 card: `assets/omega-resir-social-card.jpg` (`213 KB`)

---

### Tweet 1 (Main Hook + Hero Architecture Visual)
Most compute stacks force three separate worlds on you: high-level math on top, C++/LLVM/Node in the middle, vendor GPU SDKs at the bottom.

We built `omega-resir` cleanly in pure seeded Omega (`OM-2`): zero HTTP, zero HTML/JS/Node, zero C/LLVM/CUDA.

One plain-text recipe, one editable 24-chip spreadsheet (`chips.tsv`), native binaries across architectures, a `< 4 KB` compile-on-arrival seed (`ORESSD01`), a self-verifying universal capsule (`OMCAPS01`), and a pure-Omega native Mac AppKit HUD.

Nothing for sale. No login, no email wall, no telemetry. Reproduce locally in seconds.

---

### Tweet 2 (The Physics Check & What It Actually Blocks)
Instead of hoping a loop won't spill into slow RAM at runtime, `omega-resir` checks hardware physics laws before generating a single instruction:

- `DRAM_LOAD` inside a resident loop -> compile refusal (`exit 71`)
- Asking for `98 KB` scratchpad on a `64 KB` GPU -> passes Blackwell/Xe2, refuses Strix Halo (`exit 72`)
- Asking for `48` registers on a `15`-register x86-64 CPU -> caught before emit (`exit 72`)
- 1-bit invariant tampering or seed/capsule tampering -> fail-closed (`exit 110` / `74` / `75`)

---

### Tweet 3 (Wolfram-Verified Multi-Silicon Numbers — ORES01 + ORES02 W4 Transformer)
From one pure `.ores` recipe across 5-trial runs (zero floating-point drift on `ORES02` W4 transformer: identical `LAYER_OUT_HASH=11707745888376377915` everywhere):

- DGX Spark Grace ARM64 (`0` dynamic deps): `365.04 ms` median on 4,000 W4 transformer passes (`10,958` layers/s — `1.47×` faster than Apple Silicon, `11.03×` faster than x86-64 QEMU), `1.639 ms` median on `ORES01` (`12.53B` bit-passes/s peak)
- Apple Silicon Mach-O: `538.35 ms` median (`ORES02`), `3.061 ms` median (`ORES01`, `8/8` exact)
- Static `308 B` RISC-V ELF (`EM_RISCV=243`) & x86-64 ELF: verified in QEMU + mutants caught
- Native AppKit HUD + `2,173 B` `ORESSD01` pure seed + `167,543 B` `OMCAPS01` 9-section capsule verified locally

---

### Tweet 4 (1-Line Chip Maintenance + Honest Hardware Line)
Supporting future silicon shouldn't mean rewriting a compiler. Appending a brand-new `future-chip-2030` row straight into `chips.tsv` worked dynamically with zero compiler recompiles.

Blunt honesty on what is NOT run live yet: Intel Xe2/Xe3 (`intel_xe_isa check` exit `0`) and Blackwell SM121 SASS (`monk_check`, `0` hazards, `stall_ref=200`) passed static/ISA verification today — **not** physical GPU card execution (Spark PCI `000f:01:00.0` sits unbound on Linux awaiting console bare-metal boot).
