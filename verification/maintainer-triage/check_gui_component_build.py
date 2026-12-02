#!/usr/bin/env python3
"""Attempt the upstream xside.o build before/after M2-01 without hiding warnings.

This script only builds isolated source trees on the AWS host. It does not
install a setuid binary or change the live Qubes VM. It records *failures* too:
passing the small parser regression is not a substitute for this build.
"""

import argparse
from pathlib import Path
import shlex
import subprocess
import sys


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("baseline", "patched", "sysroot", "gui-common", "log"):
        parser.add_argument(f"--{name}", required=True, type=Path)
    args = parser.parse_args()
    for name in ("baseline", "patched", "sysroot", "gui_common"):
        path = getattr(args, name)
        if not path.exists():
            parser.error(f"missing {name}: {path}")

    import os

    env = {**os.environ,
           "PKG_CONFIG_PATH": str(args.sysroot / "usr/lib/pkgconfig"),
           "BACKEND_VMM": "xen"}
    flags = ("-fsanitize=address,undefined "
             f"-I{args.gui_common / 'include'} "
             f"-I{args.sysroot / 'usr/include'}")
    log = ["QUBES GUI DAEMON M2-01 COMPONENT BUILD ATTEMPT — NO WARNINGS SUPPRESSED",
           "Compiler: " + subprocess.check_output(["gcc", "--version"], text=True).splitlines()[0],
           "Component only: xside.o, not a linked daemon or setuid RPM."]
    statuses = {}
    for name in ("baseline", "patched"):
        source = getattr(args, name)
        revision = subprocess.check_output(["git", "-C", str(source), "rev-parse", "HEAD"], text=True).strip()
        cmd = ["make", "-C", str(source / "gui-daemon"), "xside.o", "CC=gcc", f"CFLAGS={flags}"]
        result = subprocess.run(cmd, env=env, text=True, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, check=False)
        log += [f"\n{name.upper()} commit={revision}", "$ " + shlex.join(cmd),
                result.stdout.rstrip(), f"exit={result.returncode}"]
        statuses[name] = result
    if all(result.returncode == 0 for result in statuses.values()):
        conclusion = "RESULT=PASS component-only GCC ASan/UBSan build on both upstream and patched source"
        code = 0
    elif all(result.returncode != 0 and
             "-Werror=stringop-truncation" in result.stdout and
             "strncpy(g->config_path" in result.stdout
             for result in statuses.values()):
        conclusion = ("RESULT=BLOCKED by an unchanged upstream GCC 13 -Werror=stringop-truncation "
                      "at xside.c config_path; do not call this a passed component build")
        code = 1
    else:
        conclusion = "RESULT=BLOCKED by a build failure; inspect full logs for regressions"
        code = 1
    log.append(conclusion)
    with args.log.open("x") as out:
        out.write("\n".join(log) + "\n")
    print(conclusion)
    print("Full build attempts:", args.log)
    return code


if __name__ == "__main__":
    sys.exit(main())
