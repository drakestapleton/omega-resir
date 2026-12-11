# Omega Pocket 0.3.0 on ARM64 Android, 2026-12-11

[Build and test](../../mobile/android/README.md) the implementation at
`07c2f955efc59db9b14a1cf2f534377973495a38` on parent
`4d7b2d9c68a220e8137e42671828a7f6a7102dcb`. Package `io.interplane.omega.pocket`,
version code 3, minimum API 28, target API 35.

Both ARM64 emulators ran the app in airplane mode with Wi-Fi off. No
physical Pixel was available to ADB for this run. Battery cost, real
thermal response, hardware throughput and sustained use remain unmeasured.
CPU only. gpu_silicon=NOT_RUN

## Asking for a calculation

The app counts words across 36 built-in phrases, 12 for each of the three
tools. It suggests a calculator without changing numbers. Quantities with
units take a separate deterministic path. Only a confirmed preview can
apply them. Principia has no role in tool selection or arithmetic.

| [Handwritten cases](../../mobile/android/field-cases.tsv) | Passed |
| --- | ---: |
| Suggest the expected tool without changing values | 12/12 |
| Decline an ambiguous or unrelated question | 12/12 |
| Match the tool and every quantity in calculator order | 12/12 |
| Reject missing, conflicting, invalid or unsupported quantities | 28/28 |

One evaluation per case on each of Apple Silicon, Spark ARM64 and emulated
x86-64 Linux. Each target passed all 64 cases. Each case checks the result
before and after confirmation and checks sentinels in the code editor and
reply. There were no identical whole questions among the 36 training lines.
The cases reuse domain vocabulary. These are regression tests, with no
claim about accuracy on arbitrary questions.

On Android, a 25 W fan with a 72 Wh battery gave 2 h 53 min ideal runtime.
The question named the load first. Splitting 15.6 L among three people
over two days gave 2.600 L per person per day. Walking 12 km at 4.8 km/h
gave 2 h 30 min. Entering 8.5 km at 3.4 km/h with the external keyboard
gave the same time. The Android 15 Code screenshots before and after that
last question were byte-identical. A weather question gave no match.

## Model fidelity and correctness

The 155,476,992-parameter Principia Gen4 balanced checkpoint and both
encodings use the [same model and BPE inputs](../PIXEL-20261211/README.md).
[Three built-in checks](../PIXEL-ANDROID-20261211/README.md) have
format-specific references. The 16-bit references agree with the original
Helix run on 3/3. The 8-bit references agree on 2/3 and differ on `fn add`.

| ARM64 emulator | Page size | Signed APKs read back by SHA-256 | 16-bit vs built-in | 8-bit vs built-in |
| --- | ---: | ---: | ---: | ---: |
| Android 15, API 35 | 4 KiB | 3/3 | 3/3 | 3/3 |
| Android 16, API 36 | 16 KiB | 3/3 | 3/3 | 3/3 |

For an additional comparison we fixed [twelve short prompts](prompts.tsv)
before sampling. They exclude the three built-in prompts. We did not audit
overlap with model training data. Each system got one greedy continuation
of up to eight tokens per prompt. Each mobile format returned eight tokens
on ten prompts and six on two. The phone engine ran as a native command
on the Android 16 emulator. The original reference ran on the Spark CPU.

| System | Entire continuation equal to Helix | Exact first expression |
| --- | ---: | ---: |
| Helix with original checkpoint | reference | 0/12 |
| Omega ARM64 16-bit | 12/12 | 0/12 |
| Omega ARM64 8-bit | 12/12 | 0/12 |

For byte equality we used `cmp` on all stdout bytes including whitespace.
For the expression score we compared the first line, trimmed of surrounding
spaces, against column three. Neither an alternate equivalent expression
nor a partial answer receives credit. This is a small exact-match test.
It does not measure general program semantics. The sum, difference and
product prompts all produced `add mul a b 3`. The app never executes output.

The [handwritten answers](expected.om) compile and pass concrete checks
on the Mac, Spark, emulated x86-64 and in the Omega Harness sandbox.
Replacing the sum by hand with `add mul a b 3` compiled but exited 12 on
inputs 7 and 4 on the Mac and in the sandbox. The original returned 0
with `POCKET_TARGETS PASS`.

