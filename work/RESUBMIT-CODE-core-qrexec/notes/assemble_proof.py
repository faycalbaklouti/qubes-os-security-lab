#!/usr/bin/env python3
import pathlib
import re
import shutil
import sys

LANE = pathlib.Path("/srv/lanes/RESUBMIT-CODE-core-qrexec")
OUT = LANE / "proof" / "QubesOS__qubes-core-qrexec__263"
RUN = LANE / "e2e" / "run2"
RUN1 = LANE / "e2e" / "run1"
BUILD = LANE / "build"
ARMS = ("1-official", "2-patched", "3-official-again")

RULES = [
    (re.compile(r"/root/e2e/RESUBMIT-CODE-core-qrexec/logs/([0-9a-z-]+)/(G\d[A-Za-z0-9-]*\.png)"), r"screenshots/\1-\2"),
    (re.compile(r"/root/e2e/RESUBMIT-CODE-core-qrexec/kit/"), "kit/"),
    (re.compile(r"/root/e2e/RESUBMIT-CODE-core-qrexec"), "/root/rvtest"),
    (re.compile(r"/root/e2e/(LOCK(?:\.display)?|SWAP\.log)"), r"/root/\1"),
    (re.compile(r"RESUBMIT-CODE-core-qrexec "), ""),
    (re.compile(r"host perf3bm "), ""),
    (re.compile(r"boot_id [0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12} "), ""),
    (re.compile(r"e2e_pr263\.WhoAmI"), "rvtest.WhoAmI"),
    (re.compile(r"e2e-pr263"), "rvtest"),
    (re.compile(r"/srv/lanes/RESUBMIT-CODE-core-qrexec/build/"), ""),
    (re.compile(r"another lane keeps"), "other work on this machine keeps"),
    (re.compile(r"\bARM(_DONE)?\b"), r"RUN\1"),
    (re.compile(r"\barm(s?)\b"), r"run\1"),
    (re.compile(r"\barm([123])"), r"run\1"),
]
FORBIDDEN = re.compile(
    r"perf[23]bm|RESUBMIT|e2e-pr263|e2e_pr263|e2e-rcdoc|exp-u\d+|/srv/lanes|/srv/qubes-lab|/root/e2e|\baws[234]?\b|"
    r"adv20|a20-|council|\blane\b|\barms?\b|\barm[123]|three-arm|"
    r"\b(?!127\.0\.0\.1\b)(?!0\.0\.0\.0\b)(?:\d{1,3}\.){3}\d{1,3}\b",
    re.I,
)
README_MAY_SAY = re.compile(r"e2e-pr263")

UNIT = {
    "logs/f41-main.log": "logs/unit/fedora41-main.txt",
    "logs/f41-fixed.log": "logs/unit/fedora41-commit.txt",
    "logs/f41-main-fuzz.log": "logs/unit/fedora41-main-fuzz.txt",
    "out-f41/run-tests-main.log": "logs/unit/fedora41-run-tests-main.log",
    "out-f41/run-tests-fixed.log": "logs/unit/fedora41-run-tests-commit.log",
    "out-f41/fuzz-test-fixed.log": "logs/unit/fedora41-fuzz-commit.log",
    "logs/ci.log": "logs/unit/ci-image.txt",
    "out-ci/new-tests-arm1-baseline.log": "logs/unit/ci-image-new-tests-1-main-plus-tests.log",
    "out-ci/new-tests-arm2-fixed.log": "logs/unit/ci-image-new-tests-2-commit.log",
    "out-ci/new-tests-arm3-reverted.log": "logs/unit/ci-image-new-tests-3-reverted.log",
    "out-ci/run-tests-main.log": "logs/unit/ci-image-run-tests-main.log",
    "out-ci/run-tests-fixed.log": "logs/unit/ci-image-run-tests-commit.log",
    "out-ci/run-tests-main.failed": "logs/unit/ci-image-run-tests-main.failed.txt",
    "out-ci/run-tests-fixed.failed": "logs/unit/ci-image-run-tests-commit.failed.txt",
    "logs/ci-run-with-flake.log": "logs/unit/ci-image-earlier-run.txt",
    "out-ci/run-tests-fixed-run-with-flake.log": "logs/unit/ci-image-earlier-run-run-tests-commit.log",
    "logs/flaky.log": "logs/unit/ci-image-socket-test-30-runs.txt",
    "logs/variant-raw-target.txt": "logs/unit/control-raw-target-line.txt",
    "logs/lint-main.log": "logs/unit/lint-main.txt",
    "logs/lint-fixed.log": "logs/unit/lint-commit.txt",
    "logs/r43-unit-arms.txt": "logs/unit/4.3.15-new-tests-three-runs.txt",
    "logs/cherry-pick-r43.log": "logs/unit/cherry-pick-onto-release4.3.txt",
    "logs/rpm-patched.log": "logs/rpm-build/build.txt",
    "rpms/patched/SHA256SUMS": "logs/rpm-build/SHA256SUMS-patched",
    "logs/repo-check.txt": "logs/rpm-build/repo-check.txt",
}
CONTAINER_KIT = (
    "inner-f41.sh",
    "inner-ci.sh",
    "inner-lint.sh",
    "inner-rpm.sh",
    "inner-flaky.sh",
    "inner-variant.sh",
    "repo-check.sh",
)
SCREENSHOTS = (
    ("2-patched", "G1-filecopy-named-remotevm"),
    ("2-patched", "G2-filecopy-default-target"),
    ("2-patched", "G4-local-ask"),
    ("3-official-again", "G1-filecopy-named-remotevm"),
)
TRACES = (
    (
        "Test layout and policy",
        ("logs/live/setup.txt", "kit/policy.in"),
    ),
    (
        "Before: official qubes-core-qrexec 4.3.15-1.fc41",
        (
            "logs/live/1-official/regression-test.txt",
            "logs/live/1-official/G1-filecopy-named-remotevm.txt",
            "logs/live/1-official/G2-filecopy-default-target.txt",
            "logs/live/1-official/uuid-target.txt",
        ),
    ),
    (
        "After: 4.3.15-1 built with this change",
        (
            "logs/live/2-patched/install.txt",
            "logs/live/2-patched/regression-test.txt",
            "logs/live/2-patched/G1-filecopy-named-remotevm.txt",
            "logs/live/2-patched/G2-filecopy-default-target.txt",
            "logs/live/2-patched/uuid-target.txt",
        ),
    ),
    (
        "Official packages installed again",
        (
            "logs/live/3-official-again/install.txt",
            "logs/live/3-official-again/regression-test.txt",
            "logs/live/3-official-again/G1-filecopy-named-remotevm.txt",
            "logs/live/3-official-again/uuid-target.txt",
        ),
    ),
    (
        "Must keep working, with this change (same result lines on the official packages)",
        (
            "logs/live/2-patched/must-keep-working.txt",
            "logs/live/2-patched/G4-local-ask.txt",
        ),
    ),
    (
        "Unit tests and lint",
        (
            "logs/unit/ci-image.txt",
            "logs/unit/fedora41-main.txt",
            "logs/unit/fedora41-commit.txt",
            "logs/unit/lint-main.txt",
            "logs/unit/lint-commit.txt",
        ),
    ),
)


