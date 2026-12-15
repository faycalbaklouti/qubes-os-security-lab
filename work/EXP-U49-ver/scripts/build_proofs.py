import pathlib
import re
import shutil

W = pathlib.Path("/srv/lanes/EXP-U49-ver/work")
OUT = W / "out" / "proof-for-publish"

MAP = [
    ("nested-lab-u49v-on-aws3", "nested-lab"),
    ("e2e-u49v-att1", "untrusted-label"),
    ("e2e-u49v-att2", "untrusted-zfs"),
    ("e2e-u49v-lvm", "untrusted-lvm"),
    ("e2e-u49v-d", "standin-d"),
    ("u49v-d", "standin-d"),
    ("U49V-QUBE-WRITTEN", "QUBE-WRITTEN"),
    ("U49V-QUBE-WRITTE", "QUBE-WRITTE"),
    ("U49V-PROOF", "PROOF"),
    ("U49VEXTDISK", "EXTDISK"),
    ("U49VZDISK", "ZDISK"),
    ("u49vguest", "guestpool"),
    ("u49vlvm", "lvmpool"),
    ("exp-u49-ver", "test"),
    ("u49v-", "test-"),
    ("u49v", "test"),
]

FOLDERS = {
    "QubesOS__qubes-issues__zpool-import-qube-volumes": {
        "readme": W / "out" / "proof-f02" / "README.md",
        "logs": ["10-issue-repro.log", "08-f02-import.log", "08b-f02-lvm.log", "09a-byid.log",
                 "05-plant.log", "04-setup.log", "07-after-boot-2.log", "07-after-boot-3-twopool.log",
                 "07-after-boot-4-throttled.log", "10-issue-repro-try1-vif-failure.log",
                 "10-issue-repro-try2-confounded-label-path.log", "10-issue-repro-try3-file-vdev.log"],
        "scripts": ["10-issue-repro.sh", "08-f02-import.sh", "08b-f02-lvm.sh", "09a-byid.sh",
                    "05-plant.sh", "04-setup.sh", "07-after-boot.sh"],
    },
    "QubesOS__qubes-core-admin-linux__zvol-helper-fail-open": {
        "readme": W / "out" / "proof-f01" / "README.md",
        "logs": ["04-setup.log", "09-f01-cycle-stock-1.log", "15-cycle-journal.log", "07-after-boot-2.log",
                 "07-after-boot-3-twopool.log", "07-after-boot-4-throttled.log", "11-twopool-prep.log",
                 "13-throttle.log", "14-f01-injected.log", "05-plant.log"],
        "scripts": ["04-setup.sh", "05-plant.sh", "09-f01-cycle.sh", "obs-f01.sh", "07-after-boot.sh",
                    "11-twopool-prep.sh", "14-f01-injected.sh", "15-cycle-journal.sh"],
    },
}


def scrub(text):
    for old, new in MAP:
        text = text.replace(old, new)
    return text


bad = re.compile(r"u49|U49|aws[0-9]?\b|e2e1|ip-172|\b(?:\d{1,3}\.){3}\d{1,3}\b|qubes-lab|EXP-U")
for name, spec in FOLDERS.items():
    dst = OUT / name
    if dst.exists():
        shutil.rmtree(dst)
    (dst / "logs").mkdir(parents=True)
    (dst / "scripts").mkdir()
    (dst / "README.md").write_text(scrub(spec["readme"].read_text()))
    for f in spec["logs"]:
        (dst / "logs" / f).write_text(scrub((W / "logs" / f).read_text(errors="replace")))
    for f in spec["scripts"]:
        (dst / "scripts" / f).write_text(scrub((W / "d0" / f).read_text()))
    hits = []
    for p in sorted(dst.rglob("*")):
        if p.is_file():
            for n, line in enumerate(p.read_text(errors="replace").splitlines(), 1):
                if bad.search(line):
                    hits.append(f"{p.relative_to(OUT)}:{n}: {line[:140]}")
    print(name, "files:", sum(1 for p in dst.rglob('*') if p.is_file()), "scan hits:", len(hits))
    for h in hits[:20]:
        print("  ", h)
