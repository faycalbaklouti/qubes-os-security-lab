#!/usr/bin/env python3
"""Generic runner: extract verbatim kernel definitions at several git refs,
build a harness with -Wall -Wextra -Werror -fsanitize=address,undefined and
run each test. Usage: run_harness.py <config.py> <logfile>

The config module defines:
  HARNESS  path of the .c file
  INCS     {"real_extracted.inc": [items], "real_funcs.inc": [items]}
           items as in realsrc.build_inc: (path, marker) or (path, start, end)
  REFS     [(label, git-ref)]
  TESTS    [names]
  PREPEND  optional {incname: text} put in front of an .inc
"""
import importlib.util
import os
import shutil
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, "/srv/qubes-lab/runs/master-completion-20261211/sa7-kernel-repetition-carbon/tests")
import realsrc  # noqa: E402

REPO = Path("/srv/qubes-lab/runs/completion-20261212/G-linux-rfc/linux")
KSTUB = "/srv/qubes-lab/runs/master-completion-20261211/sa7-kernel-repetition-carbon/tests"


def main():
    spec = importlib.util.spec_from_file_location("cfg", sys.argv[1])
    cfg = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(cfg)
    log = open(sys.argv[2], "w")
    work = Path(sys.argv[2]).with_suffix(".work")
    results = {}
    for label, ref in cfg.REFS:
        sha = subprocess.run(["git", "-C", str(REPO), "rev-parse", ref], text=True,
                             capture_output=True, check=True).stdout.strip()
        w = work / label
        if w.exists():
            shutil.rmtree(w)
        w.mkdir(parents=True)
        for inc, items in cfg.INCS.items():
            text = getattr(cfg, "PREPEND", {}).get(inc, "") + realsrc.build_inc(REPO, sha, items)
            (w / inc).write_text(text)
        exe = w / "t"
        cmd = ["gcc", "-std=gnu11", "-O1", "-g", "-fno-omit-frame-pointer", "-Wall", "-Wextra",
               "-Werror", "-Wno-unused-function", "-fsanitize=address,undefined",
               f"-I{w}", f"-I{KSTUB}", str(cfg.HARNESS), "-o", str(exe)]
        p = subprocess.run(cmd, text=True, capture_output=True)
        log.write(f"==== {label} {sha} build rc={p.returncode}\n$ {' '.join(cmd)}\n{p.stdout}{p.stderr}\n")
        if p.returncode:
            results[label] = {t: "BUILD_FAIL" for t in cfg.TESTS}
            continue
        env = dict(os.environ, ASAN_OPTIONS="detect_leaks=1:exitcode=99",
                   UBSAN_OPTIONS="halt_on_error=1:exitcode=98:print_stacktrace=1")
        results[label] = {}
        for t in cfg.TESTS:
            try:
                r = subprocess.run([str(exe), t], text=True, capture_output=True, env=env, timeout=120)
                rc, out = r.returncode, r.stdout + r.stderr
            except subprocess.TimeoutExpired:
                rc, out = 124, "TIMEOUT"
            verdict = "PASS" if rc == 0 else "FAIL"
            results[label][t] = verdict
            first = next((ln for ln in out.splitlines() if "ERROR: AddressSanitizer" in ln
                          or "runtime error" in ln or ln.startswith("FAIL")), "")
            log.write(f"---- [{label}] {t}: {verdict} rc={rc} {first}\n{out}\n")
    log.write("==== SUMMARY\n")
    for label, _ in cfg.REFS:
        log.write(f"{label:12s} " + " ".join(f"{t}={results[label][t]}" for t in cfg.TESTS) + "\n")
    log.close()
    shutil.rmtree(work)
    print(open(sys.argv[2]).read().split("==== SUMMARY\n")[1])


if __name__ == "__main__":
    main()
