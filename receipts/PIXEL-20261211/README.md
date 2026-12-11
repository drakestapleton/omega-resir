# Principia ARM64 CPU verification, 2026-12-11

The [runner and reproduction steps](../../mobile/README.md) target the Pixel
debugging shell. ADB listed no authorized device. Android launch, throughput,
battery and thermal results are outstanding. CPU tests only. gpu_silicon=NOT_RUN

## Comparison with Helix

One Gen4 balanced OLLMCK03 checkpoint, 155,476,992 parameters, 4,096 BPE
entries, 12 layers, 20 layer applications. Original training file size
3,731,447,952 bytes. The same tokenizer and three hand-picked prompts were
used throughout. Greedy Helix CPU sampling used seed 1, temperature 0 and
the output token budgets below. Each comparison covers the entire emitted
byte string including whitespace. No holdout or task-accuracy claim.

| Prompt | Output budget | 8-bit vs Helix | 16-bit vs Helix |
| --- | ---: | --- | --- |
| `fn main` | 4 | equal | equal |
| `fn add` | 6 | differs at byte 2 | equal |
| `Hello` | 6 | equal | equal |

Both Apple Silicon and Spark ARM64 produced the same bytes for each of the
six runs. The 16-bit build matched 3/3 reference continuations. The 8-bit
build matched 2/3. Use 16-bit first for device testing. These samples are
too small to measure general model quality.

Reference stdout SHA-256 in prompt order, followed by the divergent 8-bit output.

```text
c23f2d6be7c393166d0c1085dc28d3311ca465cbbfa8e827814fa124c93dfdb6
c7b7071ddd68526d4904b10c1ce34a90d8898432876a685e2b2d48a16256e07c
6bbebcf1aadb54af169af5cf01e46e97054a6cd5bc4ff83cf1bfeb6ae91e58a0
4daf814f8cd6b868e0fbf143a664294e2da0a6928bb2be5e8a58ca58965511d1
```

## Inputs and artifacts

Model files remain private. The Mac and Spark conversions agreed on both
packed streams. The ARM64 executable was rebuilt independently on Spark,
checked for identical bytes, and executed there. Its two static load
segments advertise 0x4000 alignment. The host compiler's raw ELF differed
at only the two segment alignment fields. The x86 Linux check was compilation only.

```text
SHA-256                                                          Bytes      Artifact
7aeb295d0b79184b254220a662445d622189faa13950c13e58983e4065553e16 3731447952 CK03
4fd61161e6903eb75b0c0ba427b010ab5de4977e1a920be788366f811446c996      15384 BPE
a36f055e0033ff44805a399cf02addd3b42c150b7c72cee341bb6177ab756c94  165194320 ORES8P01
f6c35cf7365316f695569062e192e8023426d319ce8fe2bf27da74d021a1c392  320671312 ORESWP01
b341cf8e5a2b50fac2029a7ac3eb531accee4320fc509b7bae8b4206b97232b3      16300 pocket-arm64
```

Compiler SHA-256 values for Mac, Spark, and the separate Omega Harness MCP
compile check, respectively.

```text
31e72871859828e19493d7395b9c70ff52e6f318bf1a8739863536d1897e2a72
6ac2b1e7bd9b37f8800a0199960f9cb8170707d9fc58f51f3f00125a2d070173
34d611ca0415eab1728d3234911d90e74af17ba9ab0c581d559f48274d7ca6d3
```

## Checks

- A count of 33 returned 2, an oversized context returned 3, and truncated
  weights and a one-byte tokenizer mutation returned 14. A mismatched
  checkpoint returned 12. The layout checker rejected x86 ELF with 12.
- Strict Omega Inspector scans passed on all three compilation units.
- Lean 4.35.0 checked the arithmetic model with `sorry_count=0` and
  `native_decide_count=0`. The cache and weight proofs used
  `axioms=[propext, Quot.sound]`. The order and size proofs used none.
  The negative control was rejected when the cache proof allowed layer 20.
- The existing Mac and Spark regression suites passed in isolated copies.
  They exercise RESIR independently of the mobile comparisons. Live GPU
  and three-host mesh runs were outside this CPU test.
- All 151 original manifest entries verify against the archived baseline
  at 749ec83. At the parent of this change, eight tracked source and
  documentation paths had advanced beyond those hashes. This change
  leaves every prior manifest path untouched.
