#!/bin/bash
# Build the MI210 cache-policy ladder and mix instruments.
# Needs the staged gfx90a toolchain (clang, llc, ld.lld).
#   BIN=/path/to/toolchain/bin [ROCM=/opt/rocm-7.2.1] [OUT=/some/scratch] ./build.sh
# Outputs never land in this directory: OUT must sit outside every Git tree.
set -e
: "${BIN:?set BIN to the gfx90a toolchain bin directory}"
ROCM="${ROCM:-/opt/rocm-7.2.1}"
SRC="$(cd "$(dirname "$0")" && pwd)"
OUT="${OUT:-/tmp/mi210-cache-policy-ladder}"
mkdir -p "$OUT"
if [ -e "$OUT/.git" ] || git -C "$OUT" rev-parse --show-toplevel >/dev/null 2>&1; then
  echo "OUT must be outside every Git tree: $OUT" >&2
  exit 1
fi
cd "$OUT"
for src in ladder mix2 mix3; do
  "$BIN/clang" -cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a \
      -x hip -fcuda-is-device -O2 -emit-llvm "$SRC/$src.hip" -o "$src.ll"
  "$BIN/llc" -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -verify-machineinstrs \
      -filetype=obj "$src.ll" -o "$src.o"
  "$BIN/ld.lld" -shared "$src.o" -o "$src.hsaco"
  "$BIN/llvm-objdump" -d --mcpu=gfx90a "$src.o" > "$src.dump"
done
g++ -std=c++17 -D__HIP_PLATFORM_AMD__ -I"$ROCM/include" "$SRC/host.cpp" \
    -L"$ROCM/lib" -Wl,-rpath,"$ROCM/lib" -lamdhip64 -o ladder
g++ -std=c++17 -D__HIP_PLATFORM_AMD__ -I"$ROCM/include" "$SRC/host_mix.cpp" \
    -L"$ROCM/lib" -Wl,-rpath,"$ROCM/lib" -lamdhip64 -o mix
echo "built in $OUT. run under the GPU lock:"
echo "  ~/mi210_lock $OUT/ladder $OUT/ladder.hsaco"
echo "  ~/mi210_lock $OUT/mix $OUT/mix2.hsaco m"
echo "  ~/mi210_lock $OUT/mix $OUT/mix3.hsaco f"
