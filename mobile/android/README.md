# Omega Pocket for ARM64 Android

Omega Pocket runs Principia Gen4 code completion and three field calculators
on the phone. Open **Code** and tap **Run locally**. The default prompt
`fn main` with eight output tokens completes a short Omega function.

```text
fn main to int
ret 0
end
```

For field math open **Tools → Ask**. Try **15.6 L, 3 people, 2 days**,
check the three quantities and tap **Use these values**. The Split
calculator shows 2.600 L per person per day. The tools-only build also
supports this flow.

Principia is a small experimental code model. In a [separate test of 12
functions](../../receipts/PIXEL-FIELD-20261211/README.md), both phone
formats copied the checkpoint's continuations exactly. None produced the
expected first expression. Review every suggestion. Generated text is never
executed by the app. The model has no conversational or emergency-response
training.

- **Code** accepts up to 128 bytes from the local keyboard. Tap the draft or
  use the arrows to move the cursor. Swipe vertically in a long draft. Pick
  4, 8, 16 or 32 output tokens. The prompt, start token and budget must fit
  in 64 tokens together. Stop or leave the app to interrupt computation.
- **Full view** shows the entire reply across pages. Tap a line to keep the
  text through that line, then choose **Add selection to prompt**. Tap the
  same line again to select the whole reply. Check the length before adding.
- **Device** runs a four-token check with `fn main`. **Check all 3** also
  checks `fn add` and `Hello` at six tokens each. The checks keep the prompt
  and budget and replace the previous completion. The timing describes the
  last sample only. [The test record](../../receipts/PIXEL-ANDROID-20261211/README.md)
  explains the format-specific reference bytes.
- **Tools** estimates ideal battery runtime, splits a supply equally and
  computes walking time at a fixed speed. Tap a value to enter a new number.
  These are arithmetic tools. They cannot assess a person's needs or route
  conditions. Conversion losses and breaks change real outcomes.

## Ask for a field calculation

Each request stays local and can have up to 128 ASCII characters. The
button above the three tool tabs opens **Ask**. Tap a sample to preview
it or type in the question box. The editor has a number and symbol page.

| Tool | Try typing | Ideal result |
| --- | --- | --- |
| Battery | `How long will my 240 Wh battery run a 30 W lamp?` | 8 hours |
| Split | `Split 15.6 L among 3 people for 2 days` | 2.600 L per person per day |
| Travel | `Walk 12 km at 4.8 km/h` | 2 hours 30 minutes |

- With numbers, supply every quantity once with its unit. Use a period for
  decimals, up to four whole digits and two fractional digits. Counts of
  people and days must be positive whole numbers. The parser accepts a
  limited set of English words and units. For an unrecognized question
  use the example format or edit the calculator directly.
- Without numbers, a small word classifier can suggest a tool. For example,
  `Can my battery power a lamp?` opens a suggestion for the runtime
  calculator. The app learns word counts at startup from 36 fixed phrases
  in `labels.txt`. It requires two distinct terms each found in at least
  two phrases of the same class and in no other class. Conflicting terms
  block the suggestion. **Open calculator** leaves current quantities as
  they were. The classifier cannot determine if a device is compatible.
- Only **Use these values** copies quantities from a complete preview.
  Check units first. These calculations never rely on a generated response.
  Neither the question nor its result changes the Code draft.
- On the calculator keypad, a fifth whole digit after a four-digit value,
  a third fractional digit or a second decimal point blocks **Apply**.
  Tap **Delete** to reset the entry, then retype the value. **Cancel**
  keeps the previous value.

## What runs locally

The APK declares no permissions. It includes no network transport, camera,
model download or separate inference runtime. The app keeps drafts in memory
and writes no history. Android can discard the activity. The keypad, font
rasterizer, screen drawing, model computation, binary linker, manifest, icon
and package writer are seeded Omega. Android provides NativeActivity, system
fonts, window and input APIs, threading, memory and thermal services. The
system libraries imported by the app are `libandroid.so` and `libc.so`.
Android signing and device management are external host operations.

## Install a trusted local build

The source repository contains no private weights, signing credentials or
APK. The 16-bit build is the default. It matched the Helix reference on
three short prompts. The smaller 8-bit build differed on one. A tools-only
build needs no model files. All three use the same application ID and replace
one another when installed with the same signer.

