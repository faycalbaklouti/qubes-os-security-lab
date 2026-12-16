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
INLINE_CODE = re.compile(r"(`+).+?\1")
HISTORICAL_20261202 = {9084, *range(11315, 11332)}
EXPECTED = {9084, 9717, 11308, *range(11315, 11332), 11348, 11350, 11351, 1962, 11310, *range(11354, 11370), *range(11371, 11401), 11403, *range(11404, 11409), 11412, 11413, 3437, 10558, 11050, 11352, 11402, 5554, 8753, 10618, 10754, 10896}
# tools/refresh_submissions.py rewrites this page with every issue the audit opened, so it can't
# be held to the hand-kept inventory above.
GENERATED = {"docs/submissions.md"}
CRITICAL_DOCS = (
    "README.md",
    "advisories/README.md",
    "advisories/WORKAROUNDS.md",
    "patches/third-pass/README.md",
    "patches/fourth-pass/README.md",
    "reproducers/README.md",
    "traces/README.md",
    "verification/maintainer-triage/README.md",
    "advisories/02-outside-threat-model-worth-fixing/27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md",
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


def linked_issue_numbers(include_proofs=True):
    names = subprocess.check_output(["git", "-C", str(ROOT), "ls-files", "-z"])
    result = set()
    for raw in names.split(b"\0"):
        if not raw:
            continue
        rel = raw.decode()
        if rel.startswith(("ops/", "skills/", "work/")) or rel in GENERATED or (
                not include_proofs and rel.startswith(("proofs/", "docs/audits/", "advisories/"))):
            continue
        file = ROOT / rel
        if file.suffix not in (".md", ".log", ".txt") or not file.is_file():
            continue
        result.update(map(int, ISSUE_URL.findall(file.read_text(errors="replace"))))
    return result


def inventory_numbers():
    """Linked issue numbers the inventory must match; proofs, audit notes and advisories may also cite related upstream issues."""
    actual = linked_issue_numbers()
    return actual - ((actual - linked_issue_numbers(include_proofs=False)) - EXPECTED)


def document_links(text):
    """Ignore apparent Markdown links in fenced and inline command/code examples."""
    fence = None
    for line in text.splitlines():
        stripped = line.lstrip()
        marker = stripped[:3]
        if marker in ("```", "~~~"):
            fence = None if fence == marker else marker if fence is None else fence
            continue
        if fence is None:
            yield from MARKDOWN_LINK.findall(INLINE_CODE.sub("", line))


def check():
    errors = []
    snapshot = json.loads((HERE / "github-issues-2026-12-02.json").read_text())
    snap_numbers = {int(item["number"]) for item in snapshot["issues"]}
    if snap_numbers != HISTORICAL_20261202:
        errors.append(f"2026-12-02 snapshot: missing={sorted(HISTORICAL_20261202 - snap_numbers)}, unexpected={sorted(snap_numbers - HISTORICAL_20261202)}")
    current_snap = json.loads((HERE / "github-issues-2026-12-14.json").read_text())
    cur_numbers = {int(item["number"]) for item in current_snap["issues"]}
    actual = inventory_numbers()
    for label, numbers in (("current index snapshot", cur_numbers), ("linked issues", actual)):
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
        if rel.parts[0] == "work":
            continue  # raw lane files mirrored as written; their links point into the lab host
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
    withdrawn = {
        ("third-pass", "03-qubes-core-admin-firewall-restore-devices.patch"),
        ("third-pass", "04-qubes-core-admin-client-paranoid-restore-and-qvm-template.patch"),
        ("third-pass", "05-qubes-core-agent-linux-firewall-and-nftables.patch"),
        ("third-pass", "08-qubes-desktop-linux-common-appicons-traversal.patch"),
        ("fourth-pass", "10-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch"),
        ("fourth-pass", "16-linux-xen-netback-mcast-xdp-hash-fixes.patch"),
        ("fourth-pass", "17-linux-xen-pciback-and-scsiback-fixes.patch"),
        ("fourth-pass", "22-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch"),
        ("fourth-pass", "24-qubes-gui-agent-linux-clipboard-and-window-flags.patch"),
        ("fourth-pass", "11-qemu-xen-hvm-dirty-bitmap-bounds.patch"),
        ("fourth-pass", "12-qemu-xen-mapcache-vaddr-and-chain-invalidation.patch"),
        ("fourth-pass", "13-qemu-lsi53c895a-unplug-uaf-and-msgout.patch"),
        ("fourth-pass", "15-qubes-stubdom-double-buffer-fix.patch"),
        ("fourth-pass", "18-linux-usbip-core-iso-and-actual-length.patch"),
        ("fourth-pass", "19-linux-usbip-vhci-tx-rx-dequeue-uaf.patch"),
        ("fourth-pass", "20-linux-xen-netfront-rx-double-fetch-and-xdp.patch"),
        ("fourth-pass", "21-linux-xen-blkfront-free-ring-uaf-double-free.patch"),
        ("fourth-pass", "25-qubes-core-qrexec-daemon-oob-and-null-deref.patch"),
    }
    for series in ("third-pass", "fourth-pass"):
        for patch in (ROOT / "patches" / series).glob("*.patch"):
            if (series, patch.name) in withdrawn:
                contents = patch.read_text()
                if "WITHDRAWN" not in contents[:160] or "NOT A PATCH" not in contents[:160] or touched_files(patch):
                    errors.append(f"unsafe former patch was reactivated: {series}/{patch.name}")
                continue
            if not touched_files(patch):
                errors.append(f"{series}: patch has no recognizable unified diff: {patch.name}")
            text = patch.read_text()
            if re.search(r"(?m)^delete mode 100|^index [a-f0-9]+\.\.e69de29\b|^@@ -1,\d+ \+0,0 @@", text):
                errors.append(f"{series}: patch appears to delete a whole source file: {patch.name}")

    archives = {
        ROOT / "patches/third-pass/withdrawn/04-UNSAFE-qubes-core-admin-client-paranoid-restore-and-qvm-template.patch":
            "9584977242b681d405c6c5c913b1196a143c22ce645eb44b923fe102d19b13e5",
        ROOT / "patches/third-pass/withdrawn/03-UNSAFE-qubes-core-admin-firewall-restore-devices.patch":
            "ef42757a5a1f8608d01f7d4abf00c7971da37b54527c97bc5bce79caf4f50718",
        ROOT / "patches/third-pass/withdrawn/08-INCOMPLETE-qubes-desktop-linux-common-appicons-traversal.patch":
            "90e0332f93fbf4a76371d84f100cce9b32f76fdc706326f0548b587aceaf59e0",
        ROOT / "patches/third-pass/withdrawn/05-UNSAFE-qubes-core-agent-linux-firewall-and-nftables.patch":
            "d089fc84907a597a4e0cdf2de4df035e6951240587abf2f3bfe13fe3e54040c5",
        ROOT / "patches/fourth-pass/withdrawn/16-UNSAFE-linux-xen-netback-mcast-xdp-hash-fixes.patch":
            "0bd498996605dcf22b55b26c764dee4d2c58161eb91c901e6ce24fdf39e3540a",
        ROOT / "patches/fourth-pass/withdrawn/10-UNSAFE-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch":
            "cd92dadc2da2436aac58a4739ed0a0e52c371d04b8b9988d96e3a7bda533b352",
        ROOT / "patches/fourth-pass/withdrawn/17-UNSAFE-linux-xen-pciback-and-scsiback-fixes.patch":
            "7c5c598cd95d3d9ebeb2342ee7673e3115875c2252467f49fd75044ff31974c2",
        ROOT / "patches/fourth-pass/withdrawn/22-UNSAFE-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.patch":
            "7276b6c0bdc75e72c6c676420739a0689b4b73c05b733a7d3ceb87eb67df63ee",
        ROOT / "patches/fourth-pass/withdrawn/24-INCOMPLETE-qubes-gui-agent-linux-clipboard-and-window-flags.patch":
            "b5f3e9567722187a4702fcebcf66736683d58b4605dfcfc627b2ea062fb39bc7",
        ROOT / "patches/fourth-pass/withdrawn/11-INCOMPLETE-qemu-xen-hvm-dirty-bitmap-bounds.patch":
            "2e2cd923f83234964757e3d6b1a3cc837470319a10711c0dffaa016bdc1953e0",
        ROOT / "patches/fourth-pass/withdrawn/12-UNSAFE-qemu-xen-mapcache-vaddr-and-chain-invalidation.patch":
            "0a7927937fabcc09ecf4307a6a148e9ddbe603bcf94db44f9f0547825725c392",
        ROOT / "patches/fourth-pass/withdrawn/13-UNSAFE-qemu-lsi53c895a-unplug-uaf-and-msgout.patch":
            "ca8938b5042bc9a9f28dcd1815928d4830439b66c7e9a3e5c4b965d7725adc83",
        ROOT / "patches/fourth-pass/withdrawn/15-UNVERIFIED-qubes-stubdom-double-buffer-fix.patch":
            "6a1ca1751df72c680f01df334659c371f50eec92eca9d1e0bce4278e3be34342",
        ROOT / "patches/fourth-pass/withdrawn/18-UNVERIFIED-linux-usbip-core-iso-and-actual-length.patch":
            "1214ea32cc27efb6530e22cd0f184b2f519d8ff3a26996436314be0b0b2f7363",
        ROOT / "patches/fourth-pass/withdrawn/19-UNSAFE-linux-usbip-vhci-tx-rx-dequeue-uaf.patch":
            "362bcca28a134599ad20c574ae1a4e785b4507c6c8b371661bf1616e2b2e4b94",
        ROOT / "patches/fourth-pass/withdrawn/20-UNSAFE-linux-xen-netfront-rx-double-fetch-and-xdp.patch":
            "8697c06f6c61f29370970137cce48334735f3506ab9c7261821b00793850bd9d",
        ROOT / "patches/fourth-pass/withdrawn/21-INCOMPLETE-linux-xen-blkfront-free-ring-uaf-double-free.patch":
            "9b39b34177f40f2f17fb6e2695c12ec21cf7368039af08680adf41b98f2c642b",
        ROOT / "patches/fourth-pass/withdrawn/25-UNSAFE-qubes-core-qrexec-daemon-oob-and-null-deref.patch":
            "637e25b959b9bc035ad8524df506ae0994e81cf960c5151e9a5512942339a03b",
    }
    for archive, expected_sha in archives.items():
        if not archive.is_file() or hashlib.sha256(archive.read_bytes()).hexdigest() != expected_sha:
            errors.append(f"withdrawn patch archive missing or changed: {archive.relative_to(ROOT)}")

    trace20 = (ROOT / "traces/20-asan-linux-61864-reverse-netfront-blkfront-usbip.txt").read_bytes()
    if hashlib.sha256(trace20).hexdigest() != "ba540256e919e6e11d54989e89c8f7bf702462f48814bd06f8fd702eecc11e40":
        errors.append("Trace 20 original bytes changed or missing")
    correction = (ROOT / "verification/maintainer-triage/2026-12-02-qemu-and-frontends-correction.md").read_text()
    if "-DFIXED=0" not in correction or "#ifdef FIXED" not in correction or "no pre-fix model was executed" not in correction:
        errors.append("Trace 20 false pre/post evidence has no visible correction")
    for old_url in (
        "advisories/retracted/RETRACTED-03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md",
        "advisories/retracted/RETRACTED-00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md",
        "advisories/retracted/RETRACTED-00f-HIGH-xen-ring-minus-1-guest-host-panics.md",
        "advisories/retracted/RETRACTED-00b-CRITICAL-qemu-stubdom-vram-overflow-and-mapcache-uaf.md",
        "advisories/retracted/RETRACTED-00e-CRITICAL-reverse-boundary-xen-netfront-blkfront-usbip-ring0.md",
    ):
        if "retracted" not in (ROOT / old_url).read_text()[:250].lower():
            errors.append(f"historical QSB label not retracted: {old_url}")

    candidate_prefix = "verification/maintainer-triage/candidates/"
    tracked_candidates = set(subprocess.check_output([
        "git", "-C", str(ROOT), "ls-files", "-z", "--", candidate_prefix,
    ]).decode().split("\0"))
    raw_logs = (
        *(f"11318/logs/{branch}-{state}-focused-pytest.log"
          for branch in ("main", "r43") for state in ("prefix", "postfix")),
        *(f"11320/logs/pytest-{state}-{branch}-{config}-{dns}.log"
          for state in ("pre", "post") for branch in ("main", "r43")
          for config, dns in (("bare", "resolved"), ("full", "resolved"),
                              ("full", "none"))),
    )
    raw_logs += tuple(
        f"11324/logs/v2-{branch}-{state}-pytest.log"
        for branch in ("main", "release4.3", "pr81")
        for state in ("prefix", "postfix")
    ) + ("11324/logs/v2-probe-all.log", "11324/logs/v2-pr81-plus-committed-fix-pytest.log")
    for relative in raw_logs:
        if candidate_prefix + relative not in tracked_candidates:
            errors.append(f"candidate raw log missing from Git index: {relative}")

    # Review-only packets: archive contents and the host-kernel test scope are fixed.
    candidates = {
        "11318/main.patch": "117a58efd853706dfbe9be9da03bc4b4dabe115dc157f591405ef3e90ee592d8",
        "11318/release4.3.patch": "aa3e07f6f00cd077a85e11766efd610f128cce1eb05c255b1c9a872c4c105ada",
        "11320/guard.patch": "e37ff1bc97996c400a3cc8c4694da50ef457f862f0c3d43939c5755010dff9c7",
        "11324/main.patch": "8e758f567ad6dc4c6698d50212b6d712a93a9851ece525341341c5d765d0e2d2",
        "11324/release4.3.patch": "ba45ca769d1ebeadc0137b5e7d76171ce2931873de7775456755c7a8e80cc40e",
    }
    for relative, sha in candidates.items():
        file = HERE / "candidates" / relative
        if not file.is_file() or hashlib.sha256(file.read_bytes()).hexdigest() != sha:
            errors.append(f"review-only candidate missing or altered: {relative}")
    guard = HERE / "candidates/11320/guard.patch"
    if touched_files(guard) != {"network/qubes-ipv4.nft", "network/qubes-ipv6.nft"}:
        errors.append("#11320 candidate must change only the two forward-chain files")
    for case in ("11318", "11320", "11324"):
        summary = (HERE / "candidates" / case / "README.md").read_text().lower()
        if "not" not in summary or "live" not in summary or "fable" not in summary:
            errors.append(f"review-only scope disclosure lost: {case}")
    matrix = (HERE / "candidates/11320/logs/10-run-all.txt").read_text()
    if (matrix.count("pre-fix fails exactly as expected") != 6 or
            matrix.count("post-fix passes") != 6 or
            "overall status=0" not in matrix):
        errors.append("#11320 archived kernel-netns pre/post matrix incomplete")
    appicons = HERE / "candidates/11324/main.patch"
    if touched_files(appicons) != {"qubesappmenus/__init__.py", "qubesappmenus/tests.py"}:
        errors.append("#11324 candidate touches more than the icon function and its tests")
    for tree, post in (("main", "24 passed"), ("release4.3", "16 passed"), ("pr81", "42 passed")):
        prelog = (HERE / f"candidates/11324/logs/v2-{tree}-prefix-pytest.log").read_text()
        postlog = (HERE / f"candidates/11324/logs/v2-{tree}-postfix-pytest.log").read_text()
        if "3 failed" not in prelog or post not in postlog:
            errors.append(f"#11324 real-function pre/post logs incomplete: {tree}")
    for branch, old, new in (
        ("main", "6 failed, 101 passed, 2 xfailed", "107 passed, 2 xfailed"),
        ("r43", "6 failed, 83 passed, 1 skipped, 2 xfailed", "89 passed, 1 skipped, 2 xfailed"),
    ):
        pre = (HERE / f"candidates/11318/logs/{branch}-prefix-focused-pytest.log").read_text()
        post = (HERE / f"candidates/11318/logs/{branch}-postfix-focused-pytest.log").read_text()
        if old not in pre or new not in post:
            errors.append(f"#11318 archived offline pre/post test log incomplete: {branch}")

    refs = json.loads((HERE / "upstream-refs-2026-12-02.json").read_text())
    if len(refs["repos"]) != 23 or any(
        repo.get("freshness") != "tracking-current" or
        repo.get("upstream_sha") != repo.get("local_tracking_sha")
        for repo in refs["repos"]
    ):
        errors.append("23-repository read-only upstream ref snapshot is incomplete; re-verify before claiming ref freshness")

    gui_advisory = (ROOT / "advisories/02-outside-threat-model-worth-fixing/27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md").read_text()
    if "26-qubes-gui-daemon-cardinal-overflow.patch" not in gui_advisory:
        errors.append("M2-01 advisory is not linked to the actual xside.c fix")
    if "23-qubes-gui-daemon-setuid-prop-overflow-and-pacat.patch" in gui_advisory:
        errors.append("M2-01 advisory still links an unrelated pacat patch as a fix")
    if "no live setuid" not in gui_advisory.lower():
        errors.append("M2-01 advisory must disclose the missing live setuid verification")
    closed_advisory = (ROOT / "advisories/retracted/RETRACTED-19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md").read_text()
    if "RETRACTED" not in closed_advisory or "No security impact was demonstrated" not in closed_advisory:
        errors.append("closed issue #11323 must remain visibly retracted")
    netback_index = (ROOT / "advisories/01-in-qubes-threat-model-qsb/06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md").read_text()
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
