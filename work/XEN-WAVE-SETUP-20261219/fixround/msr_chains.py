"""Functions in non-G files that the guest MSR and CPUID handlers reach by direct calls (index/calls.tsv), 4 calls deep.

usage: msr_chains.py WAVE_DIR SCOPE_TSV
"""
import collections
import csv
import sys

START = ["guest_rdmsr", "guest_wrmsr", "guest_cpuid", "hvm_msr_read_intercept", "hvm_msr_write_intercept",
         "vmx_msr_read_intercept", "vmx_msr_write_intercept", "svm_msr_read_intercept", "svm_msr_write_intercept",
         "read_msr", "write_msr", "vmce_rdmsr", "vmce_wrmsr"]


def tsv(path):
    with open(path, newline="") as f:
        return list(csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE))


def main():
    wave, scope_path = sys.argv[1], sys.argv[2]
    scope = {(r["tree"], r["path"]): r["class"] for r in tsv(scope_path)}
    calls = collections.defaultdict(set)
    for c in tsv(f"{wave}/index/calls.tsv"):
        calls[(c["tree"], c["path"], c["function"])].add(c["callee"])
    defs = collections.defaultdict(set)
    for r in tsv(f"{wave}/index/records.tsv"):
        defs[(r["tree"], r["function"])].add(r["path"])
    for tree in ("r44", "r43"):
        seen, hits = set(), collections.defaultdict(set)
        frontier = [(p, fn, (fn,)) for fn in START for p in defs[(tree, fn)]]
        for _ in range(4):
            nxt = []
            for p, fn, chain in frontier:
                if (p, fn) in seen:
                    continue
                seen.add((p, fn))
                if scope.get((tree, p)) != "G":
                    hits[(p, scope.get((tree, p)))].add(" > ".join(chain))
                    continue
                nxt += [(q, callee, chain + (callee,)) for callee in calls[(tree, p, fn)]
                        for q in defs.get((tree, callee), ())]
            frontier = nxt
        print(f"== {tree}: non-G files reached")
        for (p, cls), chains in sorted(hits.items()):
            print(f"{p} [{cls}] e.g. {sorted(chains, key=len)[0]}")


if __name__ == "__main__":
    main()