On an authorized ARM64 Pixel, use one USB device and check the model before
installing. If the application ID already exists, confirm that it is your
own previous prototype before using an in-place update. Keep the existing
key for updates. Do not remove other installations or application data.

```sh
adb -d shell getprop ro.product.model
adb -d shell getprop ro.product.cpu.abi
adb -d shell getconf PAGE_SIZE
adb -d shell pm path io.interplane.omega.pocket
adb -d install Omega-Pocket.apk
adb -d shell am start -W -n io.interplane.omega.pocket/android.app.NativeActivity
```

For an offline test, switch on airplane mode, turn off Wi-Fi and tap
**Device → Check all 3**. Expect **All three samples matched**. Return to
**Code** and try your own prompt. No cable or companion computer is needed
to use the installed app. Turn off USB debugging when done.

## Build on Apple Silicon

Run these commands from the repository root. Use the Mac compiler pinned by
`verify_mac.sh` and an installed Android build-tools directory in `BT` for
signature and alignment checks. The manifests target API 35 with a minimum
of 28. Device testing is limited to the configurations in the test record.

```sh
set -eu
umask 077
OMC="$HOME/.local/bin/omc"
test "$(shasum -a 256 "$OMC" | cut -d' ' -f1)" = 31e72871859828e19493d7395b9c70ff52e6f318bf1a8739863536d1897e2a72
mkdir -p build/android
B="$PWD/build/android"
cd mobile/android
for unit in link manifest apk
do
  (printf 'target a64macos\n' && cat "$unit.om") | "$OMC" > "$B/$unit"
  chmod 700 "$B/$unit"
  codesign -s - -f "$B/$unit"
done
(printf 'target a64macos\nom2\n' && cat palette.om png.om paint.om art.om icon.om) | "$OMC" > "$B/icon"
chmod 700 "$B/icon"
codesign -s - -f "$B/icon"
"$B/icon" > "$B/pocket.png"
"$B/manifest" > "$B/AndroidManifest.xml"
"$B/manifest" --resources > "$B/resources.arsc"
(printf 'object\nom2\n' && cat platform.om engine.om palette.om field-layout.om layout.om \
  samples.om editing.om activity.om pressure.om memory.om worker.om tokens.om simd.om \
  model.om decode.om file.om font.om outline.om typeface.om paint.om resources.om text.om \
  art.om shell.om code.om editor.om device.om tools.om calculator.om field-input.om \
  field-route.om keys.om ask.om app.om) | "$OMC" > "$B/app.obj"
"$B/link" "$B/app.obj" labels.txt > "$B/libmain.so"
```

For a reproducible tools-only APK, run the next block. To bundle a model
instead, supply the **absolute** merge and weight paths as the last two
arguments to `apk`. The [original packer instructions](../README.md) explain
how to convert an authorized matching balanced checkpoint. Verify asset
hashes independently before packaging. An interrupted writer may leave a
partial stream. Only sign after the builder exits successfully.

```sh
cd "$B"
./apk AndroidManifest.xml libmain.so resources.arsc pocket.png > unsigned.apk
# With private assets, replace the line above with the following command.
# ./apk AndroidManifest.xml libmain.so resources.arsc pocket.png "$MERGES" "$WEIGHTS" > unsigned.apk
```

Use a dedicated private prototype key. Set `KS` and `ALIAS` to the keystore
path and alias. Allow the signing tool to prompt for the password.

```sh
"$BT/apksigner" sign --ks "$KS" --ks-key-alias "$ALIAS" --v1-signing-enabled false \
  --v3-signing-enabled true --v4-signing-enabled false --out Omega-Pocket.apk unsigned.apk
"$BT/apksigner" verify --verbose Omega-Pocket.apk
"$BT/zipalign" -c -P 16 4 Omega-Pocket.apk
"$BT/aapt2" dump permissions Omega-Pocket.apk
shasum -a 256 Omega-Pocket.apk
```

## Reproduce the checks

From `mobile/android`, with `B` and `OMC` as above, run the controls on the Mac.

