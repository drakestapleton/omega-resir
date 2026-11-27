# Launch Thread Draft — `omega-resir` (Public Lighthouse Style)

*Visuals ready (< 1 MB JPEG, checked with `ls -lh`):*
- Tweet 1 attachment: [assets/omega-resir-hero-twitter.jpg](file:///Users/drakestapleton/workspace/omega-resir/assets/omega-resir-hero-twitter.jpg) (`278 KB`)
- GitHub Social Preview / Tweet 4 card: [assets/omega-resir-social-card.jpg](file:///Users/drakestapleton/workspace/omega-resir/assets/omega-resir-social-card.jpg) (`213 KB`)

---

### Tweet 1 (Main Hook + Hero Architecture Visual)
Most software forces you into three separate worlds: high-level math on top, C++/LLVM in the middle, vendor GPU SDKs at the bottom.

We built `omega-resir`: one 20-line plain-text recipe, one editable spreadsheet (`chips.tsv`), and one pure-Omega compiler that checks physical memory limits before targeting 24 chips and 8 backends.

Nothing is for sale. No login, no email wall, no telemetry. Reproduce every check locally in 3 seconds.

---

### Tweet 2 (The Physics Check & What It Actually Blocks)
Instead of hoping a loop won't spill into slow system memory at runtime, `omega-resir` checks physics laws before building a single byte:

- `DRAM_LOAD` inside a fast loop -> compile refusal (`exit 71`)
- Asking for `98 KB` scratchpad on a `64 KB` GPU -> passes Blackwell/Xe2, refuses Strix Halo (`exit 72`)
- Asking for `48` registers on a `15`-register x86-64 CPU -> caught before emit (`exit 72`)
- Corrupted 1-bit reverse pass -> traps deterministically (`exit 110`)

---

### Tweet 3 (Verified Output Numbers + Plain Comparison)
From the exact same 20-line input (`SEMANTIC_ID=1813e3e5...`), all checked with 5-trial runs:

- DGX Spark Grace ARM64 (`0` dynamic deps): `1.637 ms` best X925 (`12.51B` bit-passes/s)
- Apple Silicon MacBook Mach-O: `3.452 ms` median (`100%` bit-exact output parity)
- Universal `.wasm` (built once on Spark): `1.491 ms` Spark Node / `1.660 ms` Mac Node (`rev_err=0`)
- Static `308 B` RISC-V ELF (`EM_RISCV=243`) & x86-64 ELF: verified in QEMU + mutant caught

---

### Tweet 4 (1-Line Chip Maintenance + Honest Hardware Line)
Adding future silicon shouldn't mean rewriting a compiler. We tested appending a brand-new `future-chip-2030` row straight into `chips.tsv` with zero code edits — `resir_cc` loaded it dynamically and enforced its memory cap on the spot.

Blunt honesty on what is NOT run live yet: Vulkan SPIR-V, Intel Xe2/Xe3, and Blackwell SM121 SASS (`monk_check`, `0` hazards) passed static/ISA verification today, **not** physical GPU silicon execution (our Spark GPU currently sits unbound on Linux awaiting console bare-metal boot).
