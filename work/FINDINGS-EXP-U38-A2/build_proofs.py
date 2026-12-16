#!/usr/bin/env python3
"""Copy the finder's and verifier's evidence into the two new proof folders.

Raw logs keep every line byte for byte apart from lab host names, lab qube
names, lane names and boot IDs. The finder's tables and script comments also get
plain wording for its internal "lane" references, and the two statements that
the verification corrected are corrected in the tables.
"""
import os
import re
import shutil

L = "/srv/lanes/FINDINGS-EXP-U38-A2"
T = f"{L}/tracker"
FINDER_SCRUBBED = f"{L}/src/EXP-U38/proof-for-publish/dom0-fedora41-third-party-fix-gaps"
VERIFIER = f"{L}/src/EXP-U38-ver"
VERIFIER_PROOF = f"{VERIFIER}/proof-for-publish/QubesOS__qubes-manager__escape-rich-text-qube-strings"

AUDIT = f"{T}/proofs/QubesOS__dom0__fedora41-third-party-fix-gaps"
PANGO = f"{T}/proofs/QubesOS__dom0__pango-markup-stack-overflow"

BOOT = re.compile(r"\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b")
SUBS = [
    (re.compile(r"\bperf3bm\b"), "bare-metal-dom0"),
    (re.compile(r"\bperf2bm\b"), "bare-metal-dom0-2"),
    (re.compile(r"\be2e-u38v-upd\b"), "test-updatevm"),
    (re.compile(r"\be2e-exp-u38-upd\b"), "test-updatevm"),
    (re.compile(r"1\.1\.u38v\.fc41"), "1.1.test.fc41"),
    (re.compile(r"\bu38v-"), "test-"),
    (re.compile(r"\bu38v_"), "test_"),
    (re.compile(r"\bu38v\b"), "test"),
    (re.compile(r"EXP-U38-ver"), "verification-run"),
    (re.compile(r"EXP-U38"), "audit-run"),
    (re.compile(r"exp-u38-"), "test-"),
    (re.compile(r"\bexp-u38\b"), "test"),
    (re.compile(r"\bU38\b"), "test"),
]
# The finder's own scrub turned lane IDs into "an earlier audit lane"; say it in plain words.
WORDING = [
    ("# an earlier audit lane read-only inventory", "# Read-only inventory"),
    ("# an earlier audit lane benign test:", "# Benign test:"),
    ("# an earlier audit lane: stands", "# Stands"),
    ("# an earlier audit lane benign live chain check", "# Benign live chain check"),
    ("# an earlier audit lane live chain check", "# Live chain check"),
    ("|an earlier audit lane benign", "|benign"),
    ("|an earlier audit lane upstream", "|upstream"),
    ("repos an earlier audit lane compares against", "repos this audit compares against"),
    ("the an earlier audit lane filter fix", "the filter fix of an earlier audit"),
    ("other lanes (an earlier audit lane, an earlier audit lane)", "other audits"),
    ("(finding an earlier audit lane:", "(an earlier finding:"),
    ("an earlier audit lane and an earlier audit lane", "earlier audits"),
    ("where an earlier audit lane applies", "where an earlier finding applies"),
    ("covered by an earlier audit lane", "covered by earlier audits"),
    ("installed by another lane (another test, logged in /root/e2e/SWAP.log at 06:30 UTC)",
     "installed by another test (logged in the machine's package-swap log at 06:30 UTC)"),
    ("another lane had installed", "another test had installed"),
    ("This lane checks", "This audit checks"),
    ("how this lane knows (shown in a lane, or by reading code)", "how this audit knows (shown in a test, or by reading code)"),
    ("shown live in the the KVM host nested dom0", "shown live in a nested dom0"),
    ("not in this lane", "not in this audit"),
    ("the Qubes lanes", "the audits of Qubes code"),
    ("this lane", "this audit"),
    ("other lane", "another audit"),
]
WORDING_RE = [
    (re.compile(r"an earlier audit lane covered-clean section \d"), "an earlier audit"),
    (re.compile(r"an earlier audit lane"), "an earlier audit"),
]

