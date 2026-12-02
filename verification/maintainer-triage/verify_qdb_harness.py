#!/usr/bin/env python3
"""Try strict and supplemental real-source QubesDB header regressions.

The strict -Wall -Wextra -Werror sanitizer build is mandatory. If upstream
sources fail that build, record the failure; never turn the supplemental
project-flag pre/post run into a claim of a fully validated fix.
"""

import argparse
import hashlib
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile


ROOT = Path(__file__).resolve().parents[2]
HARNESS = ROOT / "reproducers/H09-01-qubesdb-dom0-stack-leak/qdb_leak_e2e.c"
PATCH = ROOT / "patches/third-pass/06-qubes-core-qubesdb-zero-init-qdb-hdr.patch"
SOURCES = ("client/qdb-client.c", "daemon/db-cmds.c", "daemon/db-core.c", "daemon/buffer.c")


def run(cmd):
    return subprocess.run(cmd, text=True, stdout=subprocess.PIPE,
                          stderr=subprocess.PIPE, check=False)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline", type=Path, required=True, help="unpatched qubes-core-qubesdb checkout")
    parser.add_argument("--patched", type=Path, required=True, help="checkout with actual patch 06 applied")
    parser.add_argument("--scratch", type=Path, required=True, help="remote writable scratch parent")
    parser.add_argument("--trace-output", type=Path, required=True, help="new public trace path")
    args = parser.parse_args()
    base = args.baseline.resolve(strict=True)
    fixed = args.patched.resolve(strict=True)
    scratch = args.scratch.resolve(strict=True)
    for path in (HARNESS, PATCH):
        if not path.is_file():
            parser.error(f"missing file: {path}")
    lines = [
        "H09-01 QUBESDB SOURCE-BOUND TEST — STRICT BUILD BLOCKED; SUPPLEMENTAL RUN NOT APPROVAL",
        "No live dom0 or installed package was used.",
        "HARNESS_SHA256=" + hashlib.sha256(HARNESS.read_bytes()).hexdigest(),
        "PATCH_SHA256=" + hashlib.sha256(PATCH.read_bytes()).hexdigest(),
    ]
    statuses = {}
    with tempfile.TemporaryDirectory(prefix="qdb-header-", dir=scratch) as tmp:
        for mode in ("strict", "supplemental-project-flags"):
            for label, source in (("PRE", base), ("POST", fixed)):
                revision = run(["git", "-C", str(source), "rev-parse", "HEAD"])
                if revision.returncode:
                    digest = hashlib.sha256()
                    for name in SOURCES:
                        digest.update(name.encode() + b"\0" + (source / name).read_bytes())
                    version = "snapshot-touched-files-sha256=" + digest.hexdigest()
                else:
                    version = revision.stdout.strip()
                exe = Path(tmp) / f"qdb_{mode}_{label.lower()}"
                flags = ["-O2", "-g", "-Wall", "-Werror"]
                if mode == "strict":
                    flags += ["-Wextra", "-fsanitize=address,undefined", "-fno-omit-frame-pointer"]
                command = ["gcc", *flags, f"-I{source / 'include'}",
                           f"-I{source / 'daemon'}", f"-I{source / 'fuzz'}",
                           str(HARNESS), *(str(source / f) for f in SOURCES),
                           "-pthread", "-o", str(exe)]
                result = run(command)
                lines.extend((f"\n[{mode} {label} revision={version}]",
                              "$ " + shlex.join(command), result.stdout.rstrip(),
                              result.stderr.rstrip(), f"compile_exit={result.returncode}"))
                statuses[(mode, label, "build")] = result.returncode
                if result.returncode:
                    continue
                check = run([str(exe)])
                lines.extend(("$ " + str(exe), check.stdout.rstrip(),
                              check.stderr.rstrip(), f"run_exit={check.returncode}"))
                statuses[(mode, label, "run")] = check.returncode
                statuses[(mode, label, "text")] = check.stdout + check.stderr

    strict_ok = (statuses.get(("strict", "PRE", "build")) == 0 and
                 statuses.get(("strict", "POST", "build")) == 0 and
                 statuses.get(("strict", "PRE", "run"), 0) != 0 and
                 statuses.get(("strict", "POST", "run")) == 0)
    supplemental = (statuses.get(("supplemental-project-flags", "PRE", "build")) == 0 and
                    statuses.get(("supplemental-project-flags", "POST", "build")) == 0 and
                    statuses.get(("supplemental-project-flags", "PRE", "run")) == 1 and
                    "FAIL_UNINIT_STACK_LEAKED_TO_VM" in statuses.get(("supplemental-project-flags", "PRE", "text"), "") and
                    statuses.get(("supplemental-project-flags", "POST", "run")) == 0 and
                    "PASS_ZERO_UNINIT_LEAK" in statuses.get(("supplemental-project-flags", "POST", "text"), ""))
    conclusion = ("RESULT=PASS strict build + real-source pre/post" if strict_ok else
                  "RESULT=BLOCKED strict GCC -Wall -Wextra -Werror build; see upstream db-cmds.c warnings")
    lines.extend((conclusion,
                  "SUPPLEMENTAL_PROJECT_FLAGS=" + ("PRE exit1 -> POST exit0" if supplemental else "FAILED"),
                  "No missing warning was suppressed; supplemental flags do NOT satisfy the strict gate."))
    with args.trace_output.open("x") as out:
        out.write("\n".join(lines) + "\n")
    print(conclusion)
    print(lines[-2])
    print("Full record:", args.trace_output)
    return 0 if strict_ok and supplemental else 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, RuntimeError) as exc:
        print(f"H09-01 test error: {exc}", file=sys.stderr)
        sys.exit(1)
