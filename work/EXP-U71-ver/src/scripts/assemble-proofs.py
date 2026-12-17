#!/usr/bin/env python3
"""Copy the decisive run logs, tests, scripts and build records into the two proof folders and checksum them."""
import hashlib
import pathlib
import re
import shutil
import sys

W = pathlib.Path(sys.argv[1])
OUT = W / "deliver" / "proof-for-publish"
SCRIPTS = ["build-all.sh", "run-matrix.sh", "mk-msrcount-instrument.py", "summarize-runs.py", "apply-f01-fix.py"]
RUN_FILES = ["serial.log", "bochsrc", "meta.txt"]
FORBIDDEN = re.compile(r"EXP-U7|qubes-lab|/srv/|boot_id|aws[0-9]?\b|ip-10-|<local-dispvm>|lane", re.I)

FOLDERS = {
    "xen__x86-fred-pv-ibpb-entry": {
        "tests": ["pv-spec-entry-count"],
        "runs": r"^spec-entry-",
        "run_extra": ["msrcount.log"],
        "arms": ["stg-stock-rel", "r4220-stock-rel"],
        "binaries": ["test-pv64-pv-spec-entry-count"],
        "objdump": True,
    },
    "xen__x86-fred-sysenter-if": {
        "tests": ["pv-sysenter-if", "pv-sysenter-cr0"],
        "runs": r"^(sysenter|regression)-",
        "run_extra": [],
        "arms": ["stg-stock-rel", "stg-stock-dbg", "stg-fix-rel", "stg-fix-dbg",
                 "stg-revert-rel", "stg-revert-dbg", "r4220-stock-rel"],
        "binaries": ["test-pv64-pv-sysenter-if", "test-pv64-pv-sysenter-cr0", "test-pv64-example",
                     "test-pv64-selftest", "test-pv64-pv-iopl", "test-pv64-xsa-339"],
        "objdump": False,
    },
}


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


for name, spec in FOLDERS.items():
    dest = OUT / name
    for sub in ("tests", "scripts", "runs", "build", "logs"):
        shutil.rmtree(dest / sub, ignore_errors=True)
    for test in spec["tests"]:
        (dest / "tests" / test).mkdir(parents=True)
        for f in ("main.c", "Makefile"):
            shutil.copy2(W / "xtf" / "tests" / test / f, dest / "tests" / test / f)
    (dest / "scripts").mkdir()
    for s in SCRIPTS:
        shutil.copy2(W / "scripts" / s, dest / "scripts" / s)
    selected = sorted(p for p in (W / "runs").iterdir() if p.is_dir() and re.match(spec["runs"], p.name))
    for run in selected:
        (dest / "runs" / run.name).mkdir(parents=True)
        for f in RUN_FILES + spec["run_extra"]:
            shutil.copy2(run / f, dest / "runs" / run.name / f)
    (dest / "build").mkdir()
    for arm in spec["arms"]:
        shutil.copy2(W / "arms" / f"xen-{arm}.meta", dest / "build" / f"xen-{arm}.meta")
    with open(dest / "build" / "SHA256SUMS-binaries", "w") as fh:
        for arm in spec["arms"]:
            fh.write(f"{sha256(W / 'arms' / f'xen-{arm}.gz')}  xen-{arm}.gz\n")
        for b in spec["binaries"]:
            fh.write(f"{sha256(W / 'arms' / b)}  {b}\n")
    (dest / "logs").mkdir()
    summary = (W / "logs" / "runs-summary.txt").read_text().split("=== ")
    keep = [blk for blk in summary if blk and re.match(spec["runs"], blk)]
    (dest / "logs" / "runs-summary.txt").write_text("".join("=== " + blk for blk in keep))
    if spec["objdump"]:
        shutil.copy2(W / "logs" / "objdump-fred-paths.txt", dest / "logs" / "objdump-fred-paths.txt")

    files = sorted(p for p in dest.rglob("*") if p.is_file() and p.name != "SHA256SUMS")
    hits = []
    for p in files:
        for n, line in enumerate(p.read_text(errors="replace").splitlines(), 1):
            if FORBIDDEN.search(line):
                hits.append(f"{p.relative_to(dest)}:{n}: {line.strip()[:120]}")
    with open(dest / "SHA256SUMS", "w") as fh:
        for p in files:
            fh.write(f"{sha256(p)}  {p.relative_to(dest)}\n")
    print(f"{name}: {len(files)} files, {len(selected)} runs, scrub hits: {len(hits)}")
    for h in hits[:20]:
        print("  HIT", h)
