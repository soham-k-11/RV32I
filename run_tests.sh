#!/usr/bin/env bash
# Build and run RV32I tests on your core.
#
# Usage:
#   ./run_tests.sh              run your own tests and the official rv32ui tests
#   ./run_tests.sh own          only tests in tests/own
#   ./run_tests.sh official     only the official riscv-tests
#   ./run_tests.sh add beq      only the named tests
#
# Settings (override with environment variables):
#   RTL_DIR    folder with your processor design    (default: rtl)
#   SIM_DIR    simulation-only wrapper and memories (default: sim)
#   TB         top-level testbench                  (default: tb/tb_top.v)
#   RISCV_TESTS path to a riscv-tests checkout      (default: riscv-tests)
#   CROSS      toolchain prefix                     (default: riscv64-unknown-elf-)

set -u
cd "$(dirname "$0")"

RTL_DIR=${RTL_DIR:-rtl}
SIM_DIR=${SIM_DIR:-sim}
TB=${TB:-tb/tb_top.v}
RISCV_TESTS=${RISCV_TESTS:-riscv-tests}
CROSS=${CROSS:-riscv64-unknown-elf-}
BUILD=build

CFLAGS="-march=rv32i -mabi=ilp32 -mno-relax -nostdlib -nostartfiles -T tests/env/link.ld \
        -I tests/env -I $RISCV_TESTS/isa/macros/scalar"

# Not part of the 37+3 instructions this core implements
SKIP_OFFICIAL="fence_i ma_data"

mkdir -p "$BUILD"

# ---- compile the RTL once (program files are passed as parameters) ----
RTL_FILES=$(ls "$RTL_DIR"/*.v "$RTL_DIR"/*.sv 2>/dev/null)
if [ -z "$RTL_FILES" ]; then
    echo "No .v or .sv files found in $RTL_DIR"; exit 1
fi
SIM_FILES=$(ls "$SIM_DIR"/*.v "$SIM_DIR"/*.sv 2>/dev/null)
if [ -z "$SIM_FILES" ]; then
    echo "No .v or .sv files found in $SIM_DIR"; exit 1
fi

build_test () {   # $1 = source file, $2 = test name
    local src=$1 name=$2 extra=""
    case "$src" in *.c) extra="tests/env/crt0.S -O2 -ffreestanding -fno-builtin" ;; esac
    ${CROSS}gcc $CFLAGS $extra -o "$BUILD/$name.elf" "$src" || return 1
    ${CROSS}objdump -d -M no-aliases "$BUILD/$name.elf" > "$BUILD/$name.dump"
    ${CROSS}objcopy -O binary -j .text "$BUILD/$name.elf" "$BUILD/$name.text.bin"
    ${CROSS}objcopy -O binary -j .data "$BUILD/$name.elf" "$BUILD/$name.data.bin"
    od -An -v -tx4 -w4 "$BUILD/$name.text.bin" | tr -d ' ' > "$BUILD/$name.text.hex"
    od -An -v -tx4 -w4 "$BUILD/$name.data.bin" | tr -d ' ' > "$BUILD/$name.data.hex"
    # $readmemh needs at least one word
    [ -s "$BUILD/$name.data.hex" ] || echo "00000000" > "$BUILD/$name.data.hex"
}

run_test () {     # $1 = test name
    local name=$1
    iverilog -g2012 -o "$BUILD/$name.sim" \
        -P tb_top.PROG=\"$BUILD/$name.text.hex\" \
        -P tb_top.DATA=\"$BUILD/$name.data.hex\" \
        $RTL_FILES $SIM_FILES "$TB" 2> "$BUILD/$name.compile.log" || {
            echo "COMPILE  $name (see $BUILD/$name.compile.log)"; return 1; }
    vvp -n "$BUILD/$name.sim" | grep -E "^(PASS|FAIL|TIMEOUT)|^  x" \
        | sed "s#$BUILD/\($name\)\.text\.hex#\1#"
}

# ---- collect tests ----
declare -a SRCS=()
mode=${1:-all}
if [ "$mode" = "all" ] || [ "$mode" = "own" ]; then
    SRCS+=(tests/own/*.S tests/own/*.c)
fi
if [ "$mode" = "all" ] || [ "$mode" = "official" ]; then
    if [ -d "$RISCV_TESTS/isa/rv32ui" ]; then
        SRCS+=("$RISCV_TESTS"/isa/rv32ui/*.S)
    else
        echo "riscv-tests not found at $RISCV_TESTS (git clone https://github.com/riscv-software-src/riscv-tests)"
    fi
fi
if [ "$mode" != "all" ] && [ "$mode" != "own" ] && [ "$mode" != "official" ]; then
    for n in "$@"; do
        for f in tests/own/$n.S tests/own/$n.c "$RISCV_TESTS/isa/rv32ui/$n.S"; do
            [ -f "$f" ] && SRCS+=("$f")
        done
    done
fi

pass=0; fail=0
for src in "${SRCS[@]}"; do
    [ -f "$src" ] || continue
    name=$(basename "${src%.*}")
    case " $SKIP_OFFICIAL " in *" $name "*) continue ;; esac
    if ! build_test "$src" "$name" 2> "$BUILD/$name.build.log"; then
        echo "BUILD    $name (see $BUILD/$name.build.log)"; fail=$((fail+1)); continue
    fi
    out=$(run_test "$name")
    echo "$out"
    case "$out" in PASS*) pass=$((pass+1)) ;; *) fail=$((fail+1)) ;; esac
done

echo "----------------------------------------"
echo "Passed: $pass   Failed: $fail"
[ "$fail" -eq 0 ]
