#!/bin/bash
# Build the MI210 LDS/direct-LDS rate+latency probe. BIN = staged toolchain bin, OUT = scratch dir.
set -e
: "${BIN:?set BIN}"
ROCM="${ROCM:-/opt/rocm-7.2.1}"
SRC="$(cd "$(dirname "$0")" && pwd)"
OUT="${OUT:-/tmp/mi210-lds2}"
mkdir -p "$OUT"; cd "$OUT"
"$BIN/clang" -cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x hip -fcuda-is-device \
    -O2 -emit-llvm "$SRC/lds.hip" -o lds.ll
"$BIN/llc" -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -verify-machineinstrs -filetype=obj \
    lds.ll -o lds.o
"$BIN/llvm-objdump" -d --mcpu=gfx90a lds.o > lds.dump
"$BIN/ld.lld" -shared lds.o -o lds.hsaco
g++ -std=c++17 -D__HIP_PLATFORM_AMD__ -I"$ROCM/include" "$SRC/lds_host.cpp" \
    -L"$ROCM/lib" -Wl,-rpath,"$ROCM/lib" -lamdhip64 -o ldsprobe
echo "built in $OUT"
