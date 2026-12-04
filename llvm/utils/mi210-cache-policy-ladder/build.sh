#!/bin/bash
# Build the MI210 cache-policy read-bandwidth ladder.
# Needs the staged gfx90a toolchain (clang, llc, ld.lld, llvm-objdump).
#   BIN=/path/to/toolchain/bin [ROCM=/opt/rocm-7.2.1] [OUT=/scratch/dir] ./build.sh
# Run the point sweep, then merge the profiler counters:
#   ~/mi210_lock rocprofv3 -f $OUT/rp.csv -k 'p[0-3]i[0-9]' -- $OUT/ladder $OUT/ladder.hsaco > $OUT/manifest.csv
#   python3 parse.py $OUT/manifest.csv $OUT/rp.csv_counter_collection.csv $OUT/ladder.csv
# Output columns: grid,wf_per_cu,slice_B,per_cu_B,policy,name,iters,us,GBps,tcp_B,ea_B
#   us = kernel-only duration from rocprof timestamps; GBps = tcp_B/us;
#   tcp_B = TCP_TOTAL_READ*16 bytes read; ea_B = TCC_EA_RDREQ*64 bytes fetched from HBM.
set -e
: "${BIN:?set BIN to the gfx90a toolchain bin directory}"
ROCM="${ROCM:-/opt/rocm-7.2.1}"
SRC="$(cd "$(dirname "$0")" && pwd)"
OUT="${OUT:-/tmp/mi210-cache-policy-ladder}"
mkdir -p "$OUT"
if git -C "$OUT" rev-parse --show-toplevel >/dev/null 2>&1; then
  echo "OUT must sit outside every Git tree: $OUT" >&2
  exit 1
fi
cd "$OUT"
"$BIN/clang" -cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a \
    -x hip -fcuda-is-device -O2 -emit-llvm "$SRC/ladder.hip" -o ladder.ll
"$BIN/llc" -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -verify-machineinstrs \
    -filetype=obj ladder.ll -o ladder.o
"$BIN/llvm-objdump" -d --mcpu=gfx90a ladder.o > ladder.dump
"$BIN/ld.lld" -shared ladder.o -o ladder.hsaco
g++ -std=c++17 -D__HIP_PLATFORM_AMD__ -I"$ROCM/include" "$SRC/host.cpp" \
    -L"$ROCM/lib" -Wl,-rpath,"$ROCM/lib" -lamdhip64 -o ladder
echo "built in $OUT"
