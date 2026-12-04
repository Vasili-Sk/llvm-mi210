#!/usr/bin/env python3
"""Merge the ladder v2 point manifest with rocprofv3 kernel counters.

usage: parse_ladder2.py manifest.csv counter_collection.csv out.csv

Dispatch order in the counter file matches the manifest: every point contributes
two dispatches of the same kernel (warmup, then timed). The timed dispatch is used.

Output columns:
  grid,wf_per_cu,slice_B,per_cu_B,policy,name,iters,us,GBps,tcp_B,ea_B
  us     kernel-only duration from rocprof timestamps (no dispatch, no host window)
  tcp_B  TCP_TOTAL_READ * 16   (bytes the kernel really read; 16 B per counted read)
  ea_B   TCC_EA_RDREQ  * 64    (64 B per TCC->EA read request)
  GBps   tcp_B / us
"""
import csv
import sys

man = list(csv.DictReader(open(sys.argv[1])))
cnt = {}
order = []
with open(sys.argv[2]) as fh:
    for r in csv.DictReader(fh):
        if not r["Kernel_Name"].startswith("p") or "_AMD" in r["Kernel_Name"]:
            continue
        if r["Kernel_Name"][1] not in "0123":
            continue
        key = int(r["Dispatch_Id"])
        if key not in cnt:
            order.append(key)
            cnt[key] = {
                "name": r["Kernel_Name"],
                "t0": int(r["Start_Timestamp"]),
                "t1": int(r["End_Timestamp"]),
                "ea": 0.0,
                "tcp": 0.0,
            }
        e = cnt[key]
        if r["Counter_Name"] == "TCC_EA_RDREQ":
            e["ea"] += float(r["Counter_Value"])
        elif r["Counter_Name"] == "TCP_TOTAL_READ":
            e["tcp"] += float(r["Counter_Value"])
        e["t0"] = min(e["t0"], int(r["Start_Timestamp"]))
        e["t1"] = max(e["t1"], int(r["End_Timestamp"]))

order.sort()
kdisp = [cnt[k] for k in order]
assert len(kdisp) == 2 * len(man), f"{len(kdisp)} dispatches vs {len(man)} points"

with open(sys.argv[3], "w", newline="") as fh:
    w = csv.writer(fh)
    w.writerow(["grid", "wf_per_cu", "slice_B", "per_cu_B", "policy", "name",
                "iters", "us", "GBps", "tcp_B", "ea_B"])
    print(f"{'grid':>5} {'wf':>3} {'slice':>7} {'per_cu':>9} {'pol':>3} "
          f"{'iters':>6} {'kern_us':>8} {'evt_us':>8} {'GBps':>6} "
          f"{'err_tcp%':>9} {'err_ea%':>8}")
    for i, p in enumerate(man):
        d = kdisp[2 * i + 1]  # second dispatch of the pair = timed launch
        assert d["name"] == p["kernel"], (d["name"], p["kernel"])
        us = (d["t1"] - d["t0"]) / 1e3
        tcp = d["tcp"] * 16.0
        ea = d["ea"] * 64.0
        exp = int(p["slice_B"]) * int(p["grid"]) * int(p["iters"])
        w.writerow([p["grid"], p["wf_per_cu"], p["slice_B"], p["per_cu_B"],
                    p["policy"], f"{p['name']}_i{p['ilp']}", p["iters"],
                    f"{us:.1f}", f"{tcp / us / 1e3:.0f}", f"{tcp:.0f}",
                    f"{ea:.0f}"])
        print(f"{p['grid']:>5} {p['wf_per_cu']:>3} {p['slice_B']:>7} "
              f"{p['per_cu_B']:>9} {p['policy']:>3} {p['iters']:>6} "
              f"{us:>8.1f} {p['event_us']:>8} {tcp / us / 1e3:>6.0f} "
              f"{100 * (tcp / exp - 1):>9.2f} {100 * (ea / exp - 1):>8.2f}")
