#!/usr/bin/env python3
import os
import re
import shutil
import sys

LANE = "/srv/lanes/EXP-U33-F01-FABLE"
RUNS = f"{LANE}/work/runs3/logs"
LAB = f"{LANE}/work/lab2"
OUT = f"{LANE}/work/proof"
MAIN = f"{OUT}/xenproject__xenvbd__live-sector-size-memory-leak"
SECOND = f"{OUT}/xenproject__xenvbd__sector-size-and-sg-bounds"

NAME_MAP = [
    ("e2e-u33f-win", "win11"),
    ("e2e-u33f-blk", "storage"),
    ("HOST=perf3bm", "HOST=test-host"),
    ("host=perf3bm", "host=test-host"),
]
BUILD_MAP = [
    (re.compile(r"^WORKING: .*\n", re.M), ""),
    (re.compile(r"host=ip-[0-9-]+ boot_id=[0-9a-f-]+ "), "host=build-host "),
    (re.compile(r"/srv/qubes-lab/runs/completion-20261212/EXP-U33-F01-FABLE/build/f01-built\.zip"), "built.zip"),
    (re.compile(r"F01_"), ""),
    (re.compile(r"f01-built\.zip"), "built.zip"),
]
EARLIER_MAP = [
    ("U33V-", "TEST-"),
    ("u33v-victim", "sgtest-victim"),
    ("u33v-trigger", "sgtest-trigger"),
    ("u33v.img", "disk.img"),
    ("C:\\u33v", "C:\\sgtest"),
]
LEFTOVER = re.compile(r"perf\dbm|e2e-|EXP-|[uU]33|ip-\d|/srv/|/root/e2e|qubes-lab|aws\d?\b|172\.31\.|10\.137\.|disp\d{3,}")

LOGS = [
    ("run-control.log", "01-control.log"),
    ("run-stock-attack.log", "02-shipped-driver.log"),
    ("run-base-attack.log", "03-unmodified-rebuild.log"),
    ("run-ref-attack.log", "04-reference-build.log"),
    ("run-ref-regression.log", "05-reference-build-other-disks.log"),
    ("run-reverted-attack.log", "06-shipped-driver-again.log"),
    ("run-ab-attack.log", "07-length-check-and-sg-bound.log"),
    ("run-b-attack.log", "08-sg-bound-only.log"),
    ("run-stock-resize.log", "09-resize-shipped-driver.log"),
    ("run-ref-resize.log", "10-resize-reference-build.log"),
    ("run-stock-verifier-attack.log", "11-reference-build-driver-verifier-run-1.log"),
    ("after-stock-verifier-attack.log", "11b-state-after-run-1.log"),
    ("run-ref-verifier-attack.log", "12-reference-build-driver-verifier-run-2.log"),
    ("after-ref-verifier-attack.log", "12b-state-after-run-2.log"),
]
SECTIONED = ["swap-install-base.log", "swap-install-ref.log", "swap-revert.log", "swap-install-ab.log",
             "swap-install-b.log", "verifier-on.log", "verifier-off.log", "first-verifier-attempt/verifier-on.log"]
BUGCHECK = "13-bugcheck-0x139-in-xenbus.txt"
POC = ["make_image.py", "backend_scan.py", "xs_write.py", "victim.ps1", "trigger.ps1", "task.ps1"]
HARNESS = ["run_attack.sh", "reg_disks.sh", "reg_resize.sh", "swap.sh", "swap_guest.ps1", "verifier.sh", "post_crash.sh",
           "minidump_stack.py"]


def read(path):
    return open(path, errors="replace").read().replace("\r", "")


def scrub(text):
    for a, b in NAME_MAP:
        text = text.replace(a, b)
    return text


def check(path, text):
    hit = LEFTOVER.search(text)
    if hit:
        line = text[: hit.start()].count("\n") + 1
        sys.exit(f"internal name left in {path}:{line}: {hit.group(0)!r}")


def put(path, text):
    check(path, text)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "w").write(text)


