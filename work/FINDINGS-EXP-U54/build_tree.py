#!/usr/bin/env python3
"""Build the evidence files of the OpenBSD drop 1 proof folders in the tracker clone.

Usage: build_tree.py TRACKER_CHECKOUT
Sources: the first run's published logs and scripts (finder lane), the second run's published logs
(verifier lane), the ten logs the report-writing lane already prepared for the base-errata folder,
and the second run's scripts recovered from that run's session record.
Every replacement is listed in the tables below. The script fails if a lab identifier survives.
"""
import json
import pathlib
import re
import shutil
import sys

LANE = pathlib.Path("/srv/lanes/FINDINGS-EXP-U54")
TRK = pathlib.Path(sys.argv[1])
FIRST = LANE / "src/EXP-U54-BSD-GUESTS/proof-for-publish/Nio692001__qubes-bsd-guests__openbsd-drop1"
SECOND = LANE / "src/EXP-U54-BSD-GUESTS-ver/proof-for-publish/Nio692001__qubes-bsd-guests__openbsd-drop1-ver"
DRAFT = pathlib.Path("/srv/lanes/COMMUNITY-SEC-DRAFT/out/proof-for-publish/Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/logs")
TRANSCRIPT = pathlib.Path("/srv/lanes/EXP-U54-BSD-GUESTS-ver/out.jsonl")
PREFIX = "Nio692001__qubes-bsd-guests__openbsd-drop1-"

UUID = re.compile(r"\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b")
LEFTOVER = re.compile(
    r"e2e-|e2e_|u5[0-9]v?\b|u54|perf[0-9]bm|\baws[0-9]?\b|qubes-lab-aws|EXP-U|/srv/lanes|/srv/qubes-lab|completion-2026"
    r"|\blab[23]\b|\be2e1\b|dom0-raw|ip-172-|172\.31\.|disp[0-9]{4}|\bi-0[0-9a-f]{8,17}\b|audit-host|dom0-baremetal"
    r"|44\.255\.58\.149|162\.19\.99\.30|16\.148\.201\.169|63\.180\.9\.182",
    re.I,
)

# Same table as the report-writing lane used for its ten logs, so both sets read alike.
SECOND_TABLE = [
    ("audit-host", "analysis-host"),
    ("dom0-baremetal", "dom0"),
    ("=== TEST 2: TEMPLATE BOOT (U54-01, U54-02, U54-06, U54-08, CLEAN) ===", "=== TEST 2: TEMPLATE BOOT ==="),
    ("_e2e_du54ver_dobsd_dt", "_openbsd_d8"),
    # Section labels of the rest of the bare-metal log: the internal finding numbers are dropped.
    ("=== TEST 3: APPVMS + LINUX CONTROL (U54-02, U54-03, U54-05, CLEAN FILECOPY) ===", "=== TEST 3: APPVMS + LINUX CONTROL ==="),
    ("--- U54-02 comparison ---", "--- update check comparison ---"),
    ("--- U54-03 inbound exposure before fix ---", "--- inbound exposure before fix ---"),
    ("--- U54-03 shared host key across second AppVM ---", "--- shared host key across second AppVM ---"),
    ("--- U54-03 runtime fix & outbound check ---", "--- runtime fix & outbound check ---"),
    ("--- U54-05 qvm-copy as user & Clean filecopy ---", "--- qvm-copy as user & Clean filecopy ---"),
    ("=== TEST 4: U54-06 OPENBSD NETVM ROLE ===", "=== TEST 4: OPENBSD NETVM ROLE ==="),
    ("=== TEST 5: U54-04 QVM-TEMPLATE KEY SCOPE WITH --repo-files ===", "=== TEST 5: QVM-TEMPLATE KEY SCOPE WITH --repo-files ==="),
    ("=== U54-07: bsd.xen qvhciwrite", "=== bsd.xen qvhciwrite"),
    ("=== U54-08: image vs repo diffs", "=== image vs repo diffs"),
    ("ssh aws '", "ssh lab-host '"),
]
# Second-run scripts: the names the second run's logs were already published with.
SCRIPT_TABLE = SECOND_TABLE + [
    ("e2e-u54ver-obsd-net", "obsd-net"),
    ("e2e-u54ver-obsd-t", "openbsd-8"),
    ("e2e-u54ver-obsd2", "obsd-test-2"),
    ("e2e-u54ver-obsd", "obsd-test"),
    ("e2e-u54ver-lin", "linux-test"),
    ("e2e-u54ver-net", "net-test"),
    ("/root/e2e/u54ver", "/tmp/openbsd-check"),
    ("29-e2e-u54ver.policy", "29-test.policy"),
    ("grep -E 'u54ver|openbsd-8'", "grep -E 'obsd-|linux-test|net-test|openbsd-8'"),
    ("grep -E 'e2e-u54ver'", "grep -E 'openbsd-8'"),
]

