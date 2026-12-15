#!/usr/bin/env python3
import json
import re
import subprocess
import sys
import time

TOOL = "/tmp/opencode/completion-20261212/publish_and_push.py"
LANE = "/srv/qubes-lab/runs/completion-20261212/EXP-U25-ver"
LOCAL = "/tmp/opencode/completion-20261212/EXP-U25-ver/out"
ITEMS = [
    ("QubesOS__qubes-dist-upgrade__r43-lvm-devices-file",
     "proofs: upgrade check for the LVM devices file, add the patch checks and the host KSM state and shorten the traces"),
    ("QubesOS__qubes-core-admin-linux__7000-stale-loop-export",
     "proofs: qubes-issues#7000 record, add the host KSM state and tighten the summary of draft #246"),
    ("QubesOS__qubes-issues__btrfs-lvm-devices-file",
     "proofs: Btrfs devices-file record, add the host KSM state and the wording of qubes-issues#9421"),
    ("QubesOS__dom0__blkid-scans-and-upgrade-keyring-notes",
     "proofs: notes on blkid scans and package keys, add the host KSM state and how the two counts differ"),
]


def stamp():
    return time.strftime("%H:%M:%SZ", time.gmtime())


def main():
    done = {}
    try:
        done = json.load(open(f"{LOCAL}/published.json"))
    except (OSError, ValueError):
        pass
    for name, msg in ITEMS:
        if name in done:
            print(f"[{stamp()}] SKIP {name}: already published at {done[name]}", flush=True)
            continue
        print(f"[{stamp()}] START {name}", flush=True)
        try:
            p = subprocess.run(["python3", TOOL, "--src", f"{LANE}/proof/{name}", "--name", name,
                                "--row", "| (row exists) |", "--msg", msg],
                               capture_output=True, text=True, timeout=1700)
            out, rc = p.stdout + p.stderr, p.returncode
        except subprocess.TimeoutExpired as e:
            out, rc = f"TIMEOUT after 1700 s\n{e.stdout or ''}", 124
        print(out[-3500:], flush=True)
        m = re.search(r"^TRACKER_SHA=([0-9a-f]{40})$", out, re.M)
        if rc != 0 or not m:
            print(f"[{stamp()}] PUBLISH_ALL_DONE rc=1 failed_at={name} tool_rc={rc}", flush=True)
            return 1
        done[name] = m.group(1)
        json.dump(done, open(f"{LOCAL}/published.json", "w"), indent=1)
        print(f"[{stamp()}] OK {name} {m.group(1)}", flush=True)
    print(f"[{stamp()}] PUBLISH_ALL_DONE rc=0 published={len(done)}", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
