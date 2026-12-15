#!/usr/bin/env python3
import hashlib
import json
import pathlib
import re
import shutil
import sys

sys.path.insert(0, "/root/.omo/agent/skills/qubes-description-quality/tools")
import style_check  # noqa: E402

LANE = pathlib.Path("/srv/lanes/FINDINGS-EXP-U43")
SRC = LANE / "src"
FINDER = SRC / "EXP-U43"
VERIFIER = SRC / "EXP-U43-ver"
WORK = LANE / "work"
PROOFS = LANE / "tracker" / "proofs"

RUNS = PROOFS / "alex-schose__qubes-mcp__audit-runs"
FOLDERS = {
    "clone": PROOFS / "alex-schose__qubes-mcp__lead-clone-firewall",
    "menu": PROOFS / "alex-schose__qubes-mcp__menu-items-png-retint",
    "probes": PROOFS / "alex-schose__qubes-mcp__qube-name-probes",
    "whonix": PROOFS / "alex-schose__qubes-mcp__whonix-gateway-policy",
    "template": PROOFS / "alex-schose__qubes-mcp__hidden-project-template-guard",
}
FINDING_OF = {"clone": "01", "menu": "02", "whonix": "03", "probes": "04", "template": "05"}
SECTION_OWNER = {
    "F1a": "clone", "F1b": "clone",
    "F2": "menu", "F2a": "menu", "F2b": "menu",
    "F3": "whonix",
    "F4": "probes", "F4a": "probes", "F4b": "probes", "F4c": "probes",
    "F5": "template",
}

NAME_MAP = [
    ("no-such-qube-u43v", "no-such-qube"),
    ("no-such-qube-u43", "no-such-qube"),
    ("e2e-u43v-tpl-unused", "tpl-unused"),
    ("e2e-u43v-tpl-hid", "tpl-hidden"),
    ("e2e-u43v-tpl", "tpl-guarded"),
    ("e2e-u43v-whonixgw", "whonix-gw-standin"),
    ("e2e-u43v-gw-api", "gw-api"),
    ("e2e-u43v-gw-tor", "gw-tor"),
    ("e2e-u43v-clear-up", "clearnet-up"),
    ("e2e-u43v-tor-up", "tor-up"),
    ("e2e-u43v-outside", "outside-qube"),
    ("e2e-u43v-hub", "mcp-hub"),
    ("e2e-u43v-victim", "victim"),
    ("e2e-u43v-icon", "icon"),
    ("e2e-u43-tpl-unused", "tpl-unused"),
    ("e2e-u43-tpl-hid", "tpl-hidden"),
    ("e2e-u43-tpl", "tpl-guarded"),
    ("e2e-u43-whonixgw", "whonix-gw-standin"),
    ("e2e-u43-gw-api", "gw-api"),
    ("e2e-u43-gw-tor", "gw-tor"),
    ("e2e-u43-net", "clearnet-up"),
    ("e2e-u43-outside", "outside-qube"),
    ("e2e-u43-hub", "mcp-hub"),
    ("e2e-u43-victim", "victim"),
    ("e2e-u23v-store", "other-test-1"),
    ("e2e-u23v-priv-dvm", "other-test-2"),
    ("e2e-u23v-mgmt-tpl", "other-test-3"),
    ("e2e-u23v-mgmt-dvm", "other-test-4"),
    ("e2e-sb-persist", "other-test-5"),
    ("e2e-sb-dvm", "other-test-6"),
    ("e2e-u44ver-a", "other-test-7"),
    ("e2e-u44ver-b", "other-test-8"),
    ("e2e-u44ver-deny", "other-test-9"),
    ("e2e-u44ver-usb", "other-test-10"),
    ("host=perf3bm", "host=<lab-host>"),
    ("install_u43", "install_first_patch_set"),
    ('prefix="u43whx-"', 'prefix="whx-"'),
    ("EXP-U43", "first-patch-set"),
]
TREE_MAP = [
    ("base", "unmodified"),
    ("patch1", "first-patch-set"),
    ("f4c", "complete-probe-change"),
    ("c4alone", "complete-change-alone"),
]
POC_PATH = re.compile(r"(?:\.\./)*/?srv/(?:qubes-lab/runs/completion-20261212|lanes)/EXP-U43/finding-0\d/poc")
WORK_PATH = re.compile(r"/srv/lanes/FINDINGS-EXP-U43/work/")
LEFTOVER = re.compile(
    r"u43|u44|u23|perf\dbm|e2e-|/srv/|completion-2026|EXP-|FINDINGS-|\blanes\b|\baws\d?\b"
    r"|\b\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}\b|\bi-0[0-9a-f]{8,}\b",
    re.I,
)

counts = {}
written = []
excerpts = {}
RUN_NAME = {}