problems = []
written = []


def convert(text, table=()):
    for old, new in table:
        text = text.replace(old, new)
    return UUID.sub(lambda m: m.group(0) if "uuid:" in text[max(0, m.start() - 5):m.start()] else "<redacted>", text)


def emit(folder, rel, text):
    path = TRK / "proofs" / (PREFIX + folder) / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text if text.endswith("\n") else text + "\n")
    for i, line in enumerate(text.splitlines(), 1):
        m = LEFTOVER.search(line)
        if m:
            problems.append(f"{folder}/{rel}:{i}: {m.group(0)!r} in: {line[:150]}")
    written.append(f"proofs/{PREFIX}{folder}/{rel}")


def first(name):
    return (FIRST / name).read_text(errors="replace")


def second(name):
    return (SECOND / "logs" / name).read_text(errors="replace")


def cut(text, start=None, end=None):
    a = text.index(start) if start else 0
    b = text.index(end) if end else len(text)
    return text[a:b]


def transcript_code(lineno):
    with TRANSCRIPT.open(errors="replace") as fh:
        for i, line in enumerate(fh):
            if i == lineno:
                return json.loads(line)["args"]["code"]
    raise SystemExit(f"transcript line {lineno} not found")


def bash_body(code, var):
    start = code.index(var + " = r'''") + len(var + " = r'''")
    return code[start:code.index("'''", start)]


for src in sorted(DRAFT.iterdir()):
    dst = TRK / "proofs" / (PREFIX + "base-errata") / "logs" / src.name
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src, dst)
    for i, line in enumerate(src.read_text(errors="replace").splitlines(), 1):
        m = LEFTOVER.search(line)
        if m:
            problems.append(f"base-errata/logs/{src.name}:{i}: {m.group(0)!r} in: {line[:150]}")
    written.append(f"proofs/{PREFIX}base-errata/logs/{src.name}")

FIRST_FILES = [
    ("update-check", "logs/18-live-services-on.log", "logs/first-run-18-services-on.log"),
    ("update-check", "scripts/live-E1-services-on.sh", "scripts/first-run-services-on.sh"),
    ("update-check", "scripts/live-E2-after-update-check.sh", "scripts/first-run-after-update-check.sh"),
    ("inbound-ssh", "logs/13-live-appvm.log", "logs/first-run-13-app-qube.log"),
    ("inbound-ssh", "logs/15-live-inbound-fix.log", "logs/first-run-15-inbound-probes.log"),
    ("inbound-ssh", "scripts/live-B2-appvm.sh", "scripts/first-run-app-qube.sh"),
    ("inbound-ssh", "scripts/live-B4-inbound-fix.sh", "scripts/first-run-inbound-probes.sh"),
    ("repo-key-scope", "logs/17-live-repo-scope.log", "logs/first-run-17-repo-scope.log"),
    ("repo-key-scope", "scripts/live-C-repo-scope.sh", "scripts/first-run-repo-scope.sh"),
    ("install-timeout", "logs/10-live-install.log", "logs/first-run-10-install.log"),
    ("install-timeout", "logs/11-live-guide-as-written.log", "logs/first-run-11-guide-as-written.log"),
    ("install-timeout", "scripts/live-A-install.sh", "scripts/first-run-install.sh"),
    ("net-qube-role", "logs/20-live-netqube-smoke.log", "logs/first-run-20-net-qube-test.log"),
    ("net-qube-role", "scripts/live-F-netqube-smoke.sh", "scripts/first-run-net-qube-test.sh"),
    ("checks-that-held", "logs/01-release-verify.log", "logs/first-run-01-release-verify.log"),
    ("checks-that-held", "logs/05-package-site-files.txt", "logs/first-run-05-package-site-files.txt"),
    ("checks-that-held", "logs/12-live-template.log", "logs/first-run-12-template.log"),
    ("checks-that-held", "logs/14-live-filecopy.log", "logs/first-run-14-filecopy.log"),
    ("checks-that-held", "logs/19-live-cleanup.log", "logs/first-run-19-cleanup.log"),
    ("checks-that-held", "logs/21-live-ntpd-check.log", "logs/first-run-21-ntpd-check.log"),
    ("checks-that-held", "scripts/verify-release.sh", "scripts/first-run-verify-release.sh"),
    ("checks-that-held", "scripts/inspect-image.sh", "scripts/first-run-inspect-image.sh"),
    ("checks-that-held", "scripts/errata2txt.py", "scripts/first-run-errata2txt.py"),
    ("checks-that-held", "scripts/guest-check.sh", "scripts/first-run-guest-check.sh"),
    ("checks-that-held", "scripts/live-B1-template.sh", "scripts/first-run-template.sh"),
    ("checks-that-held", "scripts/live-B3-filecopy.sh", "scripts/first-run-filecopy.sh"),
    ("checks-that-held", "scripts/live-B3b-filecopy-normal.sh", "scripts/first-run-filecopy-normal.sh"),
    ("checks-that-held", "scripts/craft.py", "scripts/first-run-filecopy-sender.py"),
    ("checks-that-held", "scripts/live-D-update.sh", "scripts/first-run-update.sh"),
    ("checks-that-held", "scripts/live-G1-shipped-rcconf.sh", "scripts/first-run-ntpd-shipped-rcconf.sh"),
    ("checks-that-held", "scripts/live-G2-ntpd-window.sh", "scripts/first-run-ntpd-window.sh"),
    ("checks-that-held", "scripts/live-Z-cleanup.sh", "scripts/first-run-cleanup.sh"),
]
for folder, src, dst in FIRST_FILES:
    emit(folder, dst, convert(first(src)))

