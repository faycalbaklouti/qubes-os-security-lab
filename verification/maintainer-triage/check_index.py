#!/usr/bin/env python3
"""Fail closed on missing linked issues, broken review links, and false patch coverage.

This is an *index* gate, not a proof of vulnerability, patch correctness, or
safe deployment. It never contacts GitHub and does not execute PoCs.
"""

from pathlib import Path
import hashlib
import json
import re
import subprocess
import sys
from urllib.parse import unquote


ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
ISSUE_URL = re.compile(r"https://github\.com/QubesOS/qubes-issues/issues/(\d+)")
MARKDOWN_LINK = re.compile(r"(?<!!)\[[^\]\n]+\]\(([^)]+)\)")
EXPECTED = {9084, *range(11315, 11332)}
CRITICAL_DOCS = (
    "README.md",
    "advisories/README.md",
    "advisories/WORKAROUNDS.md",
    "patches/third-pass/README.md",
    "patches/fourth-pass/README.md",
    "reproducers/README.md",
    "traces/README.md",
    "verification/maintainer-triage/README.md",
    "advisories/02-outside-threat-model-worth-fixing/27-HIGH-LOCAL-qubes-guid-setuid-heap-overflow.md",
)


def touched_files(patch):
    """List paths really changed by git, recursive, or plain unified diffs."""
    text = patch.read_text()
    result = set()
    for line in text.splitlines():
        if line.startswith("diff --git a/") or line.startswith("diff -ruN a/"):
            prefix = "diff --git a/" if line.startswith("diff --git a/") else "diff -ruN a/"
            parts = line[len(prefix):].split(" b/", 1)
            if len(parts) == 2:
                result.add(parts[1])
        elif line.startswith("+++ b/"):
            result.add(line[len("+++ b/"):].split("\t", 1)[0].strip())
    return result


def linked_issue_numbers():
    names = subprocess.check_output(["git", "-C", str(ROOT), "ls-files", "-z"])
    result = set()
    for raw in names.split(b"\0"):
        if not raw:
            continue
        file = ROOT / raw.decode()
        if file.suffix not in (".md", ".log", ".txt") or not file.is_file():
            continue
        result.update(map(int, ISSUE_URL.findall(file.read_text(errors="replace"))))
    return result


def document_links(text):
    """Ignore apparent Markdown links in fenced command/code examples."""
    fence = None
    for line in text.splitlines():
        stripped = line.lstrip()
        marker = stripped[:3]
        if marker in ("```", "~~~"):
            fence = None if fence == marker else marker if fence is None else fence
            continue
        if fence is None:
            yield from MARKDOWN_LINK.findall(line)


