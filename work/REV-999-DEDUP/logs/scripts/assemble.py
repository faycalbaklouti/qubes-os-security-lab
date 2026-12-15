#!/usr/bin/env python3
"""Assemble the lane's log folders from the work tree.

usage: assemble.py
  lane/logs/...                                         raw logs, not for publication (lab names inside)
  lane/proof-for-publish/QubesOS__qubes-core-admin__999/  logs and scripts with lab names mapped to role names
"""
import os, re, shutil, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sanitize import clean

W = "/srv/lanes/REV-999-DEDUP/tmp/work"
LANE = "/srv/lanes/REV-999-DEDUP/out"
PROOF = f"{LANE}/proof-for-publish/QubesOS__qubes-core-admin__999"
RAW = f"{LANE}/logs"

def pub(src, rel):
    dst = os.path.join(PROOF, rel)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    data = clean(open(src, errors="replace").read())
    open(dst, "w").write(data)
    left = [w for w in ("perf3bm", "e2e-", "REV-999", "/srv/lanes", "aws2", "aws3", "u33") if w in data] + re.findall(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", data)
    if left:
        print("LEFTOVER", rel, left)

def raw(src, rel):
    dst = os.path.join(RAW, rel)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if os.path.isdir(src):
        shutil.copytree(src, dst, dirs_exist_ok=True)
    else:
        shutil.copy(src, dst)

for d in (PROOF, RAW):
    shutil.rmtree(d, ignore_errors=True)
    os.makedirs(d)

E = f"{W}/e2e/raw"
pub(f"{E}/arm-stock-before.log", "logs/live/1-before-stock.txt")
pub(f"{E}/arm-patched.log", "logs/live/2-after-patched.txt")
pub(f"{E}/arm-stock-after.log", "logs/live/3-stock-again.txt")
pub(f"{E}/run.log", "logs/live/package-swaps.txt")
pub(f"{W}/e2e/run.sh", "logs/live/run.sh")
if os.path.exists(f"{E}/hold.log") and "HOLD-FINISHED" in open(f"{E}/hold.log").read():
    pub(f"{E}/hold.log", "logs/live/4-stock-10-minutes.txt")
    pub(f"{W}/e2e/hold.sh", "logs/live/hold.sh")
    pub(f"{W}/e2e/lib.sh", "logs/live/lib.sh")
pub(f"{W}/logs/repo-check.txt", "logs/build/repo-check.txt")
for arm, n in (("stock-before", "1-before-stock"), ("patched", "2-after-patched"), ("stock-after", "3-stock-again")):
    for case in "AB":
        pub(f"{E}/watch-{arm}-{case}.txt", f"logs/live/qubesdb-watch-{n}-{case}.txt")
    j = open(f"{E}/journal-{arm}.txt", errors="replace").read().splitlines()
    keep = [l for l in j if " qubesd[" in l and any(k in l for k in ("irewall", "Exception in callback", "Task was destroyed"))]
    keep = keep or ["(no qubesd journal line of this arm mentions the firewall, an exception in a callback or a destroyed task)"]
    tmp = f"/tmp/rev999-journal-{arm}.txt"
    open(tmp, "w").write("\n".join(keep) + "\n")
    pub(tmp, f"logs/live/journal-firewall-lines-{n}.txt"); os.unlink(tmp)
pub(f"{W}/logs/arms/run.txt", "logs/unit/revert-check-summary.txt")
for f in sorted(os.listdir(f"{W}/logs/arms")):
    if f != "run.txt":
        pub(f"{W}/logs/arms/{f}", f"logs/unit/revert-check/{f}")
pub(f"{W}/logs/arms.py", "logs/unit/revert-check.py")
for arm, name in (("main", "main"), ("rev", "branch")):
    src = open(f"{W}/logs/full/{arm}.txt", errors="replace").read().splitlines()
    head = [l for l in src if l.startswith("#")]
    tail = [l for l in src if l.startswith(("FAILED ", "ERROR ")) or " passed" in l or l.startswith("exit=")]
    tmp = f"/tmp/rev999-full-{arm}.txt"
    open(tmp, "w").write("\n".join(head + ["(shortened to pytest's short test summary)"] + tail) + "\n")
    pub(tmp, f"logs/unit/full-suite-{name}.txt"); os.unlink(tmp)
pub(f"{W}/logs/full-tests.sh", "logs/unit/full-tests.sh")
pub(f"{W}/logs/lint/lint-main.txt", "logs/lint/lint-main.txt")
pub(f"{W}/logs/lint/lint-rev.txt", "logs/lint/lint-branch.txt")
pub(f"{W}/logs/lint.sh", "logs/lint/lint.sh")
pub(f"{W}/logs/stack-1036.txt", "logs/stack-1036.txt")
pub(f"{W}/logs/stack-1036.sh", "logs/stack-1036.sh")
pub(f"{W}/logs/release43.txt", "logs/unit/release43.txt")
pub(f"{W}/logs/release43.sh", "logs/unit/release43.sh")
pub(f"{W}/logs/patch-coverage.txt", "logs/unit/patch-coverage.txt")
pub(f"{W}/logs/patch-coverage.sh", "logs/unit/patch-coverage.sh")
pub(f"{W}/logs/probe-semantics.txt", "logs/probe-semantics.txt")
pub(f"{W}/logs/probe_semantics.py", "logs/probe_semantics.py")
pub(f"{W}/logs/build-core-dom0.sh", "logs/build/build-core-dom0.sh")
pub(f"{W}/logs/compare-rpms.txt", "logs/build/compare-rpms.txt")
pub(f"{W}/logs/compare-rpms.sh", "logs/build/compare-rpms.sh")
sums = subprocess.run(f"cd {W}/rpms && sha256sum stock/*.rpm pr999/*.rpm ctl/*.rpm && echo && for d in pr999 ctl; do echo \"$d built from $(cat $d/SOURCE_COMMIT)\"; done", shell=True, capture_output=True, text=True).stdout
open(f"{PROOF}/logs/build/SHA256SUMS.txt", "w").write(sums)
pub(f"{W}/proof/backport-equivalence.txt", "backport-equivalence.txt")
PATCH = "0001-firewall-schedule-rule-expiry-on-load-and-clone.patch"
shutil.copy(f"{W}/planned/{PATCH}", f"{PROOF}/{PATCH}")
subprocess.run(f"git -C {W}/bp4353 format-patch -1 --stdout HEAD > {PROOF}/backport-to-4.3.53.patch", shell=True, check=True)
subprocess.run(f"git -C {W}/qca format-patch -1 --stdout bp4353-tested > {PROOF}/backport-to-4.3.53-as-tested.patch", shell=True, check=True)
shutil.copy(f"{W}/proof/README.md", f"{PROOF}/README.md")

for src, rel in ((E, "live-raw"), (f"{W}/logs/arms", "unit/arms"), (f"{W}/logs/full", "unit/full"), (f"{W}/logs/lint", "lint"),
                 (f"{W}/logs/stack-1036.txt", "stack-1036.txt"), (f"{W}/logs/probe-semantics.txt", "probe-semantics.txt"),
                 (f"{W}/logs/compare-rpms.txt", "build/compare-rpms.txt"), (f"{W}/logs/build-pr999.log", "build/build-pr999.log"),
                 (f"{W}/logs/build-ctl.log", "build/build-ctl.log"), (f"{W}/rpms/pr999/rpmbuild.log", "build/rpmbuild-pr999.log"),
                 (f"{W}/rpms/pr999/builddep.log", "build/builddep-pr999.log"), (f"{W}/e2e/run.sh", "live-raw/run.sh"),
                 (f"{W}/e2e/hold.sh", "live-raw/hold.sh"), (f"{W}/e2e/lib.sh", "live-raw/lib.sh"),
                 (f"{W}/earlier-draft.diff", "earlier-draft-not-used.diff"), (f"{W}/commit-msg.txt", "commit-msg.txt"),
                 (f"{W}/logs/final-recheck.txt", "final-recheck.txt"), (f"{W}/logs/patch-coverage.txt", "patch-coverage.txt"),
                 (f"{W}/logs/release43.txt", "release43.txt"), (f"{W}/logs/repo-check.txt", "repo-check.txt"),
                 (f"{W}/logs/probe-stacked-timers.txt", "probe-stacked-timers.txt"),
                 (f"{W}/logs/probe-test006.txt", "probe-test006.txt"), (f"{W}/logs/repeat-test006.txt", "repeat-test006.txt"),
                 (f"{W}/logs/prev-8369478a", "prev-8369478a")):
    raw(src, rel)
for f in ("arms.py", "full-tests.sh", "lint.sh", "stack-1036.sh", "probe_semantics.py", "build-core-dom0.sh", "compare-rpms.sh", "sanitize.py", "assemble.py",
          "final-recheck.py", "final-recheck2.py", "make-body.py", "patch-coverage.sh", "release43.sh", "repo-check.py", "prep-round2.sh",
          "round2-s1.sh", "round2-s2.sh", "backport-equivalence.py", "probe_stacked_timers.py", "probe_test006.py",
          "repeat-test006.sh", "finish-round2.sh"):
    raw(f"{W}/logs/{f}", f"scripts/{f}")
print("proof files:", sum(len(fs) for _, _, fs in os.walk(PROOF)), "| raw files:", sum(len(fs) for _, _, fs in os.walk(RAW)))
print(subprocess.run(f"du -sh {PROOF} {RAW}; grep -rlE 'perf3bm|e2e-rev999|REV-999|/srv/lanes' {PROOF} | head", shell=True, capture_output=True, text=True).stdout)