To repeat the comparison, replace the literal `\n` in column two with
a line break, preserving both spaces before `ret` and no trailing newline.
Use the [native probe](../../mobile/android/README.md#reproduce-the-checks)
for each encoding and the reference executable from the Helix checkout
at `0565d430f39a5b64f1b9bf393d8d191d54bdb171`. The reference executable
SHA-256 was `62b9d6b5f152e7e73fc592453444b2f8f7c8fa100d8647dd34b92d58756058b9`.
Run these commands on their respective hosts with the matching assets.
The model files and signed packages stay private.

```sh
./ollm-gb10 sample "$CK" 1 8 0 "$PROMPT" "$MERGES" > helix.out
./simd "$WEIGHTS" "$MERGES" "$PROMPT" 8 > mobile.out 2> mobile.time
```

[Reference output hashes](continuations.sha256) correspond to IDs 01–12.
The additional `fn main` control is excluded from both denominators.

## Review, negative controls and reproduction

- Codex reviewed the implementation against its parent. The first keyboard
  path lost punctuation in `4.8 km/h`. A separate touch path saved `10000`
  as `1000`. Both failures were reproduced. The fix preserves US keyboard
  punctuation and rejects excess digits and repeated points on both paths.
  The new touch regression failed with exit 21 before the fix. The corrected
  build blocked the extra whole and fractional digits and accepted a valid
  entry after Delete. A negative keyboard entry also blocked Apply.
- `POCKET_CONTROLS PASS`, `POCKET_FIELDS PASS` and `POCKET_QUERIES PASS`
  on all three host targets. Empty labels failed with exit 3. Changing
  the first class failed with 11. Changing 25 W to 24 W on row 25 while
  retaining the correct class failed with 35. The unchanged matrix probe
  passed and its five invalid calls each returned 111.
- Android 15 showed a System UI delay during emulator startup. Tests ran
  after recovery. On Android 16, during a 32-token job and after Stop,
  total PSS samples were 329,530 and 34,314 KiB. APK mapping PSS fell from
  294,726 to 310 KiB. These are point samples. Simulated thermal status 3
  interrupted a job and prevented a restart. After reset, status was 0
  with override off and all three samples passed again.
- All three final packages verified with Android v3 signatures and passed
  16 KiB alignment checks. Each manifest requested zero permissions.
  Each contained a single ARM64 library and no DEX. Mac and Spark seeded
  builds produced identical objects, libraries and unsigned APKs. A fresh
  Mac build following the guide reproduced the tools APK and CPU probes.
  The x86-64 Linux host tools under QEMU reproduced the tools APK from
  the same ARM64 object.
- Strict Omega Inspector scans returned CLEAN. Its app scan reported
  256 of 293 functions. A second scan placed the UI modules earlier for
  coverage. Both reported two register advisories and zero spills.
  The independent Omega MCP compiler matched its own harness PIN. Its
  object differed from the two RESIR builds and was excluded from the APK.
- Lean 4.36.0 checked the ten prior and seven new arithmetic theorems.
  The new checks cover storage bounds, fixed-point amounts, vote counts,
  calculator slots and division remainders under the stated assumptions.
  Aggregate `sorry_count=0`, `native_decide_count=0`,
  `axioms=[propext, Quot.sound]`. The negative control was rejected when
  it admitted byte 129. These proofs do not cover native code or model quality.
- Isolated builds printed `MAC_RESIR_GATE PASS` and `SPARK_RESIR_GATE PASS`.
  Live GPU and multi-host transport were outside this mobile CPU check.
  All six earlier Pixel entries passed. The preceding Android manifest
  passed 42/42 at its public revision `4d7b2d9`. The original manifest
  passed 151/151 at `749ec83`. Eight paths already differed from that
  baseline on the parent, namely AGENTS.md, README.md, chips.tsv,
  resir_cc.om, resir_rv64.om, resir_sm121.om, verify_mac.sh and
  verify_spark.sh. This release adds an Android link in the root README
  and leaves earlier manifests and receipts intact.

```text
SHA-256                                                          Artifact
31e72871859828e19493d7395b9c70ff52e6f318bf1a8739863536d1897e2a72 Mac omc
6ac2b1e7bd9b37f8800a0199960f9cb8170707d9fc58f51f3f00125a2d070173 Spark omc
34d611ca0415eab1728d3234911d90e74af17ba9ab0c581d559f48274d7ca6d3 Omega Harness omc
5858bb982b3dc528ff34791a95f4cc958285e1a025138fa74240bca2747baf60 app.obj
f94fef4c33a2d19060af9977d42c8849c9f03536287810e08b1130b1d36e7364 libmain.so
35bd4fe7e207c79898a3213896c803389b14cb18d8d55f7bd69af470cfd0dfb5 unsigned 16-bit APK
f0dde664a3b1a723cd3b95a9ca181f5dcabf6f0db2e68fb72cc1514dc8d4fe08 unsigned 8-bit APK
3ad6bf6dcdc65ff5002e37854ce87ea517831478bf1a5bd0ff427278ebc455d3 unsigned tools APK
31e63e27c928054b81737f1094127e8b3be4be7b64a293624d94e90a176d1926 SIMD probe
```
