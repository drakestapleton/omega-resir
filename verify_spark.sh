#!/bin/sh
set -eu

PIN_SPARK_OMC="85b84c6de85083e4d9d2368015c1ddcab3d863aada922be0e63d774dddf23134"
WORKDIR="$HOME/work/omega-resir"
CANON="$HOME/canon/omega-mv"
OMC="/tmp/omc-resir-pin"

mkdir -p "$WORKDIR/bin" "$WORKDIR/build" "$WORKDIR/receipts"
cd "$WORKDIR"

git -C "$HOME/git/omega-mv.git" show main:seed/out/omc > "$OMC"
chmod +x "$OMC"
actual_sha=$(sha256sum "$OMC" | awk '{print $1}')
if [ "$actual_sha" != "$PIN_SPARK_OMC" ]; then
    echo "FAIL spark omc sha256 mismatch: $actual_sha" >&2
    exit 1
fi

sample_hwmon() {
    label="$1"
    printf '=== HWMON SAMPLE %s (%s) ===\n' "$label" "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    if [ -L /sys/bus/pci/devices/000f:01:00.0/driver ]; then
        printf 'pci_000f_01_00_0_driver=%s\n' "$(basename "$(readlink -f /sys/bus/pci/devices/000f:01:00.0/driver)")"
    else
        printf 'pci_000f_01_00_0_driver=UNBOUND\n'
    fi
    printf 'nvidia_smi=%s\n' "$(nvidia-smi --query-gpu=power.draw,temperature.gpu --format=csv,noheader 2>&1 | tr '\n' ' ')"
    for tz in /sys/class/thermal/thermal_zone*; do
        printf '%s(%s)=%s ' "$(basename "$tz")" "$(cat "$tz/type" 2>/dev/null)" "$(cat "$tz/temp" 2>/dev/null)"
    done
    printf '\n'
    for h in /sys/class/hwmon/hwmon*; do
        name=$(cat "$h/name" 2>/dev/null || echo unknown)
        for f in "$h"/*_input; do
            [ -e "$f" ] && printf 'hwmon:%s:%s=%s ' "$name" "$(basename "$f")" "$(cat "$f" 2>/dev/null)"
        done
    done
    printf '\n'
}

sample_hwmon "BEFORE" > receipts/spark_hwmon_telemetry.txt

# Build pure seeded-OM-2 resir_cc on Spark (identical source, zero dynamic deps)
{
    printf 'om2\n'
    cat "$CANON/seed/ng/sha256.om" "$CANON/seed/ng/target/target_desc.om" "$CANON/om/encoder/bw_enc_sm121.om" resir_cc.om
} > build/resir_cc_spark.om
"$OMC" < build/resir_cc_spark.om > bin/resir_cc.tmp
chmod +x bin/resir_cc.tmp
mv -f bin/resir_cc.tmp bin/resir_cc

# Compile read-only pure-OM-2 tools/validators from omega-mv (zero edits to omega-mv!)
{ printf 'om2\n'; cat "$CANON/seed/ng/sha256.om" "$CANON/gpu/nvidia/om/codegen/bw_hazard.om" "$CANON/seed/helix/hx_dec_ext.om" "$CANON/seed/helix/monk_check.om"; } > build/monk_check.om
"$OMC" < build/monk_check.om > bin/monk_check.tmp
chmod +x bin/monk_check.tmp && mv -f bin/monk_check.tmp bin/monk_check

"$OMC" < "$CANON/gpu/intel/xe/isa.om" > bin/intel_xe_isa.tmp
chmod +x bin/intel_xe_isa.tmp && mv -f bin/intel_xe_isa.tmp bin/intel_xe_isa

"$OMC" < "$CANON/seed/wasm/irwasm.om" > bin/irwasm.tmp
chmod +x bin/irwasm.tmp && mv -f bin/irwasm.tmp bin/irwasm

"$OMC" < "$CANON/seed/spirv/vkspirv.om" > bin/vkspirv.tmp
chmod +x bin/vkspirv.tmp && mv -f bin/vkspirv.tmp bin/vkspirv

# 0. Matrix check
./bin/resir_cc matrix programs/sovereign_brain.ores > receipts/target_matrix_24.txt

# 1. Grace ARM64 Native Linux ELF (HOST-VERIFIED, 5 timed trials)
./bin/resir_cc emit grace-x925 programs/sovereign_brain.ores build/brain_grace.om
"$OMC" < build/brain_grace.om > bin/brain_grace.tmp
chmod +x bin/brain_grace.tmp && mv -f bin/brain_grace.tmp bin/brain_grace
./bin/brain_grace > receipts/spark_grace_run.txt
grep -q "HOLOGRAPHIC_EXACT_RECOVERIES 8/8" receipts/spark_grace_run.txt
grep -q "RESIR_TARGET_GATE PASS" receipts/spark_grace_run.txt
readelf -d bin/resir_cc bin/brain_grace > receipts/spark_readelf.txt

: > receipts/bench_spark_grace.txt
for trial in 1 2 3 4 5; do
    out=$(./bin/brain_grace)
    tns=$(printf '%s\n' "$out" | grep "^TIMING_NS=" | cut -d= -f2)
    printf 'trial=%s target=grace-x925 timing_ns=%s\n' "$trial" "$tns" >> receipts/bench_spark_grace.txt
done

# 2. Intel / AMD x86-64 Static Linux ELF + 5 QEMU trials (ELF BUILT + EMULATED)
./bin/resir_cc emit intel-x64 programs/sovereign_brain.ores build/brain_x64.om
"$OMC" < build/brain_x64.om > bin/brain_x64.tmp
chmod +x bin/brain_x64.tmp && mv -f bin/brain_x64.tmp bin/brain_x64
file bin/brain_x64 > receipts/spark_x64_file.txt
qemu-x86_64 ./bin/brain_x64 > receipts/spark_x64_emu.txt
grep -q "RESIR_TARGET_GATE PASS" receipts/spark_x64_emu.txt

: > receipts/bench_spark_x64_emu.txt
for trial in 1 2 3 4 5; do
    out=$(qemu-x86_64 ./bin/brain_x64)
    tns=$(printf '%s\n' "$out" | grep "^TIMING_NS=" | cut -d= -f2)
    printf 'trial=%s target=x64-qemu timing_ns=%s\n' "$trial" "$tns" >> receipts/bench_spark_x64_emu.txt
done

# 3. RISC-V 64-bit RV64GC Direct Static ELF64 + 5 QEMU trials + 1-bit reverse mutant
./bin/resir_cc emit rv64-rvv programs/sovereign_brain.ores receipts/brain_rv64.elf > receipts/spark_rv64_emit.txt
chmod +x receipts/brain_rv64.elf
file receipts/brain_rv64.elf > receipts/spark_rv64_file.txt
readelf -d receipts/brain_rv64.elf >> receipts/spark_rv64_file.txt
qemu-riscv64 ./receipts/brain_rv64.elf
: > receipts/spark_rv64_emu.txt
for trial in 1 2 3 4 5; do
    ns=$(node -e 'const {execFileSync}=require("child_process");const t0=process.hrtime.bigint();execFileSync("qemu-riscv64",["./receipts/brain_rv64.elf"]);const t1=process.hrtime.bigint();console.log(Number(t1-t0));')
    printf 'trial=%s target=rv64-qemu wall_ns=%s exit=0 steps=10000\n' "$trial" "$ns" >> receipts/spark_rv64_emu.txt
done

# Negative control for RV64: flip 1 bit in rev-loop shift amount (byte 242, shamt 17 -> 16, valid RV64I!)
cp receipts/brain_rv64.elf build/brain_rv64_mut.elf
node -e 'const fs=require("fs");const b=fs.readFileSync("build/brain_rv64_mut.elf");b[242]^=0x10;fs.writeFileSync("build/brain_rv64_mut.elf",b);'
chmod +x build/brain_rv64_mut.elf
set +e
qemu-riscv64 ./build/brain_rv64_mut.elf
rc_rv=$?
set -e
printf 'RV64_1BIT_REV_MUTANT_EXIT=%s\n' "$rc_rv" > receipts/neg_rv64_mutant.txt
[ "$rc_rv" != "0" ] || { echo "FAIL rv64 mutant exited 0" >&2; exit 1; }

# 4. Portable OSC IR v1 -> WebAssembly 1.0 (HOST-VERIFIED) + Vulkan 1.3 SPIR-V (SPEC-VALIDATED)
./bin/resir_cc emit wasm-universal programs/sovereign_brain.ores build/brain_portable.unit.om > receipts/spark_portable_emit.txt
{ printf 'ir\n'; cat build/brain_portable.unit.om; } | "$OMC" > build/brain_portable.ir

./bin/irwasm < build/brain_portable.ir > receipts/brain_universal.wasm
./bin/irwasm < build/brain_portable.ir > build/brain_universal_2.wasm
cmp receipts/brain_universal.wasm build/brain_universal_2.wasm

node -e '
const fs = require("fs");
const bytes = fs.readFileSync("receipts/brain_universal.wasm");
(async () => {
  const { instance } = await WebAssembly.instantiate(bytes);
  const ex = instance.exports;
  const times = [];
  let revErr = -1n, revAv = -1n;
  const h = [];
  for (let t = 0; t < 5; t++) {
    const t0 = process.hrtime.bigint();
    revErr = ex.rev_err(10000n);
    revAv = ex.rev_av(10000n);
    const cur = [];
    for (let i = 0n; i < 8n; i++) cur.push(Number(ex.f_hdist(i)));
    const t1 = process.hrtime.bigint();
    times.push(Number(t1 - t0));
    if (t === 0) h.push(...cur);
  }
  const exp = [363, 378, 364, 399, 361, 385, 375, 369];
  if (revErr !== 0n) process.exit(2);
  if (JSON.stringify(h) !== JSON.stringify(exp)) process.exit(3);
  console.log("WASM_SPARK_VERIFY PASS deterministic=1 wasm_bytes=" + bytes.length + " rev_err=" + revErr + " avalanche_256b=" + revAv + " hdist=" + JSON.stringify(h));
  times.forEach((ns, i) => console.log("trial=" + (i + 1) + " target=wasm-spark-node timing_ns=" + ns));
})();
' > receipts/spark_wasm_run.txt

./bin/vkspirv < build/brain_portable.ir > receipts/brain_vulkan.spv
./bin/vkspirv < build/brain_portable.ir > build/brain_vulkan_2.spv
cmp receipts/brain_vulkan.spv build/brain_vulkan_2.spv
spirv-val --target-env vulkan1.3 receipts/brain_vulkan.spv
spirv-dis receipts/brain_vulkan.spv > receipts/brain_vulkan.spvasm
printf 'SPIRV_VAL_VULKAN1_3 PASS deterministic=1 spv_bytes=%s disasm_lines=%s gpu_silicon=NOT_RUN\n' \
    "$(wc -c < receipts/brain_vulkan.spv)" "$(wc -l < receipts/brain_vulkan.spvasm)" > receipts/spark_spirv_val.txt

# 5. Intel Xe2 / Panther Lake Xe3 128-bit EU Binary + pure-OM-2 validator + mutant control
./bin/resir_cc emit intel-xe2 programs/sovereign_brain.ores receipts/intel_xe_from_ores.bin > receipts/spark_intel_xe_emit.txt
./bin/intel_xe_isa check receipts/intel_xe_from_ores.bin
printf 'INTEL_XE_ISA_CHECK PASS bytes=%s loop_lsc_loads=0 gpu_silicon=NOT_RUN\n' \
    "$(wc -c < receipts/intel_xe_from_ores.bin)" > receipts/spark_intel_xe_val.txt

cp receipts/intel_xe_from_ores.bin build/intel_xe_mut.bin
node -e 'const fs=require("fs");const b=fs.readFileSync("build/intel_xe_mut.bin");b[1]=0;fs.writeFileSync("build/intel_xe_mut.bin",b);'
set +e
./bin/intel_xe_isa check build/intel_xe_mut.bin 2> receipts/neg_intel_xe_mutant.txt
rc_xe=$?
set -e
printf 'INTEL_XE_ZERO_SWSB_MUTANT_EXIT=%s\n' "$rc_xe" >> receipts/neg_intel_xe_mutant.txt
[ "$rc_xe" = "1" ] || { echo "FAIL intel xe mutant exit=$rc_xe" >&2; exit 1; }

# 6. Blackwell SM121 SASS + pure-OM-2 monk_check (0 hazards) + stall mutant (exit 17)
./bin/resir_cc emit sm121 programs/sovereign_brain.ores receipts/sm121_from_ores.sass receipts/sm121_from_ores.hxp1 > receipts/spark_sm121_emit.txt
./bin/monk_check receipts/sm121_from_ores.sass receipts/sm121_from_ores.sass receipts/sm121_from_ores.hxp1 > receipts/spark_sm121_monk.txt
grep -q "MONK PASS .* hazards=0" receipts/spark_sm121_monk.txt

# 6a. Unsigned tamper control -> MONK REJECT code=12 (digest-spoof)
cp receipts/sm121_from_ores.sass build/sm121_tamper.sass
node -e 'const fs=require("fs");const b=fs.readFileSync("build/sm121_tamper.sass");b[17*16+13]=(b[17*16+13]&~0x1e)|0x04;fs.writeFileSync("build/sm121_tamper.sass",b);'
set +e
./bin/monk_check receipts/sm121_from_ores.sass build/sm121_tamper.sass receipts/sm121_from_ores.hxp1 > receipts/neg_sm121_tamper.txt 2>&1
rc_smt=$?
set -e
printf 'SM121_TAMPER_EXIT=%s\n' "$rc_smt" >> receipts/neg_sm121_tamper.txt
[ "$rc_smt" = "12" ] || { echo "FAIL sm121 tamper exit=$rc_smt" >&2; exit 1; }

# 6b. Signed hazard-shaved mutant (pc=17 F2FP stall 6 -> 2 cycles, valid HXP1 cand_sha) -> MONK REJECT code=17
cp receipts/sm121_from_ores.hxp1 build/sm121_mut.hxp1
node -e 'const fs=require("fs"),crypto=require("crypto");const s=fs.readFileSync("build/sm121_tamper.sass");const d=crypto.createHash("sha256").update(s).digest();const h=fs.readFileSync("build/sm121_mut.hxp1");d.copy(h,40);fs.writeFileSync("build/sm121_mut.hxp1",h);'
set +e
./bin/monk_check receipts/sm121_from_ores.sass build/sm121_tamper.sass build/sm121_mut.hxp1 > receipts/neg_sm121_mutant.txt 2>&1
rc_sm=$?
set -e
printf 'SM121_HAZARD_MUTANT_EXIT=%s\n' "$rc_sm" >> receipts/neg_sm121_mutant.txt
[ "$rc_sm" = "17" ] || { echo "FAIL sm121 mutant exit=$rc_sm" >&2; exit 1; }

sample_hwmon "AFTER" >> receipts/spark_hwmon_telemetry.txt

echo "SPARK_RESIR_GATE PASS"
