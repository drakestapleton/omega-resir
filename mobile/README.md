# Principia on a Pixel

Run a short Omega code completion offline with a static ARM64 command-line program.
The first build targets the Principia Gen4 balanced checkpoint. Its training task is
code completion. It has no chat, medical, navigation or emergency-response validation.

The [verification record](../receipts/PIXEL-20261211/README.md) covers macOS and
Linux ARM64 CPU execution. Android execution, performance, energy use and device
compatibility still need a physical test. This developer build uses USB debugging.
An installable app and camera interface are future work.

## Try the private device kit

Use one trusted, authorized ARM64 Pixel with USB debugging. Confirm the phone
shown by `adb devices -l` before copying anything. From the kit directory, check
the hashes and create a fresh directory on the phone. If the directory already
exists, use a different name throughout to protect existing files.

```sh
shasum -a 256 -c SHA256SUMS.txt
adb devices -l
adb -d shell 'getprop ro.product.cpu.abi && getconf PAGE_SIZE'
adb -d shell 'mkdir -m 700 /data/local/tmp/omega-gen4'
adb -d push pocket balanced.p16 merges4096.bin /data/local/tmp/omega-gen4/
adb -d shell 'cd /data/local/tmp/omega-gen4 && chmod 700 pocket && sha256sum pocket balanced.p16 merges4096.bin'
```

Compare the three hashes against the local manifest. With the phone in airplane
mode and Wi-Fi off, keep USB connected for the console and run the following.

```sh
adb -d shell 'cd /data/local/tmp/omega-gen4 && ./pocket balanced.p16 merges4096.bin "fn main" 4'
```

The expected continuation starts with a space and contains a line break.
Its ten bytes in hex are `20 74 6f 20 69 6e 74 0a 72 65`. With four output
tokens the last word is incomplete. Use 16 for a longer completion. The phone
runs the model, and the terminal displays the output. No network calls are
present in the runner. The files stay on the phone after the command exits.
Disable USB debugging when finished.

For an exact test, keep timing on stderr and hash only stdout.

```sh
adb -d shell -T 'cd /data/local/tmp/omega-gen4 && ./pocket balanced.p16 merges4096.bin "fn main" 4' > completion.bin
shasum -a 256 completion.bin
```

Expect `c23f2d6be7c393166d0c1085dc28d3311ca465cbbfa8e827814fa124c93dfdb6`.
The elapsed nanoseconds include prompt processing and generation, excluding
startup verification. Measure wall time separately. To try the smaller build,
copy `balanced.p8` too and substitute its filename. Its predictions can differ.

## Rebuild from source

Use the repository's pinned Mac compiler from the project root. The target line
selects the native Mac packer and layout checker. The runner defaults to a
static ARM64 Linux executable. No model files belong in source control.

```sh
mkdir -p build/mobile
(printf 'target a64macos\n'; cat mobile/pack.om) | ~/.local/bin/omc > build/mobile/pack
(printf 'target a64macos\n'; cat mobile/align.om) | ~/.local/bin/omc > build/mobile/align
chmod 700 build/mobile/pack build/mobile/align
codesign -s - -f build/mobile/pack
codesign -s - -f build/mobile/align
~/.local/bin/omc < mobile/pocket.om > build/mobile/raw
build/mobile/align < build/mobile/raw > build/mobile/pocket
chmod 700 build/mobile/pocket
```

With a trusted matching checkpoint and its original 4,096-entry BPE merge file,
set `CK` and `MERGES` to their local paths. Check the exit status of each pack.
Failed conversions can leave partial streams, which the runner rejects.

```sh
cd build/mobile
umask 077
./pack "$CK" 16 > balanced.p16.tmp && mv balanced.p16.tmp balanced.p16
./pack "$CK" > balanced.p8.tmp && mv balanced.p8.tmp balanced.p8
cp "$MERGES" merges4096.bin
shasum -a 256 pocket balanced.p16 balanced.p8 merges4096.bin > SHA256SUMS.txt
```

## How it works

- `pack.om` checks the 144-byte OLLMCK03 header, exact length, supported shape,
  and payload checksum across parameters and both optimizer banks. It retains
  only the parameters. Each 128-weight block uses a little-endian f64 scale
  and 128 biased values. The wide format stores high bytes followed by low
  bytes. Both formats end in a little-endian FNV-1a checksum of the packed
  blocks. This detects accidental corruption. Use trusted files and compare
  independent hashes before deployment.
- `pocket.om` validates the tokenizer and packed stream. It reads one matrix
  at a time and multiplies directly from quantized bytes. It runs 12 distinct
  layers in 20 applications, repeating layers 2 through 9 with independent
  key and value history. The context holds 64 positions including a start
  token and the requested continuation. Greedy decoding stops at token zero
  or the requested limit of 1 through 32 tokens. The runner uses scalar CPU
  math, f64 accumulation and an approximation to the softmax exponential.
  Repeated file reads trade a smaller working set for memory traffic. OS
  file cache consumption is additional to the process's resident memory.
- `align.om` checks the seeded two-segment ELF layout and raises the advertised
  segment alignment to 16 KiB only when offsets and addresses already satisfy it.
  The ARM64 kernel still has to accept and execute the result on the phone.
- `Pocket.lean` models layer selection, cache indices, weight offsets and sizes.
  Check with Lean 4.35.0. It does not certify generated code or model accuracy.
  The negative control was rejected when it allowed a 21st cache slot.
  The proof checks reported `sorry_count=0`, `native_decide_count=0` and
  `axioms=[propext, Quot.sound]`.

## Pixel development plan

1. Verify both formats on a real phone, recording OS build, page size, first
   token delay, peak memory, sustained decode rate, battery and thermal state.
   Use the same prompt suite, cold and warm, and check resume after interruption.
2. Profile matrix reads and multiply time. Compare a tiled ARM SIMD kernel with
   the scalar output before changing the default. Bound work on thermal or
   memory pressure and support cancellation.
3. Add the Android app lifecycle, signed packaging, local model storage and
   touch interface in Omega. Keep inference offline. Validate any scanned
   recipe as bounded data against preinstalled operations.
4. Train and evaluate a tool-selection model with held-out questions, explicit
   abstention and independently tested calculators before field use.