PANGO_CONTAINER_LOGS = (
    "gtk-benign.log", "gtk-cve-2026-147323.log", "gtk-cve-2026-147323-valgrind.log",
    "pango-901.log", "pango-901-valgrind.log", "pango-902.log", "pango-902-valgrind.log",
    "pango-build.log",
)
PANGO_CONTAINER_SOURCES = ("pango_tests.c", "gtk_markup.py")
VERIFIER_VALGRIND_LOGS = (
    "vg-qlabel-benign.log", "vg-qlabel-cve10729.log", "vg-qmessagebox-cve10729.log", "vg-qtextedit-cve10729.log",
)
VERIFIER_REPRODUCERS = ("test_qt_sinks.py", "vg_qt_runner.py", "standin-qubes.TemplateSearch")
# The finder's short list carries proposals that are out of date; the folder README replaces it.
SKIP = {"cve/reachable-and-unfixed.md"}

LEFTOVER = {
    "host": r"\bperf[23]bm\b|\baws[234]?\b|\be2e1\b|lanes4",
    "lane": r"EXP-U\d+|exp-u38|u38v|\bU38\b|\blanes?\b",
    "qube": r"\be2e-[a-z0-9-]+",
    "inst": r"\bi-[0-9a-f]{8,}\b",
    "boot": BOOT.pattern,
    "path": r"/root/e2e|/srv/",
}


def scrub_text(s):
    s = BOOT.sub("removed", s)
    for pat, rep in SUBS:
        s = pat.sub(rep, s)
    for old, new in WORDING:
        s = s.replace(old, new)
    for pat, rep in WORDING_RE:
        s = pat.sub(rep, s)
    return s