def check():
    errors = []
    snapshot = json.loads((HERE / "github-issues-2026-12-02.json").read_text())
    snap_numbers = {int(item["number"]) for item in snapshot["issues"]}
    actual = linked_issue_numbers()
    for label, numbers in (("index snapshot", snap_numbers), ("linked issues", actual)):
        if numbers != EXPECTED:
            errors.append(f"{label}: missing={sorted(EXPECTED - numbers)}, unexpected={sorted(numbers - EXPECTED)}")
    if next(item for item in snapshot["issues"] if item["number"] == 11323)["state"] != "closed":
        errors.append("closed upstream #11323 is no longer marked closed; refresh triage")

    for rel in CRITICAL_DOCS:
        doc = ROOT / rel
        if not doc.is_file():
            errors.append(f"missing review document: {rel}")
    checked = 0
    for doc in ROOT.rglob("*.md"):
        if ".git" in doc.parts or not doc.is_file():
            continue
        rel = doc.relative_to(ROOT)
        for link in document_links(doc.read_text()):
            link = link.split("#", 1)[0].strip()
            if not link or "://" in link or link.startswith(("mailto:", "/")):
                continue
            checked += 1
            target = doc.parent / unquote(link)
            if not target.exists():
                errors.append(f"broken local link: {rel} -> {link}")

    gui = ROOT / "patches/fourth-pass"
    for name, expected_file in (
        ("23-qubes-gui-daemon-setuid-prop-overflow-and-pacat.patch", "pulse/pacat-simple-vchan.c"),
        ("26-qubes-gui-daemon-cardinal-overflow.patch", "gui-daemon/xside.c"),
    ):
        patch = gui / name
        if not patch.is_file():
            errors.append(f"missing patch: {patch.relative_to(ROOT)}")
        elif touched_files(patch) != {expected_file}:
            errors.append(f"{name} changes {sorted(touched_files(patch))}, expected only {expected_file}")
    for series in ("third-pass", "fourth-pass"):
        for patch in (ROOT / "patches" / series).glob("*.patch"):
            if (series, patch.name) in {
                ("third-pass", "03-qubes-core-admin-firewall-restore-devices.patch"),
                ("fourth-pass", "16-linux-xen-netback-mcast-xdp-hash-fixes.patch"),
            }:
                if "WITHDRAWN — NOT A PATCH" not in patch.read_text() or touched_files(patch):
                    errors.append(f"unsafe former patch was reactivated: {series}/{patch.name}")
                continue
            if not touched_files(patch):
                errors.append(f"{series}: patch has no recognizable unified diff: {patch.name}")
            text = patch.read_text()
            if re.search(r"(?m)^delete mode 100|^index [a-f0-9]+\.\.e69de29\b|^@@ -1,\d+ \+0,0 @@", text):
                errors.append(f"{series}: patch appears to delete a whole source file: {patch.name}")

    archives = {
        ROOT / "patches/third-pass/withdrawn/03-UNSAFE-qubes-core-admin-firewall-restore-devices.patch":
            "ef42757a5a1f8608d01f7d4abf00c7971da37b54527c97bc5bce79caf4f50718",
        ROOT / "patches/fourth-pass/withdrawn/16-UNSAFE-linux-xen-netback-mcast-xdp-hash-fixes.patch":
            "0bd498996605dcf22b55b26c764dee4d2c58161eb91c901e6ce24fdf39e3540a",
    }
    for archive, expected_sha in archives.items():
        if not archive.is_file() or hashlib.sha256(archive.read_bytes()).hexdigest() != expected_sha:
            errors.append(f"withdrawn patch archive missing or changed: {archive.relative_to(ROOT)}")

    gui_advisory = (ROOT / "advisories/02-outside-threat-model-worth-fixing/27-HIGH-LOCAL-qubes-guid-setuid-heap-overflow.md").read_text()
    if "26-qubes-gui-daemon-cardinal-overflow.patch" not in gui_advisory:
        errors.append("M2-01 advisory is not linked to the actual xside.c fix")
    if "23-qubes-gui-daemon-setuid-prop-overflow-and-pacat.patch" in gui_advisory:
        errors.append("M2-01 advisory still links an unrelated pacat patch as a fix")
    if "no live setuid" not in gui_advisory.lower():
        errors.append("M2-01 advisory must disclose the missing live setuid verification")
    closed_advisory = (ROOT / "advisories/02-outside-threat-model-worth-fixing/19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md").read_text()
    if "RETRACTED" not in closed_advisory or "No security impact was demonstrated" not in closed_advisory:
        errors.append("closed issue #11323 must remain visibly retracted")
    netback_index = (ROOT / "advisories/01-in-qubes-threat-model-qsb/00d-CRITICAL-xen-netback-multiqueue-mcast-double-free-and-panics.md").read_text()
    if "10,000 clean post-fix rounds” statement is withdrawn" not in netback_index:
        errors.append("M4-01 unverified post-fix run must stay explicitly retracted")
    pre_panic = ROOT / "traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt"
    if not pre_panic.is_file() or hashlib.sha256(pre_panic.read_bytes()).hexdigest() != "648a1e11f7014f4136a8f8f2c152a3fc0008fe97a153784aec3441c94a059851":
        errors.append("M4-01 published pre-fix console excerpt changed or missing; verify provenance before updating its digest")

    if errors:
        for message in errors:
            print("FAIL:", message, file=sys.stderr)
        return 1
    print(f"PASS: {len(actual)} linked issues (including log-only #9084), {checked} local review links present, GUI fix coverage truthful")
    print("NOTE: this check does not prove any issue, build any patch, or replace before/after tests")
    return 0


if __name__ == "__main__":
    sys.exit(check())
