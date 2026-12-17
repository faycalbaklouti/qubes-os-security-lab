#!/usr/bin/env python3
import json

d = json.load(open("/w/logs/meta_verify.json"))
print("=== ALL OBS_PROV_HITS_UNIQUE ===")
for h in d["obs_prov_hits_unique"]:
    print(" ", h)
print("\n=== ALL SUPP_SIMPLE_UNIQUE ===")
for h in d["supp_simple_unique"]:
    print(" ", h)
print("\n=== ALL NON-GLIBC-LANGPACK SUPP_RICH_UNIQUE ===")
non_glibc = [h for h in d["supp_rich_unique"] if not h["pkg_name"].startswith("glibc-langpack-")]
total_rich = len(d["supp_rich_unique"])
print(f"Count: {len(non_glibc)} (total rich: {total_rich})")
for h in sorted(non_glibc, key=lambda x: x["pkg_name"]):
    print(f"  {h['repo']:16s} | {h['pkg']:48s} | {h['supplements']}")