def mapped(text):
    for pattern, replacement in RULES:
        text = pattern.sub(replacement, text)
    return text


def put(src, dest, transform=True):
    dest = OUT / dest
    dest.parent.mkdir(parents=True, exist_ok=True)
    if transform:
        dest.write_text(mapped(pathlib.Path(src).read_text(errors="replace")))
    else:
        shutil.copyfile(src, dest)


def traces():
    parts = [
        "Full traces of the runs, one block per run, ready to fold under a pull request description.",
        "Every block is the unchanged content of the files named in it, from this folder.",
        "",
    ]
    for title, files in TRACES:
        parts.append(f"<details><summary>{title}</summary>")
        parts.append("")
        for name in files:
            body = (OUT / name).read_text(errors="replace").rstrip("\n")
            if "```" in body:
                raise SystemExit(f"{name} contains a code fence")
            parts.append(f"`{name}`")
            parts.append("")
            parts.append("```")
            parts.append(body)
            parts.append("```")
            parts.append("")
        parts.append("</details>")
        parts.append("")
    (OUT / "traces.md").write_text("\n".join(parts))


def main():
    if OUT.exists():
        shutil.rmtree(OUT)
    for arm in ARMS:
        for src in sorted((RUN / arm).glob("*.txt")):
            if src.name == "progress.txt":
                continue
            put(src, f"logs/live/{arm}/{src.name}")
    put(RUN / "setup.txt", "logs/live/setup.txt")
    put(RUN / "run-all.txt", "logs/live/sequence.txt")
    put(LANE / "e2e" / "cleanup.txt", "logs/live/cleanup.txt")
    for arm in ARMS:
        for name in ("regression-test.txt", "uuid-target.txt", "install.txt"):
            src = RUN1 / arm / name
            if src.exists():
                put(src, f"logs/live-first-sequence/{arm}/{name}")
    for arm, name in SCREENSHOTS:
        put(RUN / arm / f"{name}.png", f"screenshots/{arm}-{name}.png", transform=False)
    for src, dest in UNIT.items():
        put(BUILD / src, dest)
    for src in sorted((LANE / "PR-263" / "patches").glob("*.patch")):
        put(src, f"patches/{src.name}", transform=False)
    for src in sorted((LANE / "e2e" / "kit").iterdir()):
        if src.name in ("abort-arm.sh", "close-orphan-prompt.sh"):
            continue
        put(src, f"kit/{'run.sh' if src.name == 'arm.sh' else src.name}")
    put(BUILD / "r43-arms.sh", "kit/containers/r43-runs.sh")
    for name in CONTAINER_KIT:
        put(BUILD / name, f"kit/containers/{name}")
    for name in ("Containerfile.f41", "Containerfile.ci", "Containerfile.lint"):
        put(BUILD / "ctx" / name, f"kit/containers/{name}")
    put(BUILD / "rpmctx" / "Containerfile.rpm", "kit/containers/Containerfile.rpm")
    traces()
    readme = LANE / "notes" / "proof-README.md"
    if readme.exists():
        put(readme, "README.md", transform=False)
    bad = 0
    for path in sorted(OUT.rglob("*")):
        if path.is_file() and path.suffix != ".png":
            for number, line in enumerate(path.read_text(errors="replace").splitlines(), 1):
                hit = FORBIDDEN.search(line)
                if hit and path.name == "README.md" and README_MAY_SAY.fullmatch(hit.group(0)):
                    continue
                if hit:
                    bad += 1
                    print(f"LEAK {path.relative_to(OUT)}:{number}: [{hit.group(0)}] {line.strip()[:150]}")
    print(f"files: {sum(1 for p in OUT.rglob('*') if p.is_file())}, leak lines: {bad}")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
