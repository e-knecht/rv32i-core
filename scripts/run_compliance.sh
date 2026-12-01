#!/usr/bin/env bash
# Runs every rv32ui compliance test on core_single and reports a pass count.

cd "$(dirname "$0")/.."          # always run from the repo root

TESTS_DIR=third_party/riscv-tests/isa/rv32ui
OUT=build/tests
SIM=build/core_single/Vcore_single_tb
SKIP="fence_i ma_data"                   # not RV32I (Zifencei extension)

mkdir -p "$OUT"

# Build the simulation once, from current source
make build-core_single || { echo "Simulation build failed"; exit 1; }

# Builds one test's code and data hex files.
#   $1 = path to the .S file, $2 = test name (e.g. "add")
build_test() {
    local src=$1
    local name=$2
    # TODO: your three steps, chained with && so a failure in any step makes
    #       the whole function fail:
    #   1. gcc (linker script + include paths) -> $OUT/$name.elf
    #   2. objcopy .text -> $OUT/$name.bin  and  .data -> $OUT/${name}_data.bin
    #   3. od | tr each .bin -> $OUT/$name.hex  and  $OUT/${name}_data.hex
    riscv64-unknown-elf-gcc -march=rv32i -mabi=ilp32 -nostdlib \
    -T sw/env/link.ld \
    -I sw/env -I third_party/riscv-tests/isa/macros/scalar \
    -o "$OUT/$name.elf" "$src" && \
    riscv64-unknown-elf-objcopy -O binary \
    -j .text "$OUT/$name.elf" "$OUT/$name.bin" && \
    riscv64-unknown-elf-objcopy -O binary \
    -j .data "$OUT/$name.elf" "$OUT/${name}_data.bin" && \
    od -An -tx4 -v -w4 "$OUT/$name.bin" | tr -d ' ' > "$OUT/$name.hex" && \
    od -An -tx4 -v -w4 "$OUT/${name}_data.bin" | tr -d ' ' > "$OUT/${name}_data.hex";
}

passed=0
failed=0
skipped=0
failed_list=""

for src in "$TESTS_DIR"/*.S; do
    name=$(basename "$src" .S)

    if [[ " $SKIP " == *" $name "* ]]; then
        echo "SKIP  $name"
        skipped=$((skipped + 1))
        continue
    fi

    if ! build_test "$src" "$name"; then
        echo "BUILD FAIL  $name"
        failed=$((failed + 1))
        failed_list="$failed_list $name"
        continue
    fi

    args="+PROGRAM=$OUT/$name.hex"
    if [ -s "$OUT/${name}_data.hex" ]; then
        args="$args +DATA=$OUT/${name}_data.hex"
    fi

    if "$SIM" $args > "$OUT/$name.log" 2>&1; then
        echo "PASS  $name"
        passed=$((passed + 1))
    else
        echo "FAIL  $name   (see $OUT/$name.log)"
        failed=$((failed + 1))
        failed_list="$failed_list $name"
    fi
done

total=$((passed + failed))
echo
echo "$passed / $total passed  ($skipped skipped: $SKIP)"
[ -n "$failed_list" ] && echo "Failed:$failed_list"
[ "$failed" -eq 0 ]              # script's exit code: success only if nothing failed
