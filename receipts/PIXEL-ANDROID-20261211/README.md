# Omega Pocket on ARM64 Android, 2026-12-11

[Build and run](../../mobile/android/README.md) from the implementation at
`0831d1a965f73570ec600631e1470b9a6a126068`, based on
`981310f760f03e40507eb125a750cb3c4a8c635f`. The package is
`io.interplane.omega.pocket` 0.2.0, version code 2, min API 28, target 35.

Both model formats passed their three built-in sample checks on two
ARM64 emulators with airplane mode enabled and Wi-Fi off. A physical
Pixel was unavailable to ADB during this run. Phone speed, battery cost,
thermal behavior and sustained performance remain unmeasured.
CPU only. gpu_silicon=NOT_RUN

## Results

The [earlier comparison](../PIXEL-20261211/README.md) gives the training
checkpoint, BPE and packed weight hashes and all four continuation hashes.
The input is Principia Gen4 balanced with 155,476,992 parameters. The app
checks the prompt token count including the start token, generated count,
output length, format and every byte after the worker finishes. Each
encoding has its own reference for the second prompt.

| Prompt | Input tokens | Output tokens | Bytes | 16-bit vs Helix | 8-bit vs Helix |
| --- | ---: | ---: | ---: | --- | --- |
| `fn main` | 5 | 4 | 10 | equal | equal |
| `fn add` | 4 | 6 | 12 | equal | differs |
| `Hello` | 4 | 6 | 25 | equal | equal |

| Android emulator | Page size | 16-bit vs its reference | 8-bit vs its reference |
| --- | ---: | ---: | ---: |
| 15, API 35 | 4 KiB | 3/3 | 3/3 |
| 16, API 36 | 16 KiB | 3/3 | 3/3 |

The denominator is three fixed prompts, reused from development. No
held-out evaluation or conversational benchmark was performed. The
8-bit build matched two of the three original Helix continuations.
The 16-bit build matched all three. Arbitrary prompts can produce
nonsense or repeated code.

The separate eight-token default for `fn main` completed a function
returning zero. The CPU continuation had SHA-256
`b8a94afb2bb6b119a160d6dfdf04697b47bc461631887d70d65f83d2c93c374b`.
The 16-bit app displayed the same continuation, including at 1008 × 2244.
After reviewing this one example, we added the OM-2 header and final line
break and checked it separately with the harness and Mac compilers. The
program returned 0 with empty stdout. Removing the closing `end` gave
diagnostic 15. The app never compiles or executes model output.

## Runtime and failure cases

- Installed package hashes on API 36 matched the signed files for all
  three variants. The tools-only package opened the calculators and
  identified the missing model. The signature verifier reported v3.
  Alignment checks at 16 KiB passed. The manifests requested zero
  permissions. All APKs contained one ARM64 library and no DEX files.
- The local editor, selection through a line, append and interrupted jobs
  were exercised. The battery screen gave 2 h 30 min for 100 Wh at 40 W.
  Calculator checks also covered 15.6 L split among three people over two
  days and 12 km at 4.8 km/h. Results were 2.600 L per person per day
  and 2 h 30 min respectively.
- On API 36, pressing Stop during a 32-token 16-bit job cut it short.
  Two `dumpsys meminfo` snapshots gave total PSS of 350,216 KiB during
  computation and 34,168 KiB after stopping. The corresponding APK
  mapping PSS fell from 313,017 KiB to 297 KiB. These are individual
  emulator samples. They are neither peaks nor hardware measurements.
- Leaving the activity mid-job interrupted it. On return the UI showed
  six generated tokens and Stopped. The quick check then matched all ten
  bytes. A simulated thermal status of 3 on the emulator blocked a start
  and interrupted a separate running job. Reset was confirmed at 0 with
  override off. Memory admission used synthetic low, missing, truncated
  and malformed counter inputs. No device was forced out of memory.
- Two separately signed API 35 test packages used the same library with
  a one-byte change in either the tokenizer or the 8-bit weight payload.
  Each returned its corresponding validation error and no completion.
  The native probe rejected a wrong model length, damaged BPE, budget
  33 and an overlong context with exits 4, 5, 2 and 3 and empty stdout.
- Damaging the seeded object at offsets 0 and 72 caused linker exits 11
  and 12. Invalid library, tokenizer and weight inputs to the package
  builder returned 14, 15 and 16.

## CPU comparison

Spark ARM64 CPU 5, nice 19, single thread, `fn main` with four output
tokens, same 16-bit weights and BPE. The scalar and SIMD probes used the
same model and prompt code. Each pair ran scalar first. All 20 stdout
streams had the same SHA-256, including the warm-up. The table gives
compute nanoseconds after tokenization, including the prompt. The median
of nine timed runs was 6,939,413,034 ns scalar and 581,733,496 ns SIMD,
a ratio of 11.93 on this workload and host.

