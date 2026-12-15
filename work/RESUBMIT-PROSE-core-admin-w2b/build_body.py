#!/usr/bin/env python3
"""Build PR-<n>/body.md; CODE_LANE_ROOT and PROSE_LANE_ROOT map lab-host fold paths to local copies.

Folds are verbatim except the edits listed in folds.json and removed ANSI colour codes.
"""
import json
import os
import pathlib
import re
import sys

ROOTS = {
    "/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-admin-w2b": "CODE_LANE_ROOT",
    "/srv/qubes-lab/runs/completion-20261212/RESUBMIT-PROSE-core-admin-w2b": "PROSE_LANE_ROOT",
}
ANSI = re.compile(r"\x1b\[[0-9;]*m")
BLOCK = re.compile(r"<details><summary>(.*?)</summary>\n\n```text\n(.*?)\n```\n\n</details>", re.S)


def local(path):
    for lab, var in ROOTS.items():
        root = os.environ.get(var)
        if root and path.startswith(lab + "/"):
            return root + path[len(lab):]
    return path


def traces_block(path, title, nth=1):
    found = [m.group(2) for m in BLOCK.finditer(pathlib.Path(local(path)).read_text()) if m.group(1) == title]
    return found[nth - 1]


def code(text):
    if "```" in text:
        sys.exit("fence inside a fold source")
    return "```text\n" + text.rstrip("\n") + "\n```"


def part_text(part):
    if "traces" in part:
        body = traces_block(part["traces"], part["block"], part.get("nth", 1))
    else:
        body = pathlib.Path(local(part["file"])).read_text()
    if part.get("cut_from"):
        body = body[: body.index(part["cut_from"])]
    for old, new in part.get("replace", []):
        if old not in body:
            sys.exit("replace source not found: " + old)
        body = body.replace(old, new)
    return code(ANSI.sub("", body))


def main(prdir):
    prdir = pathlib.Path(prdir)
    spec = json.loads((prdir / "src/folds.json").read_text())
    pieces = [(prdir / "src/visible.md").read_text().rstrip("\n")]
    for fold in spec["folds"]:
        lines = ["<details><summary>" + fold["summary"] + "</summary>", ""]
        for part in fold["parts"]:
            lines += [part["text"] if "text" in part else part_text(part), ""]
        lines.append("</details>")
        pieces.append("\n".join(lines))
    pieces.append((prdir / "src/trailer.md").read_text().rstrip("\n"))
    body = "\n\n".join(pieces) + "\n"
    (prdir / "body.md").write_text(body)
    print(f"{prdir}/body.md: {len(body)} characters, {len(spec['folds'])} folds")


if __name__ == "__main__":
    for arg in sys.argv[1:]:
        main(arg)