def scrub(text):
    text, n = POC_PATH.subn("<poc>", text)
    counts["<poc> path"] = counts.get("<poc> path", 0) + n
    text, n = WORK_PATH.subn("<work>/", text)
    counts["<work> path"] = counts.get("<work> path", 0) + n
    for old, new in TREE_MAP:
        text = text.replace(f"<work>/{old}/", f"<work>/{new}/").replace(f"tree: {old}\n", f"tree: {new}\n")
    for old, new in NAME_MAP:
        n = text.count(old)
        if n:
            counts[f"{old} -> {new}"] = counts.get(f"{old} -> {new}", 0) + n
            text = text.replace(old, new)
    return text


def put(dest, text):
    hits = sorted({m.group(0) for m in LEFTOVER.finditer(text)})
    hits += sorted({f"{label}: {m.group(0)}" for label, pat in style_check.INTERNAL for m in pat.finditer(text)})
    hits += [m.group(0) for m in style_check.public_ipv4(text)]
    if hits:
        sys.exit(f"leftover internal strings in {dest}: {hits}")
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_text(text)
    written.append(dest)


def copy(src, dest):
    put(dest, scrub(pathlib.Path(src).read_text()))
    RUN_NAME[str(src)] = dest


def ranges(numbers):
    out, start, prev = [], None, None
    for n in numbers:
        if start is None:
            start = prev = n
        elif n == prev + 1:
            prev = n
        else:
            out.append((start, prev))
            start = prev = n
    if start is not None:
        out.append((start, prev))
    return out


def sections(text):
    head, parts, title, body = [], [], None, []
    for number, line in enumerate(text.splitlines(keepends=True), 1):
        m = re.match(r"--- (F\d[a-c]?|NORMAL-USE)\b", line)
        if m:
            if title:
                parts.append((title, body))
            title, body = m.group(1), [(number, line)]
        elif title:
            body.append((number, line))
        else:
            head.append((number, line))
    if title:
        parts.append((title, body))
    return head, parts


def split_arm(src, host, arm):
    text = scrub(pathlib.Path(src).read_text())
    head, parts = sections(text)
    full = RUN_NAME[str(src)]
    for key, folder in FOLDERS.items():
        mine = [pair for title, body in parts if SECTION_OWNER.get(title) == key for pair in body]
        if not mine:
            sys.exit(f"no section for {key} in {src}")
        dest = folder / "logs" / f"{host}-{arm}.txt"
        put(dest, "".join(line for _, line in head + mine))
        excerpts[dest] = (full, ranges([n for n, _ in head + mine]))
    if "".join(line for _, line in head + [p for _, body in parts for p in body]) != text:
        sys.exit(f"sections do not add up to the file: {src}")


def diff_only(src, dest):
    text = pathlib.Path(src).read_text()
    start = text.index("diff --git ")
    end = text.rfind("\n-- \n")
    put(dest, scrub(text[start:end + 1] if end > start else text[start:]))


