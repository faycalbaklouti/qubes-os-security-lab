#!/usr/bin/env python3
"""Stage issue evidence logs into the TR-issues tracker clone (proofs/<folder>/), scrubbing lab names.

Usage (on AWS): python3 stage.py stage_manifest.json /srv/qubes-lab/runs/completion-20261212/TR-issues/trk
"""
import json
import os
import re
import subprocess
import sys

SUBS = [
    (re.compile(r"\bperf2bm\b"), "bare-metal host"),
    (re.compile(r"\be2e1-dom0\b"), "second nested-lab dom0"),
    (re.compile(r"\bdom0-raw\b"), "nested-lab dom0"),
    (re.compile(r"\bdisp4869\b"), "local qube"),
    (re.compile(r"\b(?:172\.31\.\d{1,3}\.\d{1,3}|44\.255\.58\.149|162\.19\.99\.30"
                r"|16\.148\.201\.169|63\.180\.9\.182)\b"), "<lab-host-ip>"),
    (re.compile(r"\bip-172-(?:1[6-9]|2\d|3[01])-\d+-\d+\b"), "<lab-host>"),
    (re.compile(r"\bi-0[0-9a-f]{8,17}\b"), "<instance>"),
]
MAX_FILE = 2 * 1024 * 1024


def main():
    man = json.load(open(sys.argv[1]))
    trk = sys.argv[2]
    base = man["base"]
    for folder, spec in man["folders"].items():
        dest = os.path.join(trk, "proofs", folder)
        os.makedirs(dest, exist_ok=True)
        rows = []
        for rel in spec["files"]:
            src = rel if rel.startswith("/") else os.path.join(base, rel)
            data = open(src, "rb").read()
            if len(data) > MAX_FILE:
                sys.exit(f"too large: {src}")
            text = data.decode("utf-8", "replace")
            n = 0
            for rx, rep in SUBS:
                text, k = rx.subn(rep, text)
                n += k
            name = os.path.basename(src)
            lane = rel.split("/", 1)[0]
            if os.path.exists(os.path.join(dest, name)) and name not in [r[0] for r in rows]:
                pass
            with open(os.path.join(dest, name), "w", encoding="utf-8") as fh:
                fh.write(text)
            rows.append((name, len(text.encode()), n))
            print(f"{folder}/{name} {len(text)} chars, {n} scrubbed")
        readme = [f"# {spec['title']}", "", spec["tier"], "",
                  "The files are copied verbatim from the test run's working directory "
                  "(only lab host names, addresses and instance IDs would be replaced; "
                  "paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).", "",
                  "| File | Bytes |", "|---|---|"]
        readme += [f"| [`{n}`]({n}) | {b} |" for n, b, _ in rows]
        open(os.path.join(dest, "README.md"), "w").write("\n".join(readme) + "\n")
    r = subprocess.run(["git", "-C", trk, "status", "--short", "--ignored", "proofs"], capture_output=True, text=True)
    ign = [l for l in r.stdout.splitlines() if l.startswith("!! ")]
    if ign:
        print("IGNORED by git:\n" + "\n".join(ign))


if __name__ == "__main__":
    main()