def copy(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    raw = open(src, "rb").read()
    try:
        text = raw.decode("utf-8")
    except UnicodeDecodeError:
        shutil.copyfile(src, dst)
        return
    with open(dst, "w", encoding="utf-8", newline="") as f:
        f.write(scrub_text(text))


def copy_tree(src, dst, prefix):
    for root, _, files in os.walk(src):
        for name in files:
            rel = os.path.relpath(os.path.join(root, name), src)
            if f"{prefix}/{rel}" in SKIP:
                continue
            copy(os.path.join(root, name), os.path.join(dst, rel))


def move(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    os.rename(src, dst)


def edit(path, old, new, count=1):
    s = open(path, encoding="utf-8").read()
    found = s.count(old)
    if found != count:
        raise SystemExit(f"{path}: expected {count} of {old[:60]!r}, found {found}")
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write(s.replace(old, new))


def drop_line(path, start):
    lines = open(path, encoding="utf-8").read().split("\n")
    keep = [l for l in lines if not l.startswith(start)]
    if len(lines) - len(keep) != 1:
        raise SystemExit(f"{path}: expected one line starting {start!r}")
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write("\n".join(keep))


OPENSSL_NA = "not fixed; not applicable to how dom0 uses it"
OPENSSL_REASON = {
    "CVE-2026-22796": (
        "bug in the legacy PKCS#7 API (PKCS7_digest_from_attributes); the opt-in firmware path (qubes-fwupdmgr) "
        "verifies the .p7b with openssl cms -verify, which uses the CMS code, and OpenSSL's advisory of "
        "27 January 2026 names only the PKCS#7 API; corrected after verification "
        "(evidence/verification/openssl-cms-check-bare-metal-dom0.log)"
    ),
    "CVE-2026-45447": (
        "use-after-free in PKCS7_verify(); the opt-in firmware path (qubes-fwupdmgr) verifies the .p7b with "
        "openssl cms -verify, and OpenSSL's advisory of 9 June 2026 says that applications using the CMS APIs "
        "are not affected; corrected after verification (evidence/verification/openssl-cms-check-bare-metal-dom0.log)"
    ),
}


def correct_tables():
    tsv = f"{AUDIT}/cve/cve-table.tsv"
    lines = open(tsv, encoding="utf-8").read().split("\n")
    done = 0
    for i, line in enumerate(lines):
        cols = line.split("\t")
        if len(cols) > 6 and cols[0] == "openssl" and cols[2] in OPENSSL_REASON:
            cols[5] = OPENSSL_NA
            cols[6] = OPENSSL_REASON[cols[2]]
            lines[i] = "\t".join(cols)
            done += 1
    if done != 2:
        raise SystemExit(f"{tsv}: corrected {done} OpenSSL rows, expected 2")
    with open(tsv, "w", encoding="utf-8", newline="") as f:
        f.write("\n".join(lines))
    for path in (tsv, f"{AUDIT}/cve/cve-table.md"):
        edit(path, "(#901, commit 8aa2f8e9)", "(#901, commit 25f693e3)")
        edit(path, "(#902, commit 25f693e3)", "(#902, commit 8aa2f8e9)")
    md = f"{AUDIT}/cve/cve-table.md"
    edit(md, "| openssl | 3.2.6-2.fc41 | 225 | 31 | 78 |  |  | 1 |  |  |  | 3 |  |  |",
         "| openssl | 3.2.6-2.fc41 | 225 | 31 | 80 |  |  | 1 |  |  |  | 1 |  |  |")
    drop_line(md, "| openssl | CVE-2026-45447 |")
    drop_line(md, "| openssl | CVE-2026-22796 |")
    edit(f"{AUDIT}/evidence/upstream-sources/SOURCES.md",
         "commits 25f693e3 (#902, CVE-2026-147323) and 8aa2f8e9 (#901, CVE-2026-147322)",
         "commits 8aa2f8e9 (#902, CVE-2026-147323, pango/pango-item.c) and 25f693e3 (#901, CVE-2026-147322, pango/break.c)")


def build_audit_folder():
    for sub in ("inventory", "classification", "cve", "evidence"):
        copy_tree(f"{FINDER_SCRUBBED}/{sub}", f"{AUDIT}/{sub}", sub)
    ver = f"{AUDIT}/evidence/verification"
    copy(f"{VERIFIER_PROOF}/logs/bare-metal-3arm-qvm-template-gui.log", f"{ver}/bare-metal-3arm-qvm-template-gui.log")
    edit(f"{ver}/bare-metal-3arm-qvm-template-gui.log", "(bare-metal bare-metal-dom0, KSM off)",
         "(bare-metal bare-metal-dom0-2, KSM off)")
    copy(f"{VERIFIER}/raw-logs/container-qt-sinks.log", f"{ver}/container-qt-sinks.log")
    for name in VERIFIER_VALGRIND_LOGS:
        copy(f"{VERIFIER}/raw-logs/container-vg/{name}", f"{ver}/{name}")
    copy(f"{VERIFIER}/raw-logs/perf3bm-openssl-and-packages.log", f"{ver}/openssl-cms-check-bare-metal-dom0.log")
    for name in VERIFIER_REPRODUCERS:
        copy(f"{VERIFIER_PROOF}/reproducers/{name}", f"{ver}/reproducers/{name}")
    correct_tables()


def build_pango_folder():
    for name in PANGO_CONTAINER_LOGS:
        move(f"{AUDIT}/evidence/container/out/{name}", f"{PANGO}/container/out/{name}")
    for name in PANGO_CONTAINER_SOURCES:
        move(f"{AUDIT}/evidence/container/{name}", f"{PANGO}/container/{name}")
    ver = f"{PANGO}/verification"
    copy(f"{VERIFIER}/raw-logs/perf2bm-3arm-run1-with-zenity.log", f"{ver}/bare-metal-run-with-zenity.log")
    copy(f"{VERIFIER}/raw-logs/container-vg/zenity-vuln.log", f"{ver}/container-zenity-without-no-markup.log")
    copy(f"{VERIFIER}/raw-logs/container-vg/zenity-fixed.log", f"{ver}/container-zenity-with-no-markup.log")


def report_leftovers():
    for folder in (AUDIT, PANGO):
        count = 0
        for root, _, files in os.walk(folder):
            for name in files:
                count += 1
                path = os.path.join(root, name)
                try:
                    s = open(path, encoding="utf-8").read()
                except UnicodeDecodeError:
                    print(f"BINARY {path.replace(T + '/', '')}")
                    continue
                for kind, pat in LEFTOVER.items():
                    hits = re.findall(pat, s)
                    if hits:
                        print(f"LEFT {kind} {path.replace(T + '/', '')}: {sorted(set(hits))[:5]}")
        print(f"{folder.replace(T + '/', '')}: {count} files")


def main():
    readmes = {}
    for d in (AUDIT, PANGO):
        if os.path.exists(f"{d}/README.md"):
            readmes[d] = open(f"{d}/README.md", encoding="utf-8").read()
        if os.path.exists(d):
            shutil.rmtree(d)
    build_audit_folder()
    build_pango_folder()
    for d, text in readmes.items():
        with open(f"{d}/README.md", "w", encoding="utf-8") as f:
            f.write(text)
    report_leftovers()


if __name__ == "__main__":
    main()
