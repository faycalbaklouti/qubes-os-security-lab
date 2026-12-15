#!/usr/bin/env python3
"""Lane dir on aws: place the final report files, check that every path the summary
names exists, and write STATUS last."""
import json
import pathlib
import re
import subprocess
import sys

LANE = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM")
V = "proof/advisory-20-remotevm-dispvm-live-verdicts"
M = "proof/QubesOS__qubes-core-qrexec__remotevm-transport-target"

verdicts = (LANE / V / "README.md").read_text()
for sub in ("logs/", "patches/", "screenshots/", "setup/"):
    verdicts = verdicts.replace(f"]({sub}", f"]({V}/{sub}").replace(f"`{sub}", f"`{V}/{sub}")
verdicts = verdicts.replace("](../QubesOS__qubes-core-qrexec__remotevm-transport-target/README.md)", f"]({M}/README.md)")
verdicts = verdicts.replace("](../../advisories/", "](/srv/qubes-lab/tracker/advisories/")
(LANE / "verdicts.md").write_text(verdicts)
(LANE / "findings.json").write_text((LANE / "out/findings.json").read_text())
json.loads((LANE / "findings.json").read_text())
summary = (LANE / "out/SUMMARY.md").read_text()
(LANE / "SUMMARY.md").write_text(summary)

missing = []
for doc in ("SUMMARY.md", "verdicts.md"):
    text = (LANE / doc).read_text()
    for target in re.findall(r"\]\(([^)#]+)\)", text):
        if target.startswith("http"):
            continue
        p = pathlib.Path(target) if target.startswith("/") else LANE / target
        if not p.exists():
            missing.append(f"{doc}: {target}")
    for target in re.findall(r"`((?:proof|planned|patches|tracker-proposed|logs|raw|scripts|src)/[^`*<> ]+)`", text):
        if not (LANE / target).exists():
            missing.append(f"{doc}: {target}")
base = LANE / M / "logs"
for rel in ("three-arm-sequence/1-official-regression-test.txt", "three-arm-sequence/2-fixed-regression-test.txt",
            "three-arm-sequence/3-official-again-regression-test.txt", "arm1-stock/arm1-stock-G1-filecopy-named-remotevm.txt",
            "arm1-stock/arm1-stock-G2-filecopy-default-target.txt", "arm1-stock/arm1-stock-G3-filecopy-two-systems.txt",
            "arm1-stock/arm1-stock-G3-filecopy-two-systems.b.txt", "arm1-stock/remotevm-cases.txt", "arm1-stock/two-systems-cases.txt",
            "limits-official/limits.txt", "arm1b-stock-rebuild/regression-test.txt", "rerun-kit-on-second-system/2-fixed.txt",
            "arm1-stock/must-keep-working.txt", "arm2-fixed/must-keep-working.txt", "unit/fedora41.log", "environment/versions-calling-system.txt"):
    if not (base / rel).exists():
        missing.append(f"proof log: {rel}")
for rel in ("logs/remotevm-cases-official.txt", "logs/part-b-impact.txt", "logs/part-b-updatevm.txt", "logs/dom0-qrexec-log-for-relay.tail.txt",
            "logs/dispvm-token-cases.txt", "logs/ask-offers-denied-dispvm-template.txt", "logs/ask-offers-denied-dom0.txt",
            "screenshots/ask-offers-denied-dispvm-template.png", "screenshots/ask-offers-denied-dom0.png"):
    if not (LANE / V / rel).exists():
        missing.append(f"verdict file: {rel}")
if missing:
    sys.exit("MISSING:\n  " + "\n  ".join(missing))

repo = LANE / "src/qubes-core-qrexec"
print(subprocess.run(["git", "-C", str(repo), "bundle", "verify", str(LANE / "patches/remotevm-transport-target-main.bundle")],
                     capture_output=True, text=True).stderr.strip().splitlines()[-1])
print(subprocess.run(["git", "-C", str(repo), "status", "--short", "--branch"], capture_output=True, text=True).stdout.strip())
man = json.loads(pathlib.Path("/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/ADV20-REMOTEVM-10914-pr.json").read_text())
for p in man["planned"]:
    assert pathlib.Path(p).exists(), p
print("manifest planned files exist:", len(man["planned"]))
with open(LANE / "logs/lane.log", "a") as fh:
    fh.write("lane ADV20-REMOTEVM finished " + subprocess.run(["date", "-u", "+%FT%TZ"], capture_output=True, text=True).stdout)
(LANE / "STATUS").write_text("done\n")
print("STATUS:", (LANE / "STATUS").read_text().strip())
