#!/usr/bin/env python3
"""Copy a lane's proof folder into the public tracker under proofs/<dest_name>/.

Scrubs lab-internal host names, addresses and instance IDs from text files, skips
files that are too large or are disk/ISO images, and prints what it did. It does not
commit; run gate_push.py afterwards.

Usage: publish_proof.py <src_dir> <dest_name> [--dry-run] [--exclude=<glob>]...
"""
import fnmatch
import os
import re
import sys

TRK = "/srv/qubes-lab/tracker"
SUBS = [
    (re.compile(r"\bperf2bm\b"), "bare-metal host"),
    (re.compile(r"\bperf3bm\b"), "bare-metal host 2"),
    (re.compile(r"\b(?:e2e1-lab[23]-dom0|aws[34]-lab-dom0)\b"), "nested-lab dom0"),
    (re.compile(r"\b(?:e2e1|aws[234]|qubes-lab-aws\d+)\b"), "lab host"),
    (re.compile(r"\bns\d+\.ip-[\d-]+\.eu\b"), "<bm-host>"),
    (re.compile(r"\bns3206115\b|\bns3038728\b|\bns3102730\b"), "<bm-host>"),
    (re.compile(r"\be2e1-dom0\b"), "second nested-lab dom0"),
    (re.compile(r"\bdom0-raw\b"), "nested-lab dom0"),
    (re.compile(r"\bdisp4869\b"), "local qube"),
    (re.compile(r"\b(?:172\.31\.\d{1,3}\.\d{1,3}|44\.255\.58\.149|162\.19\.99\.30"
                r"|16\.148\.201\.169|63\.180\.9\.182)\b"), "<lab-host-ip>"),
    (re.compile(r"\bip-172-(?:1[6-9]|2\d|3[01])-\d+-\d+\b"), "<lab-host>"),
    (re.compile(r"\bi-0[0-9a-f]{8,17}\b"), "<instance>"),
    (re.compile(r"systemd\.machine_id=[0-9a-f]{32}"), "systemd.machine_id=<machine-id>"),
]
_EXTRA = "/srv/qubes-lab/runs/completion-20261212/.extra-scrub-ips"
if os.path.isfile(_EXTRA):
    _ips = [l.strip() for l in open(_EXTRA) if l.strip()]
    if _ips:
        SUBS.append((re.compile(r"\b(?:" + "|".join(re.escape(i) for i in _ips) + r")\b"), "<lab-host-ip>"))
SKIP_EXT = (".qcow2", ".img", ".iso", ".raw", ".vmdk", ".vhd", ".xz", ".zst", ".rpm", ".deb",
            ".o", ".ko", ".a", ".so")
MAX_FILE = 8 * 1024 * 1024
MAX_TOTAL = 60 * 1024 * 1024


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    dry = "--dry-run" in sys.argv
    excludes = [a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--exclude=")]
    if len(args) != 2:
        sys.exit(__doc__)
    src, name = os.path.abspath(args[0]), args[1]
    if not re.fullmatch(r"[A-Za-z0-9_.+-]+", name):
        sys.exit(f"bad dest name {name!r}")
    dest = os.path.join(TRK, "proofs", name)
    # Copy over, never delete: another lane's files in a folder of the same name stay (16 Dec: a two-file issue proof
    # replaced the 25 run logs and screenshots of QubesOS__qubes-core-agent-windows__21).
    total = 0
    skipped, scrubbed = [], []
    for root, dirs, files in os.walk(src):
        skip_d = (".git", "__pycache__", "linux") if "/proof-for-publish/" in src else (".git", "__pycache__", "build", "linux")
        dirs[:] = sorted(d for d in dirs if d not in skip_d)
        for fn in sorted(files):
            sp = os.path.join(root, fn)
            rel = os.path.relpath(sp, src)
            if any(fnmatch.fnmatch(rel, pat) for pat in excludes):
                skipped.append((rel, "excluded"))
                continue
            if os.path.islink(sp):
                skipped.append((rel, "symlink"))
                continue
            size = os.path.getsize(sp)
            if fn.endswith(SKIP_EXT) or "vmlinu" in fn or size > MAX_FILE:
                skipped.append((rel, f"{size} bytes"))
                continue
            total += size
            if total > MAX_TOTAL:
                sys.exit(f"proof folder is larger than {MAX_TOTAL} bytes; trim it first")
            data = open(sp, "rb").read()
            try:
                text = data.decode("utf-8")
            except UnicodeDecodeError:
                text = None
            n = 0
            if text is not None:
                for rx, rep in SUBS:
                    text, k = rx.subn(rep, text)
                    n += k
                data = text.encode("utf-8")
            if n:
                scrubbed.append((rel, n))
            if not dry:
                dp = os.path.join(dest, rel)
                os.makedirs(os.path.dirname(dp), exist_ok=True)
                with open(dp, "wb") as fh:
                    fh.write(data)
    print(f"{'would copy' if dry else 'copied'} {src} -> proofs/{name} ({total} bytes)")
    if not dry:
        import subprocess
        r = subprocess.run(["git", "-C", TRK, "status", "--short", "--ignored", os.path.join("proofs", name)],
                           capture_output=True, text=True)
        ignored = [l[3:] for l in r.stdout.splitlines() if l.startswith("!! ")]
        if ignored:
            print("  WARNING: git ignores these files; fix .gitignore before committing:")
            for f in ignored:
                print("    " + f)
    for rel, n in scrubbed:
        print(f"  scrubbed {n:3d} in {rel}")
    for rel, why in skipped:
        print(f"  skipped {rel} ({why})")


if __name__ == "__main__":
    main()