| Pair | Scalar ns | SIMD ns |
| --- | ---: | ---: |
| Warm-up | 7112171384 | 592262718 |
| 1 | 6978612247 | 519021302 |
| 2 | 6992710888 | 556746950 |
| 3 | 6945088411 | 584162711 |
| 4 | 7128449525 | 568137139 |
| 5 | 6898386547 | 582710793 |
| 6 | 6934380410 | 581733496 |
| 7 | 6908075619 | 580542005 |
| 8 | 6908611293 | 798430067 |
| 9 | 6939413034 | 593267504 |

The matrix probe checked 9,344 f64 result bit patterns against a
scalar computation for four shapes across both precisions. It checked a
sentinel after each result. All matched. Five invalid calls trapped with
exit 111 for misaligned column count, short input, zero rows, offset at
EOF and 4,224 columns.

## Reproduction and review

The Mac and Spark compiler hashes below match the pins enforced by the
current RESIR verification scripts. Both built the same object, shared
library and three unsigned packages byte for byte. A fresh Mac build using
the guide reproduced the tools package. The x86-64 Linux host utilities
under QEMU also reproduced the icon, manifest, resources, library and
tools package from the same ARM64 object. The harness compiler matched
its own PIN. Its independent compilation check produced a different
object and was excluded from packaging.

```text
SHA-256                                                          Artifact
31e72871859828e19493d7395b9c70ff52e6f318bf1a8739863536d1897e2a72 Mac compiler
6ac2b1e7bd9b37f8800a0199960f9cb8170707d9fc58f51f3f00125a2d070173 Spark compiler
34d611ca0415eab1728d3234911d90e74af17ba9ab0c581d559f48274d7ca6d3 Omega Harness compiler
614d0881a036ad223723f4251ab5376b9d1399fd1531ee10bb5d19e3670c1be3 app.obj
b23b02d0d5974a1aa62de6a029de870f0a000f4400ef58bc918da4af5a697fc4 libmain.so
dcbe998f50f8589c81ac7bbb0533440a8b527b635baf427765cbe01105e7c235 unsigned 16-bit APK
85763f7b8efba5dd41bd1b27eaea29fcdaa0dee4f542f827dae6dd17818d589c unsigned 8-bit APK
c4c018329d8a9753deeedb277168f7c93732783bade4184813be5ec7cf055465 unsigned tools APK
31e63e27c928054b81737f1094127e8b3be4be7b64a293624d94e90a176d1926 SIMD probe
e0f2bae9e6c94109b9156315c4f99fd9f4a92471f4c61e0407a585770147a7c2 scalar probe
```

- Codex reviewed the implementation against its parent. Checks cover
  worker lifetime, draft isolation, fixed offsets, binary input validation
  and false positives in sample verification. An earlier memory callback
  alone did not reliably signal pressure on the emulator. The reviewed
  build also checks available memory before mapping and between tokens
  where readable. If unavailable, the fixed arena and OS callbacks remain.
  The eight-token preset avoids a partial first example. The 8-bit drift
  remains visible in the comparison and the guide recommends 16-bit.
- `POCKET_CONTROLS PASS` on Mac, Spark and emulated x86-64 Linux.
  Each of 94 byte positions across the six expected strings was changed
  by one low-bit flip in turn. Every mismatch, truncated length and
  zeroed generated-token count was rejected.
- Strict Omega Inspector scans returned CLEAN for all nine assembled
  units. The activity had two register advisories and zero spills.
  Lean 4.36.0 checked the ten arithmetic contracts locally and through
  the Lean tool. Aggregate `sorry_count=0`, `native_decide_count=0`,
  `axioms=[propext, Quot.sound]`. The negative control was rejected
  when the reply proof allowed a 33rd output token.
  The contracts assume the layouts in the source. They do not verify
  native code or predictions.
- In isolated trees, `sh verify_mac.sh` printed `MAC_RESIR_GATE PASS` and
  `sh verify_spark.sh` printed `SPARK_RESIR_GATE PASS`. No live GPU or
  multi-host mesh runs were performed for this CPU-only change.
- All six entries of the prior Pixel manifest still pass. The original
  151-entry manifest passes at its archived baseline `749ec83`. Eight
  source paths already differed on the parent, namely AGENTS.md,
  README.md, chips.tsv, resir_cc.om, resir_rv64.om, resir_sm121.om,
  verify_mac.sh and verify_spark.sh. This change touches none of those
  paths and leaves all previous receipts unchanged.
