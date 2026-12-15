#!/usr/bin/python3
import pathlib
import re
import shutil
import sys

lab = pathlib.Path(sys.argv[1])
scripts = pathlib.Path(sys.argv[2])
dest = pathlib.Path(sys.argv[3])

SCRUB = [
    ("e2e-exp-u59-ver-gwt", "gateway-template"),
    ("e2e-exp-u59-ver-gw", "gateway"),
    ("e2e-exp-u59-ver-ws", "workstation"),
    ("e2e-exp-u59-ver-up", "uplink"),
    ("exp-u59-ver-run", "test-run"),
    ("exp-u59-ver-wa", "test-workaround"),
    ("/root/e2e/exp-u59-ver", "/root/test"),
    ("/root/e2e/SWAP.log", "/root/test/changes.log"),
    ("ZERO_EXP_U59_VER_QUBES", "ZERO_TEST_QUBES"),
    ("exp-u59-ver", "test"),
    ("aws4-lab-dom0", "dom0"),
    ("EXP-U59-ver", "test"),
    ("EXP-U59", "audit"),
    ("u59v", "test"),
]
LEFTOVER = re.compile(r"e2e[-/]|exp-u59|u59|aws[0-9]|EXP-U|/srv/|perf[23]bm|qubes-lab", re.IGNORECASE)


def scrub(text):
    for old, new in SCRUB:
        text = text.replace(old, new)
    return text


TEXT = {
    "arms-table.md": "results-table.md",
    "other-in-relay-check.txt": "other-destinations-tor-relay-check.txt",
    "A0-mechanism.txt": "unit-graph-and-versions-normal-boot.txt",
    "full-pcap-sha256.txt": "full-capture-sha256.txt",
    "run.log": "run.log",
    "setup-meta.txt": "setup.txt",
    "C-template-upgrade.txt": "template-package-upgrade.txt",
    "B-template-dropin.txt": "template-dropin.txt",
}
logs = dest / "logs"
logs.mkdir(parents=True, exist_ok=True)
for src, name in TEXT.items():
    p = lab / src
    if p.exists():
        (logs / name).write_text(scrub(p.read_text()))
for p in sorted(lab.glob("[ABC][0-9]*.json")):
    (logs / p.name).write_text(scrub(p.read_text()))
for p in sorted((lab / "filtered").glob("*-gateway-side-non-tor.txt")):
    (logs / p.name).write_text(scrub(p.read_text()))
for p in sorted((lab / "filtered").glob("*-gateway-non-tor.pcap")):
    shutil.copyfile(p, logs / p.name)

out_scripts = dest / "scripts"
out_scripts.mkdir(parents=True, exist_ok=True)
for name in ["setup.sh", "run.py", "wa.py", "gw-nft-wrapper.sh", "gw_local_probe.py", "ws_probe.py", "post.py", "cleanup.sh"]:
    (out_scripts / name).write_text(scrub((scripts / name).read_text()))

bad = []
for f in sorted(dest.rglob("*")):
    if f.is_file() and f.suffix != ".pcap":
        for n, line in enumerate(f.read_text().splitlines(), 1):
            if LEFTOVER.search(line):
                bad.append(f"{f.relative_to(dest)}:{n}: {line[:160]}")
print("\n".join(bad) if bad else "SCRUB_CLEAN")
for f in sorted(dest.rglob("*")):
    if f.is_file():
        print(f.stat().st_size, f.relative_to(dest))
