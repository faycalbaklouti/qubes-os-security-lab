import sys

clone, lane = sys.argv[1], sys.argv[2]
path = f"{clone}/proofs/QubesOS__qubes-issues__11352/README.md"
first = open(path).read()
second = open(f"{lane}/readme-second.md").read()
title, rest = first.split("\n", 1)
note = (
    "\n> **Restored 14 December 2026:** a second publish under the same folder name (`1bca169`, 12 December 15:33 UTC) "
    "replaced this record's files with another run's. This record is the one that "
    "[advisory 05](../../advisories/02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md) "
    "and our comment on `QubesOS/qubes-issues#11352` cite, so its files are back. The other run is kept at the end of this "
    "page, and its files (`e2e-fw.sh`, `e2e-fw-partA.log`, `netns-*`, `unittest-*`) stay in this folder.\n"
)
second_body = second.split("\n", 1)[1]
second_body = "\n".join("#" + line if line.startswith("#") else line for line in second_body.split("\n"))
heading = "## Second record: the same test with the change applied to the installed file (published 12 December 15:33 UTC)"
open(path, "w").write(f"{title}\n{note}{rest.rstrip()}\n\n{heading}\n{second_body}")
