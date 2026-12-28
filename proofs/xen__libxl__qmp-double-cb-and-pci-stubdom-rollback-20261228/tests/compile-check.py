#!/usr/bin/env python3
"""Release-flavour compile check of the touched libxl files, for every tree and variant.

For each tree (staging, qubes) and variant (base, fixA, fixB) the exported variant sources
(work/src/<tree>-<variant>) of libxl_qmp.c and libxl_pci.c are compiled with the exact flags of the
tree's own build (taken from out/<tree>-base/build.log: -Wall -Werror -Wshadow ...), release flavour
(-O2, no sanitizers), then again with -Wextra (-Wno-error) with gcc and clang to show that the patches
add no warning compared to the unpatched base.
"""
import collections
import os
import re
import shlex
import subprocess
import sys

W = "/tmp/libxl-harness"
FILES = ("libxl_qmp.c", "libxl_pci.c")
TREES = ("staging", "qubes")
VARIANTS = ("base", "fixA", "fixB2", "fixAB")
os.makedirs(f"{W}/work/relchk", exist_ok=True)


def compile_line(tree, fname):
    obj = fname.replace(".c", ".o")
    with open(f"{W}/out/{tree}-base/build.log", errors="replace") as fh:
        for line in fh:
            if line.startswith("gcc") and f" -o {obj} " in line:
                return shlex.split(line)
    raise RuntimeError(f"no compile line for {tree} {fname}")


def compile_one(tree, variant, fname, extra=(), tag="rel", cc=None):
    cmd = compile_line(tree, fname)
    keep, skip = [], False
    for a in cmd:
        if skip:
            skip = False
            continue
        if a in ("-MMD", "-MP", "-c", fname):
            continue
        if a in ("-MF", "-o"):
            skip = True
            continue
        if a.startswith("-fsanitize") or a.startswith("-fno-sanitize") or a in ("-fno-omit-frame-pointer", "-O1"):
            continue
        keep.append(a)
    if cc:
        keep[0] = cc
    src = f"{W}/work/src/{tree}-{variant}/tools/libs/light/{fname}"
    obj = f"{W}/work/relchk/{tree}-{variant}-{fname}.{tag}.o"
    full = keep + [f"-I{W}/work/build-{tree}/tools/libs/light"] + list(extra) + ["-c", "-o", obj, src]
    p = subprocess.run(full, capture_output=True, text=True)
    return p.returncode, p.stderr


def normalise(err):
    out = collections.Counter()
    for line in err.splitlines():
        m = re.match(r".*/(libxl_[a-z_]+\.[ch]):\d+:\d+: (warning|error): (.*)", line)
        if m:
            out[m.groups()] += 1
    return out


def main():
    bad = 0
    print("## Release flavour (-O2, tree flags incl. -Wall -Werror -Wshadow, no sanitizers)")
    print("| tree | variant | file | result | warnings/errors |")
    print("|---|---|---|---|---|")
    for tree in TREES:
        for variant in VARIANTS:
            for fname in FILES:
                rc, err = compile_one(tree, variant, fname)
                n = len(re.findall(r"warning:|error:", err))
                bad += rc != 0 or n != 0
                print(f"| {tree} | {variant} | {fname} | {'ok' if rc == 0 else 'FAILED'} | {n} |")
    print()
    print("## Debug flavour (-DCONFIG_DEBUG -Og -g3, tree flags incl. -Wall -Werror -Wshadow, no sanitizers)")
    print("| tree | variant | file | result | warnings/errors |")
    print("|---|---|---|---|---|")
    for tree in TREES:
        for variant in VARIANTS:
            for fname in FILES:
                rc, err = compile_one(tree, variant, fname, ["-DCONFIG_DEBUG", "-Og", "-g3"], "dbg")
                n = len(re.findall(r"warning:|error:", err))
                bad += rc != 0 or n != 0
                print(f"| {tree} | {variant} | {fname} | {'ok' if rc == 0 else 'FAILED'} | {n} |")
    print()
    print("## -Wextra delta against the unpatched base (new = warnings the patch adds)")
    print("| tree | file | patched variant | compiler | base | patched | new |")
    print("|---|---|---|---|---|---|---|")
    for cc, label in ((None, "gcc"), ("clang", "clang")):
        extra = ["-Wextra", "-Wno-error"] + (["-Wno-unknown-warning-option", "-Wno-unused-command-line-argument"] if cc else [])
        for tree in TREES:
            for fname, variant in (("libxl_qmp.c", "fixA"), ("libxl_pci.c", "fixB2"), ("libxl_qmp.c", "fixAB"), ("libxl_pci.c", "fixAB")):
                rc0, e0 = compile_one(tree, "base", fname, extra, "wx", cc)
                rc1, e1 = compile_one(tree, variant, fname, extra, "wx", cc)
                w0, w1 = normalise(e0), normalise(e1)
                new = w1 - w0
                bad += rc0 != 0 or rc1 != 0 or sum(new.values()) != 0
                print(f"| {tree} | {fname} | {variant} | {label} | {sum(w0.values())} | {sum(w1.values())} | {sum(new.values())} |")
                for k, v in new.items():
                    print(f"|  |  |  |  | NEW | {k} | {v} |")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
