#!/usr/bin/env python3
"""Check whether proposed patch groups apply sequentially to copied source files.

Only a patch series' touched files are copied into a remote scratch directory.
Source snapshots are never modified. This does NOT build, run tests, or verify
security impact; a PASS is only a stronger applicability check than dry-run of
each patch in isolation.
"""

import argparse
import hashlib
from pathlib import Path
import shutil
import subprocess
import tempfile

from check_index import ROOT, touched_files


LAB = Path("/srv/qubes-lab")
PASS4 = ROOT / "patches/fourth-pass"
GROUPS = (
    ("xen-4.19", LAB / "tcb/xen-4.19", list(range(1, 11))),
    ("qemu-stubdom-snapshot", LAB / "tcb/qemu-xen", [11, 12]),
    ("qemu-upstream-11.1.3", LAB / "runs/2026-12-01-deep-hunt/agents/h09-stubdom-vchan-qdb/scratch/qemu-11.1.3", [13, 14]),
    # Historical patch 16 was WITHDRAWN: it deletes common.h and deadlocks a reader.
    # Never pass the archived patch as an argument to this automated check.
    ("linux-6.18-snapshot", LAB / "tcb/linux-full", list(range(17, 23))),
    ("qubes-gui-daemon", LAB / "runs/2026-12-01-deep-hunt/upstream-src/qubes-gui-daemon", [15, 23, 26]),
    ("qubes-gui-agent-linux", LAB / "runs/2026-12-01-deep-hunt/upstream-src/qubes-gui-agent-linux", [24]),
    ("qubes-core-qrexec", LAB / "runs/2026-12-01-deep-hunt/upstream-src/qubes-core-qrexec", [25]),
)


def check_group(name, source, numbers, scratch):
    patches = []
    for number in numbers:
        matches = sorted(PASS4.glob(f"{number:02d}-*.patch"))
        if len(matches) != 1:
            raise RuntimeError(f"{name}: expected one patch {number:02d}, found {len(matches)}")
        patches += matches
    if not source.is_dir():
        raise RuntimeError(f"{name}: source snapshot missing: {source}")
    targets = set().union(*(touched_files(patch) for patch in patches))
    with tempfile.TemporaryDirectory(prefix=f"series-{name}-", dir=scratch) as d:
        work = Path(d)
        source_hash = hashlib.sha256()
        for target in sorted(targets):
            if target.startswith("/") or ".." in Path(target).parts:
                raise RuntimeError(f"{name}: unsafe target path {target}")
            source_path = source / target
            if not source_path.is_file():
                raise RuntimeError(f"{name}: required upstream source file missing: {target}")
            source_hash.update(target.encode() + b"\0" + source_path.read_bytes())
            dest = work / target
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source_path, dest)
        print(f"BASE {name} path={source} touched_files={len(targets)} sha256={source_hash.hexdigest()}")
        for patch in patches:
            result = subprocess.run(
                ["patch", "--batch", "--forward", "--fuzz=0", "-p1", "-i", str(patch)],
                cwd=work, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, check=False,
            )
            if result.returncode:
                print(f"FAIL {name} {patch.name} exit={result.returncode}")
                print(result.stdout.rstrip())
                return False
            print(f"PASS {name} {patch.name} patch_sha256={hashlib.sha256(patch.read_bytes()).hexdigest()}")
    return True


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--scratch", type=Path, default=LAB / "runs", help="remote writable scratch parent")
    opts = parser.parse_args()
    scratch = opts.scratch.resolve(strict=True)
    failures = []
    print("WITHDRAWN patch 16 intentionally excluded: unsafe netback patch, NOT a tested fix")
    for name, source, numbers in GROUPS:
        if not check_group(name, source, numbers, scratch):
            failures.append(name)
    if failures:
        print("RESULT=BLOCKED: patch groups with conflicts:", ", ".join(failures))
        return 1
    print("RESULT=PASS: 25 non-withdrawn fourth-pass diffs apply sequentially on copied snapshot files; NO build or live test performed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
