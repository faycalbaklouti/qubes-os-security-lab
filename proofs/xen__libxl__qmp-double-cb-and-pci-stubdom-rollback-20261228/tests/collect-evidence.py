#!/usr/bin/env python3
import json
import os
import re
import sys

W = "/tmp/libxl-harness"
TREES = ("staging", "qubes")
VARIANTS = ("base", "fixA", "fixB2", "fixAB", "fixB")
HEADERS = {"base": "base", "fixA": "A", "fixB2": "B", "fixAB": "A+B", "fixB": "B draft"}


def labels():
    out = []
    with open(f"{W}/tests/harness/run-tests.sh") as fh:
        for line in fh:
            m = re.match(r'run_one "([^"]+)"', line)
            if m:
                out.append(m.group(1))
    return out


def verdict(tree, variant, label):
    path = f"{W}/out/{tree}-{variant}/logs/{label}.log"
    if not os.path.exists(path):
        return "n/a", ""
    text = open(path, errors="replace").read()
    if re.search(rf"^SCENARIO {re.escape(label)}: PASS$", text, re.M):
        return "PASS", ""
    asan = re.search(r"ERROR: AddressSanitizer: (\S+)", text)
    ubsan = re.search(r"runtime error: (.*)", text)
    fail = re.search(rf"^SCENARIO {re.escape(label)}: FAIL (.*)$", text, re.M)
    first_viol = re.search(r"^KEY etimes_violation_first (.*)$", text, re.M)
    if asan:
        why = "ASan " + asan.group(1)
        if first_viol:
            why += " + etimes corruption"
        return "FAIL", why
    if ubsan:
        return "FAIL", "UBSan " + ubsan.group(1)[:60]
    if first_viol:
        return "FAIL", "etimes corruption"
    if fail:
        why = fail.group(1)
        why = re.sub(r"\s+", " ", why)
        return "FAIL", why[:70]
    return "FAIL", "no verdict line"


def main():
    labs = labels()
    data = {}
    for tree in TREES:
        for variant in VARIANTS:
            if not os.path.isdir(f"{W}/out/{tree}-{variant}/logs"):
                continue
            for lab in labs:
                data[f"{tree}-{variant}/{lab}"] = verdict(tree, variant, lab)
    if "--json" in sys.argv:
        json.dump(data, sys.stdout, indent=1)
        return
    detail = "--detail" in sys.argv
    for tree in TREES:
        present = [v for v in VARIANTS if any(k.startswith(f"{tree}-{v}/") for k in data)]
        if not present:
            continue
        print(f"### {tree}\n")
        print("| scenario | " + " | ".join(HEADERS[v] for v in present) + " |")
        print("|---|" + "---|" * len(present))
        for lab in labs:
            cells = []
            for v in present:
                res, why = data.get(f"{tree}-{v}/{lab}", ("n/a", ""))
                cells.append(res if res != "FAIL" else ("FAIL" + (f" ({why})" if detail and why else "")))
            print(f"| `{lab}` | " + " | ".join(cells) + " |")
        print()


if __name__ == "__main__":
    main()
