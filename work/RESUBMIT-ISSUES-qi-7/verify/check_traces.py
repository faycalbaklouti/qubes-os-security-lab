#!/usr/bin/env python3
import re
import sys
from pathlib import Path

LANE = Path(__file__).resolve().parent.parent
RAW = LANE / "verify" / "raw"
ESCAPE = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]|\x1b\([A-Za-z0-9]|\r")

SOURCES = {
    11399: (["11399/run.log"], [("e2e-l3-s256s", "work")]),
    11400: (
        ["11400/arm-main.txt", "11400/restore-main-fix.txt", "11400/restore-check.txt"],
        [
            ("e2e-fw44-a-1", "src-1"),
            ("e2e-fw44-c", "src-clone"),
            ("e2e-fw44-b", "test-vm"),
            ("e2e-fw44-a", "src"),
            ("/root/e2e/fw44/", ""),
        ],
    ),
    11401: (["../../scratch-11401/steps-dom0.log", "../../scratch-11401/steps2-dom0.log", "../../verify/raw/11401/run-c545.log"], []),
    11402: (["../../run-11402/run-11402.raw.log"], [("e2e-qi7-bk", "test-qube"), ("/root/e2e/qi7-11402", "/root/t")]),
    11403: (["11403/pt-shipped.log"], []),
    11404: (["11404/baremetal-install-keys.log", "11404/live-e2e-qubes-release.log"], []),
    11405: (["11405/t5-filesender-before-after.log"], []),
    11406: (
        ["11406/1-before-stock-oemdrv-serial.log", "11406/2-control-stock-notoem-serial.log"],
        [("EXP-U9-OEMDRV-", "OEMDRV-")],
    ),
}


def source_lines(issue):
    files, renames = SOURCES[issue]
    lines = set()
    for name in files:
        text = (RAW / name).read_text(errors="replace")
        for raw_line in text.split("\n"):
            for piece in ESCAPE.split(raw_line):
                for old, new in renames:
                    piece = piece.replace(old, new)
                lines.add(piece.rstrip())
    return lines


def code_blocks(body):
    blocks, current, heading = [], None, ""
    for line in body.split("\n"):
        if line.startswith("### ") or line.startswith("<details>"):
            heading = line[:60]
        if line.startswith("```"):
            if current is None:
                current = []
            else:
                blocks.append((heading, current))
                current = None
        elif current is not None:
            current.append(line)
    return blocks


def main():
    issues = [int(a) for a in sys.argv[1:]] or sorted(SOURCES)
    for issue in issues:
        body = (LANE / f"ISSUE-qubes-issues-{issue}" / "body.md").read_text()
        known = source_lines(issue)
        print(f"== {issue}: {len(known)} source lines")
        for heading, block in code_blocks(body):
            missing = [line for line in block if line.rstrip() and line.rstrip() not in known]
            print(f"   [{heading}] {len(block)} lines, {len(missing)} not in the sources")
            for line in missing:
                print(f"      ? {line[:150]}")


if __name__ == "__main__":
    main()
