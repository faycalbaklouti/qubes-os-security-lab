"""Independent checks of the scope and chunk data after the review fix round (run from the lane dir on aws)."""
import collections
import csv
import os
import re
import sys

RANK = {"G": 0, "D0": 1, "BOOT": 2}
RECLASSED = ["xen/common/sysctl.c", "xen/arch/x86/platform_hypercall.c", "xen/arch/x86/x86_64/platform_hypercall.c",
             "xen/arch/x86/cpu/mcheck/mce.h", "xen/arch/x86/cpu/mcheck/mce_intel.c", "xen/arch/x86/cpu/mcheck/mce_amd.c",
             "xen/arch/x86/cpu/mtrr/generic.c", "xen/arch/x86/cpu/amd.c", "xen/arch/x86/cpu/common.c",
             "xen/common/hypfs.c", "xen/arch/x86/cpu/mcheck/mce.c", "xen/arch/x86/cpu/intel.c", "xen/arch/x86/sysctl.c"]
UNSHIPPED = ["tools/libs/light/libxl_save_helper.c", "tools/libs/light/libxl_test_fdevent.c",
             "tools/libs/light/libxl_test_timedereg.c", "tools/libs/light/test_common.c",
             "tools/libs/light/test_fdderegrace.c", "tools/libs/light/test_timedereg.c", "tools/vchan/node.c",
             "tools/vchan/node-select.c"]


def tsv(path):
    with open(path, newline="") as f:
        return list(csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE))


def main():
    os.chdir(sys.argv[1])
    scope = {(r["tree"], r["path"]): r for r in tsv("scope.tsv")}
    selection = {(r["tree"], r["path"]): r for r in tsv("tools-selection.tsv")}
    failures = 0

    print("== 1. classes of the files the review named, and of the checked neighbours")
    for tree in ("r44", "r43"):
        for p in RECLASSED:
            r = scope[(tree, p)]
            print(f"{tree}\t{p}\t{r['class']}\t{r['reachability note'][:100]}")

    print("== 2. every X44/X43 chunk's class is the highest class among its files")
    bad = 0
    for c in tsv("chunks.tsv"):
        if c["chunk id"].startswith("C-"):
            continue
        files = {part.rpartition(":")[0] for part in c["files and line ranges"].split(";")}
        want = min((scope[(c["tree"], p)]["class"] for p in files), key=RANK.get)
        if c["class"] != want or not c["priority"].startswith(want):
            bad += 1
            print(f"MISMATCH {c['chunk id']} class {c['class']} priority {c['priority']!r}, files give {want}")
    print(f"chunks checked, mismatches: {bad}")
    failures += bad

    print("== 3. NB notes that name a CONFIG option agree with the build's .config")
    configs = {t: set(re.findall(r"^(CONFIG_\w+)=[ym]$", open(f"work/build-{t}/xen/.config").read(), re.M))
               for t in ("r43", "r44")}
    bad = 0
    for (tree, p), r in scope.items():
        m = re.match(r"not compiled: (CONFIG_\w+) is (not )?set", r["reachability note"])
        if r["class"] == "NB" and m and (m.group(1) in configs[tree]) != (m.group(2) is None):
            bad += 1
            print(f"WRONG {tree} {p}: {r['reachability note']}")
    shadow = sorted({r["reachability note"] for (t, p), r in scope.items() if p.startswith("xen/arch/x86/mm/shadow/")
                     and r["class"] == "NB"})
    print(f"NB notes contradicting .config: {bad}; shadow NB notes: {shadow}")
    failures += bad

    print("== 4. every compiled tools source has a tools-selection.tsv row, none of them is an NB row")
    for tree in ("r43", "r44"):
        build = f"work/tools-{tree}"
        compiled = set()
        for dirpath, _, names in os.walk(os.path.join(build, "tools")):
            for n in names:
                if n.endswith((".o", ".opic")):
                    text = open(os.path.join(dirpath, f".{n}.d"), errors="replace").read().replace("\\\n", " ")
                    src = re.match(r"[^:]+:\s*(\S+)", text).group(1)
                    full = os.path.normpath(os.path.join("/b", os.path.relpath(dirpath, build), src))
                    compiled.add(os.path.relpath(full, "/b"))
        missing = sorted(p for p in compiled if (tree, p) not in selection)
        as_nb = sorted(p for p in compiled if scope.get((tree, p), {}).get("class") == "NB")
        print(f"{tree}: {len(compiled)} compiled sources, without a row: {missing}, still NB: {as_nb}")
        for p in UNSHIPPED:
            print(f"  {tree}\t{p}\t{selection[(tree, p)]['decision']}\t{selection[(tree, p)]['reason']}")
        failures += len(missing) + len(as_nb)

    print("== 5. hypercall handlers per guest type, by the class of the file defining them")
    for tree in ("r44", "r43"):
        defs = collections.defaultdict(set)
        for dirpath, _, names in os.walk(f"functions/{tree}"):
            for n in names:
                path = os.path.relpath(os.path.join(dirpath, n), f"functions/{tree}")[:-4]
                for r in tsv(os.path.join(dirpath, n)):
                    defs[r["function"]].add(path)
        text = open(f"work/build-{tree}/xen/include/xen/hypercall-defs.h").read()
        for block in re.split(r"#define call_handlers_", text)[1:]:
            body = block.split("\n\n")[0]
            handlers = sorted(set(re.findall(r"ret = (\w+)\(", body)))
            classes = collections.defaultdict(list)
            for h in handlers:
                cls = sorted({scope[(tree, p)]["class"] for p in defs.get(h, ())}) or ["macro-generated"]
                classes["/".join(cls)].append(h)
            print(f"{tree} {block.split('(')[0]}: {len(handlers)} handlers; "
                  + "; ".join(f"{k}: {', '.join(v) if k != 'G' else len(v)}" for k, v in sorted(classes.items())))

    print(f"== result: {'PASS' if failures == 0 else f'FAIL ({failures})'}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
