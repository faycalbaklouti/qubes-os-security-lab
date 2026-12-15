#!/usr/bin/env python3
import re
import sys
from pathlib import Path

LANE = Path(__file__).resolve().parent.parent
OUTPUTS = ["v1-code.out", "v4-pins.out", "v6-release.out", "v3-traces.out"]
SHARED_HEADERS = ("tags and their commits",)
MARK = "################ "
FIX_PRS = {
    11399: ["QubesOS/qubes-core-qrexec#256"],
    11400: ["QubesOS/qubes-core-admin#1019"],
    11401: ["QubesOS/qubes-core-admin-client#545"],
    11402: ["QubesOS/qubes-core-admin-client#545"],
    11404: ["QubesOS/qubes-anaconda#42", "QubesOS/qubes-qubes-release#38"],
    11406: ["QubesOS/qubes-anaconda#43"],
}


def sections(text):
    head, parts, title, lines = [], [], None, []
    for line in text.split("\n"):
        if line.startswith(MARK):
            if title is None:
                head = lines
            else:
                parts.append((title, lines))
            title, lines = line[len(MARK):], []
        else:
            lines.append(line)
    if title is None:
        return lines, []
    parts.append((title, lines))
    return head, parts


def attribution_rows(lines, issue):
    wanted = {f"== QubesOS/qubes-issues#{issue}"} | {f"== {pr}" for pr in FIX_PRS.get(issue, [])}
    keep, on = [], False
    for line in lines:
        if line.startswith("== "):
            on = line.strip() in wanted
        if on or line.startswith("generated:"):
            keep.append(line)
    return keep


def build(issue):
    out = [f"Evidence for qubes-issues#{issue}, cut from the read-only checks run on the lab host (files in verify/).", ""]
    for name in OUTPUTS:
        head, parts = sections((LANE / "verify" / name).read_text(errors="replace"))
        picked = []
        for title, lines in parts:
            numbers = set(re.findall(r"\b113\d\d|\b114\d\d", title))
            if str(issue) in numbers or any(title.startswith(s) for s in SHARED_HEADERS):
                picked.append((title, lines))
            elif title.startswith("attribution"):
                picked.append((title, attribution_rows(lines, issue)))
            elif name == "v6-release.out" and issue == 11404:
                picked.append((title, lines))
        if name == "v6-release.out" and issue == 11404 and not parts:
            picked.append(("qubes-release: how the package imports its keys", head[1:]))
        if not picked:
            continue
        out.append(f"======== {name} ({' '.join(head[:1]).strip()})")
        for title, lines in picked:
            out.append(MARK + title)
            out.extend(lines)
        out.append("")
    check = (LANE / "verify" / "trace-check.txt").read_text().split("\n")
    block, on = [], False
    for line in check:
        if line.startswith("== "):
            on = line.startswith(f"== {issue}:")
        if on:
            block.append(line)
    out.append("======== trace-check.txt (each line of the code blocks of body.md looked up in the published raw logs; lines marked ? are commands, cut marks or labels, not log lines)")
    out.extend(block)
    return "\n".join(out) + "\n"


def main():
    for arg in sys.argv[1:]:
        issue = int(arg)
        target = LANE / f"ISSUE-qubes-issues-{issue}" / "EVIDENCE.txt"
        target.write_text(build(issue))
        print(target, target.stat().st_size)


if __name__ == "__main__":
    main()