```sh
(printf 'target a64macos\nom2\n' && cat engine.om cases.om field-layout.om layout.om pressure.om \
  samples.om editing.om tools.om test.om) | "$OMC" > "$B/controls"
chmod 700 "$B/controls"
codesign -s - -f "$B/controls"
"$B/controls"
if "$B/controls" unexpected; then exit 1; else test "$?" -eq 2; fi
(printf 'target a64macos\nom2\n' && cat engine.om palette.om field-layout.om \
  field-fixture.om layout.om editing.om field-input.om resources.om tools.om \
  keys.om field-route.om field-test.om) | "$OMC" > "$B/fields"
chmod 700 "$B/fields"
codesign -s - -f "$B/fields"
"$B/fields" < labels.txt
"$B/fields" field-cases.tsv < labels.txt
if "$B/fields" < /dev/null; then exit 1; else test "$?" -eq 3; fi
lean PocketAndroid.lean
lean Field.lean
```

The 64 lines in `field-cases.tsv` are ordered regression cases. The first
column encodes a suggested calculator (1 to 3), a preview in the same order
(4 to 6), no match (7) or invalid input (8). The checker also verifies the
exact quantities for the twelve numeric examples. Exit 10 means a count
mismatch. Exit 11 through 74 gives ten plus the first failing line number.
Exit 76 or 77 indicates a keyboard regression.

Use the default compiler target for the ARM64 command objects. These
commands produce Linux CPU test binaries using the same Omega linker.

```sh
(printf 'object\nom2\n' && cat matrix-test.om) | "$OMC" > "$B/matrix-test.obj"
"$B/link" "$B/matrix-test.obj" > "$B/matrix-test"
for impl in simd scalar
do
  (printf 'object\nom2\n' && cat engine.om probe.om file.om tokens.om "$impl.om" \
    model.om decode.om) | "$OMC" > "$B/$impl.obj"
  "$B/link" "$B/$impl.obj" > "$B/$impl"
done
```

On ARM64 Linux, in the directory containing the resulting binaries, use
the public matrix test first. It returns zero on bitwise equality. Five
invalid input shapes must each exercise the trap path.

```sh
chmod 700 matrix-test simd scalar
./matrix-test
set --
for count in 1 2 3 4 5
do
  set -- "$@" x
  if ./matrix-test "$@"; then exit 1; else test "$?" -eq 111; fi
done
```

With the two trusted model assets present, compare output separately from
timing. Each stderr file contains four lines giving input tokens including
the start token, output tokens, first token nanoseconds and total compute
nanoseconds. Timing starts after validation and tokenization. It includes
prompt processing. The app divides generated count by total compute time.

```sh
./simd "$WEIGHTS" "$MERGES" 'fn main' 4 > simd.out 2> simd.time
./scalar "$WEIGHTS" "$MERGES" 'fn main' 4 > scalar.out 2> scalar.time
cmp simd.out scalar.out
sha256sum simd.out
```

## Implementation boundaries

- The linker accepts trusted seeded ARM64 objects. The object entry points
  and native argument layouts are specific to this app and its CPU probes.
  It is not a loader for externally supplied programs.
- The package stores the library and assets uncompressed at 16 KiB offsets.
  The read-only weight mapping lives only for one inference job. The worker
  verifies the model checksum and scales on first use in the activity and
  the tokenizer on every call. The trusted APK signature authenticates the
  installed package. The internal checks detect accidental corruption.
- A single worker signals the main looper. Cancellation is checked within
  a layer stack and during the payload scan. Prediction checks memory and
  thermal status between tokens. A reported severe or higher thermal state
  interrupts the run. If available, a reading of available memory must
  cover the model plus 64 MiB at admission and 64 MiB while running. This
  is a heuristic. The OS can still reclaim memory or terminate a process.
- The 16-bit and 8-bit kernels widen quantized values into f64 lanes. They
  preserve the scalar multiplication and addition order. The Lean model
  covers the declared arithmetic bounds and calculator floor rule. It does
  not certify machine code, hardware performance or model accuracy.
  Lean 4.36.0 checked all ten theorems with `sorry_count=0`,
  `native_decide_count=0` and `axioms=[propext, Quot.sound]` across the file.
  The negative control was rejected when it allowed a 33rd output token.
  `Field.lean` adds seven arithmetic checks for the new storage and input
  bounds. It passed with the same aggregate axiom set. Accepting a 129th
  question byte failed the negative control.