def main():
    a, b = FINDER / "live-proof", VERIFIER / "live-proof"
    for folder in list(FOLDERS.values()) + [RUNS]:
        for sub in ("logs", "harness", "patch", "patch-tested", "host-a", "host-b", "offline"):
            shutil.rmtree(folder / sub, ignore_errors=True)

    copy(a / "00-env.txt", RUNS / "host-a" / "00-env.txt")
    copy(a / "01-install-base.txt", RUNS / "host-a" / "01-install.txt")
    matrix = json.loads(scrub((a / "02-live-policy-matrix.txt").read_text()))
    if len(matrix["allows"]) != matrix["allow_count"]:
        sys.exit("matrix allow count does not match its rows")
    copy(a / "02-live-policy-matrix.txt", RUNS / "host-a" / "02-policy-matrix.json")
    copy(a / "03-live-proptest.txt", RUNS / "host-a" / "03-property-test.txt")
    copy(a / "04-arm1-before.txt", RUNS / "host-a" / "04-before.txt")
    copy(a / "05-arm2-after-and-regression.txt", RUNS / "host-a" / "05-after-and-normal-use.txt")
    copy(a / "06-arm3-reverted.txt", RUNS / "host-a" / "06-reverted.txt")
    copy(a / "07-cleanup-verify.txt", RUNS / "host-a" / "07-cleanup.txt")

    copy(b / "00-env.txt", RUNS / "host-b" / "00-env.txt")
    copy(b / "01-install-base.txt", RUNS / "host-b" / "01-install.txt")
    copy(b / "02-arm1-before.txt", RUNS / "host-b" / "02-before.txt")
    copy(b / "03-arm2a-after-exp-u43.txt", RUNS / "host-b" / "03-after-first-patch-set-and-normal-use.txt")
    copy(b / "04-arm2b-after-f4complete.txt", RUNS / "host-b" / "04-after-complete-probe-change.txt")
    copy(b / "05-arm3-reverted.txt", RUNS / "host-b" / "05-reverted.txt")
    copy(b / "06-cleanup-verify.txt", RUNS / "host-b" / "06-cleanup.txt")
    copy(b / "run.log", RUNS / "host-b" / "run.log")
    copy(LANE / "notes" / "selfcheck2-perf3bm.out", RUNS / "host-a" / "08-self-check.txt")
    copy(LANE / "notes" / "selfcheck2-perf2bm.out", RUNS / "host-b" / "07-self-check.txt")

    copy(VERIFIER / "logs" / "02-harness-3arm.txt", RUNS / "offline" / "harness-second-run.txt")
    copy(FINDER / "regression-base.txt", RUNS / "offline" / "audit-pytest-unmodified.txt")
    copy(FINDER / "regression-head.txt", RUNS / "offline" / "audit-pytest-first-patch-set.txt")
    for tree, name in TREE_MAP:
        log = WORK / "logs" / (f"{tree}.txt" if tree == "c4alone" else f"unittest-{tree}.txt")
        if log.exists() and "exit code:" in log.read_text():
            copy(log, RUNS / "offline" / f"unittest-{name}.txt")

    split_arm(a / "04-arm1-before.txt", "host-a", "before")
    split_arm(a / "05-arm2-after-and-regression.txt", "host-a", "after")
    split_arm(a / "06-arm3-reverted.txt", "host-a", "reverted")
    split_arm(b / "02-arm1-before.txt", "host-b", "before")
    split_arm(b / "03-arm2a-after-exp-u43.txt", "host-b", "after")
    split_arm(b / "05-arm3-reverted.txt", "host-b", "reverted")

    probes = FOLDERS["probes"]
    old, new = probes / "logs" / "host-b-after.txt", probes / "logs" / "host-b-after-first-patch-set.txt"
    old.rename(new)
    written[written.index(old)] = new
    excerpts[new] = excerpts.pop(old)
    copy(b / "04-arm2b-after-f4complete.txt", probes / "logs" / "host-b-after-complete-change.txt")
    copy(VERIFIER / "logs" / "01-offline-policy-oracle-check.txt", probes / "logs" / "policy-parser-unmodified-and-first-patch-set.txt")
    copy(VERIFIER / "logs" / "03-f4-complete-offline.txt", probes / "logs" / "policy-parser-complete-change.txt")

    for key, folder in FOLDERS.items():
        poc = FINDER / f"finding-{FINDING_OF[key]}" / "poc"
        for script in sorted(poc.glob("test_poc_*.py")):
            copy(script, folder / "harness" / script.name)
        for arm in ("before", "after", "reverted"):
            copy(poc / f"harness-{arm}.txt", folder / "harness" / f"harness-{arm}.txt")
        patches = sorted((FINDER / f"finding-{FINDING_OF[key]}" / "patch").glob("*.patch"))
        if len(patches) != 1:
            sys.exit(f"expected one patch for {key}")
        name = "first-change-incomplete.diff" if key == "probes" else "tested-change.diff"
        diff_only(patches[0], folder / "patch-tested" / name)
    diff_only(VERIFIER / "f4-complete-policy.diff", probes / "patch-tested" / "complete-change.diff")

    for dest, (full, spans) in excerpts.items():
        lines = full.read_text().splitlines(keepends=True)
        if "".join("".join(lines[a - 1:b]) for a, b in spans) != dest.read_text():
            sys.exit(f"excerpt does not match its line ranges: {dest}")

    sums = []
    for path in sorted(p for p in RUNS.rglob("*") if p.is_file() and p.name not in ("README.md", "SHA256SUMS")):
        sums.append(f"{hashlib.sha256(path.read_bytes()).hexdigest()}  {path.relative_to(RUNS)}\n")
    (RUNS / "SHA256SUMS").write_text("".join(sums))
    written.append(RUNS / "SHA256SUMS")

    table = {}
    for dest, (full, spans) in sorted(excerpts.items()):
        folder = dest.parents[1].name
        sed = ";".join(f"{a},{b}p" if a != b else f"{a}p" for a, b in spans)
        table.setdefault(folder, []).append({
            "excerpt": f"logs/{dest.name}",
            "full": f"../{RUNS.name}/{full.relative_to(RUNS)}",
            "lines": ", ".join(f"{a}-{b}" if a != b else str(a) for a, b in spans),
            "sed": sed,
        })
    (LANE / "notes" / "excerpts.json").write_text(json.dumps(table, indent=1))

    for name, n in sorted(counts.items()):
        if n:
            print(f"{n:5d}  {name}")
    print(f"{len(written)} files written")
    for path in written:
        print(path.relative_to(LANE / "tracker"))


if __name__ == "__main__":
    main()
