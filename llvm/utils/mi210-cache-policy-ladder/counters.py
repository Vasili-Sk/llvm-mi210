#!/usr/bin/env python3
"""Counter cross-check for one rocprofv3 counter_collection.csv.

Usage: counters.py <file.csv> <expected_bytes_per_dispatch>

Columns reported, per kernel dispatch:
  us       kernel duration from rocprof timestamps (kernel-only window)
  ea_B     TCC_EA_RDREQ * 64
  tcp_B    TCP_TOTAL_READ * 16
  err_ea%  ea_B vs expected
  err_tcp% tcp_B vs expected
  GBps_ea, GBps_tcp, GBps_exp  bytes / kernel duration
"""
import csv
import sys

path, expect = sys.argv[1], float(sys.argv[2])
rows = {}
with open(path) as fh:
    for r in csv.DictReader(fh):
        k = (r["Dispatch_Id"], r["Kernel_Name"])
        e = rows.setdefault(
            k,
            {
                "ea": 0.0,
                "tcp": 0.0,
                "t0": int(r["Start_Timestamp"]),
                "t1": int(r["End_Timestamp"]),
                "grid": r["Grid_Size"],
                "nt": r["Workgroup_Size"],
            },
        )
        if r["Counter_Name"] == "TCC_EA_RDREQ":
            e["ea"] += float(r["Counter_Value"])
        elif r["Counter_Name"] == "TCP_TOTAL_READ":
            e["tcp"] += float(r["Counter_Value"])
        e["t0"] = min(e["t0"], int(r["Start_Timestamp"]))
        e["t1"] = max(e["t1"], int(r["End_Timestamp"]))

print(f"{'kernel':22s} {'us':>9s} {'ea_GB':>8s} {'tcp_GB':>8s} {'err_ea%':>8s} "
      f"{'err_tcp%':>9s} {'GBps_ea':>8s} {'GBps_tcp':>9s} {'GBps_exp':>9s}")
for (did, name), e in sorted(rows.items(), key=lambda x: int(x[0][0])):
    us = (e["t1"] - e["t0"]) / 1e3
    ea, tcp = e["ea"] * 64.0, e["tcp"] * 16.0
    if us <= 0:
        continue
    print(f"{name[:22]:22s} {us:9.1f} {ea/1e9:8.3f} {tcp/1e9:8.3f} "
          f"{100*(ea/expect-1):8.2f} {100*(tcp/expect-1):9.2f} "
          f"{ea/us/1e3:8.1f} {tcp/us/1e3:9.1f} {expect/us/1e3:9.1f}")
