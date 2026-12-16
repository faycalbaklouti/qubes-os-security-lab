#!/usr/bin/python3
import json
import sys
from collections import defaultdict


def main():
    with open(sys.argv[1]) as f:
        data = json.load(f)

    qubes = data["qubes"]
    sd_qubes = {
        n
        for n, meta in qubes.items()
        if any(
            t in meta.get("tags", [])
            for t in ("sd-workstation", "sd-journalist", "sd-admin")
        )
        or n.startswith(("sd-", "disp-sim-sdv"))
    }
    sd_qubes.discard("sd-fedora-44-dvm")

    print("Policy files:", data["policy_files"])
    print("Counts:", data["counts"])
    print("Total services:", len(data["services_evaluated"]))
    print("Total sources:", len(data["sources"]))
    print("Total targets:", len(data["targets"]))
    print("SDW qubes (%d): %s" % (len(sd_qubes), sorted(sd_qubes)))

    print("\n=== ALL NON-DENY ROUTES INVOLVING SDW QUBES OR SDW @dispvm ===")
    for svc, buckets in sorted(data["non_deny"].items()):
        rows = []
        for outcome, pairs in sorted(buckets.items()):
            for src, tgt in pairs:
                src_sd = src in sd_qubes
                tgt_sd = (
                    tgt in sd_qubes
                    or (tgt.startswith("@dispvm:") and tgt[8:] in sd_qubes)
                    or (
                        tgt == "@dispvm"
                        and qubes.get(src, {}).get("default_dispvm") in sd_qubes
                    )
                    or ("sd-" in outcome)
                )
                if src_sd or tgt_sd:
                    rows.append((src, tgt, outcome))
        if not rows:
            continue
        if svc == "qubes.GetDate":
            print(f"\n--- {svc}: {len(rows)} SDW-related entries (all allow->dom0) ---")
            continue
        print(f"\n--- {svc} ({len(rows)} SDW-related entries) ---")
        grp = defaultdict(list)
        for src, tgt, outcome in rows:
            grp[(tgt, outcome)].append(src)
        for (tgt, outcome), srcs in sorted(grp.items()):
            print(f"  target={tgt:26s} {outcome:48s} srcs({len(srcs)}): {', '.join(srcs)}")


if __name__ == "__main__":
    main()