# The first run never published this attempt. The update-check page cites its start time.
emit("update-check", "logs/first-run-16a-update-attempt-aborted.log",
     convert((LANE / "src/EXP-U54-BSD-GUESTS/logs/raw/D-update.aborted-load.log").read_text(errors="replace")))

disas = second("02-binary-and-kernel-disas.log")
emit("usb-double-completion", "logs/second-run-02-usb-driver-disassembly.log",
     convert(cut(disas, "=== U54-07:", "=== U54-08:"), SECOND_TABLE))
emit("image-hygiene", "logs/second-run-02-source-against-image.log",
     convert(cut(disas, "=== U54-08:"), SECOND_TABLE))
emit("checks-that-held", "logs/second-run-04-bare-metal-complete.log",
     convert(second("04-live-baremetal.log"), SECOND_TABLE))

bm = bash_body(transcript_code(7564), "bm_script")
# The run that produced the saved log used the script after these recorded edits (session line 10289).
bm = bm.replace(
    "qvm-template install --keyring /root/e2e/u54ver/RPM-GPG-KEY-qubes-bsd-guests /root/e2e/u54ver/qubes-template-openbsd-8-8.0.1-1.noarch.rpm",
    "qvm-template --keyring /root/e2e/u54ver/RPM-GPG-KEY-qubes-bsd-guests install --name e2e-u54ver-obsd-t /root/e2e/u54ver/qubes-template-openbsd-8-8.0.1-1.noarch.rpm")
bm = bm.replace('echo "install_rc=$IRC elapsed=$((T1-T0))s"', 'echo "install_rc=$IRC elapsed=$((T1-T0))s"\n[ "$IRC" -eq 0 ] || exit 1')
bm = bm.replace("openbsd-8", "e2e-u54ver-obsd-t").replace("qubes-template-e2e-u54ver-obsd-t", "qubes-template-openbsd-8")
emit("checks-that-held", "scripts/second-run-bare-metal.sh", convert(bm, SCRIPT_TABLE))
emit("checks-that-held", "scripts/second-run-update-right-after-boot.sh",
     convert(bash_body(transcript_code(10854), "dom0_script"), SCRIPT_TABLE))
emit("checks-that-held", "scripts/second-run-full-update.sh",
     convert(bash_body(transcript_code(16615), "dom0_script2"), SCRIPT_TABLE))

(LANE / "EVIDENCE-FILES.txt").write_text("\n".join(written) + "\n")
print(len(written), "files written")
print("LEFTOVERS:", len(problems))
for line in problems[:80]:
    print("  ", line)
sys.exit(1 if problems else 0)
