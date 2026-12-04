#!/bin/bash
# Build the MI210 dependent-load latency probe. BIN = staged gfx90a toolchain bin.
#   BIN=/path/to/toolchain/bin [ROCM=/opt/rocm-7.2.1] [OUT=/scratch/dir] ./build-lat.sh
# Run: ~/mi210_lock $OUT/lat $OUT/lat.hsaco
# CSV: KB_per_wf,wf_per_cu,KB_per_cu,total_MB,kernel,ilp,hops,us,ns_per_round,ns_per_load
set -e
: "${BIN:?set BIN}"
ROCM="${ROCM:-/opt/rocm-7.2.1}"
SRC="$(cd "$(dirname "$0")" && pwd)"
OUT="${OUT:-/tmp/mi210-lat}"
mkdir -p "$OUT"; cd "$OUT"
if git -C "$OUT" rev-parse --show-toplevel >/dev/null 2>&1; then
  echo "OUT must sit outside every Git tree: $OUT" >&2
  exit 1
fi
"$BIN/clang" -cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x hip \
    -fcuda-is-device -O2 -emit-llvm "$SRC/lat.hip" -o lat.ll
"$BIN/llc" -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -verify-machineinstrs \
    -filetype=obj lat.ll -o lat.o
"$BIN/llvm-objdump" -d --mcpu=gfx90a lat.o > lat.dump
"$BIN/ld.lld" -shared lat.o -o lat.hsaco
g++ -std=c++17 -D__HIP_PLATFORM_AMD__ -I"$ROCM/include" "$SRC/lat_host.cpp" \
    -L"$ROCM/lib" -Wl,-rpath,"$ROCM/lib" -lamdhip64 -o lat
echo "built in $OUT"