def main_folder():
    missing = []
    for src, dst in LOGS:
        p = f"{RUNS}/{src}"
        if not os.path.exists(p):
            missing.append(src)
            continue
        put(f"{MAIN}/logs/{dst}", scrub(read(p)))
    sections = []
    for name in SECTIONED:
        p = f"{RUNS}/{name}"
        if not os.path.exists(p):
            missing.append(name)
            continue
        parts = re.split(r"(?m)^(?==== \d{4}-\d\d-\d\dT\S+ (?:swap action=\S+|Driver Verifier (?:on|off) ===))", read(p))
        for part in parts:
            m = re.match(r"=== (\S+) ", part)
            if m and "DONE" not in part.split("\n", 1)[0]:
                sections.append((m.group(1), part))
    sections.sort()
    put(f"{MAIN}/logs/driver-installs.log", scrub("".join(s for _, s in sections)))
    events = "".join(l + "\n" for l in read(f"{RUNS}/fetch-dump.log").split("\n") if l.startswith(("EVENT ", "DUMP ")))
    bugcheck = (
        "Windows bugcheck 0x139 in the first Driver Verifier attempt. Assembled from three outputs.\n"
        "\n"
        "== 1. The boot that ended in the bugcheck. Driver Verifier was on for xenbus.sys, xeniface.sys,\n"
        "==    xenvbd.sys, xenvif.sys and xennet.sys, and xenvbd.sys was the reference build. ==\n"
        + read(f"{RUNS}/watch-ref-idle.log") + read(f"{RUNS}/steps-ref.log") +
        "\n== 2. Crash dumps and system log of the Windows qube, read the next day ==\n" + events +
        "\n== 3. The minidump, read with harness/minidump_stack.py ==\n"
        + read(f"{LANE}/work/dump/bugcheck-0x139-stack.txt")
    )
    put(f"{MAIN}/logs/{BUGCHECK}", scrub(bugcheck))
    build = read(f"{LANE}/work/build/run_build.clean.log")
    for rx, rep in BUILD_MAP:
        build = rx.sub(rep, build)
    put(f"{MAIN}/logs/build.log", build)
    for f in POC:
        put(f"{MAIN}/poc/{f}", read(f"{LAB}/poc/{f}"))
    for f in HARNESS:
        put(f"{MAIN}/harness/{f}", read(f"{LAB}/{f}"))
    ps = read(f"{LANE}/work/lab/f01-build.ps1").replace("F01_BUILD_DONE", "BUILD_DONE")
    put(f"{MAIN}/harness/build-variant.ps1", ps)
    header = (
        "Reference change for the xenvbd live sector-size bug. Not a submission.\n"
        "\n"
        "Base: xenvbd.git db1af4dede92 (\"Standardize blkif ring cleanup iteration\"),\n"
        "the commit that Qubes Windows Tools 4.3.0-1 is built from.\n"
        "Built with the EWDK as xenvbd 9.1.0.301; README.md says how it was run.\n"
        "It has no Signed-off-by and is not offered for inclusion. It is here so\n"
        "that the test logs can be checked against the change they belong to.\n"
        "Upstream master annotates these prototypes with SAL (_In_, _Out_); this\n"
        "diff is against the older tree and keeps its style.\n"
        "\n"
    )
    put(f"{MAIN}/reference-change.diff", header + read(f"{LANE}/work/fix/ref-pin-abc.diff"))
    for src, dst in [("control-stock-<public-ip>.log", "control.log"), ("before-stock-<public-ip>-attack.log", "shipped-driver.log"),
                     ("reverted-stock-<public-ip>-attack.log", "shipped-driver-again.log")]:
        text = read(f"{LANE}/ev/ver-pub-files/logs/{src}")
        for a, b in EARLIER_MAP:
            text = text.replace(a, b)
        put(f"{MAIN}/earlier-run/{dst}", text)
    return missing


def second_folder():
    src = read(f"{LANE}/ev/fin-pub-files/pv-e2e-live.log").split("\n")
    keep = [(2, 9, None), (29, 110, "lines 10-28: the qube is reset from a clean copy and the test scripts are copied in"),
            (153, 342, "lines 111-152: tests of other drivers"),
            (610, 630, "lines 343-609: the same test with an earlier prototype change, which is not published"),
            (648, 740, "lines 631-647: a test of another program")]
    out = []
    for first, last, note in keep:
        if note:
            out.append(f"[left out, {note}]")
        out.extend(src[first - 1:last])
    text = "\n".join(out) + "\n"
    for a, b in [("win_u33_", "win_"), (".u33bak", ".bak")]:
        text = text.replace(a, b)
    put(f"{SECOND}/driver-verifier-run.log", text)
    bug = read(f"{LANE}/ev/fin-pub-files/reverted-bugcheck.log")
    put(f"{SECOND}/bugcheck-after-restart.log", bug)


def trace_excerpt():
    text = scrub(read(f"{RUNS}/run-stock-attack.log"))
    lines = text.split("\n")
    start = next(i for i, l in enumerate(lines) if l.startswith("=== ") and l.endswith("PHASE write ==="))
    end = next(i for i, l in enumerate(lines) if l.startswith("TOTAL victim_secret_hits_in_image"))
    out = "\n".join(lines[start:end + 1]) + "\n"
    check("trace excerpt", out)
    open(f"{LANE}/work/out/issue-trace.txt", "w").write(out)
    return start + 1, end + 1


if __name__ == "__main__":
    if os.path.isdir(MAIN):
        for sub in ("logs", "poc", "harness", "earlier-run"):
            shutil.rmtree(f"{MAIN}/{sub}", ignore_errors=True)
    missing = main_folder()
    second_folder()
    first, last = trace_excerpt()
    print("missing sources:", missing)
    print("trace excerpt: lines %d-%d of logs/02-shipped-driver.log" % (first, last))
    for root, _, files in sorted(os.walk(OUT)):
        for f in sorted(files):
            p = os.path.join(root, f)
            print(f"{os.path.getsize(p):8d} {os.path.relpath(p, OUT)}")
