# For the orchestrator: install the B3 scanner change

Three files change. All are in `files/` in this lane dir. They were written against origin/main `4da284f`, and the published copies there match the installed scanner (`cmp` clean).

| File here | Install at | What it does |
|---|---|---|
| `files/public_scan.py` | workstation `~/sec/ledger/public_scan.py` and lab host `/srv/qubes-lab/scripts/public_scan.py` | Sorts every address-shaped match into a kind by rule and prints a count per kind. Adds `--own FILE` (our hosts' addresses, default `~/.ssh/config`) and the `cloud-internal-hostname` identifier. Same finding labels and exit status as before. |
| `files/test_public_scan.py` | next to it, `~/sec/ledger/test_public_scan.py`, and add it to `FILES` in `ops_sync.py` so it is published as `ops/tools/test_public_scan.py` | 41 tests, one positive case per kind. Our own address fails in every context. Run with `python3 -m pytest -q test_public_scan.py`. |
| `files/ops_sync.patch` | apply to `~/sec/ledger/ops_sync.py` | Three changes: (1) `SCRUB_IDS` also replaces the bare EC2 host name, without `.internal`. (2) `_lab_addresses()` returns the set, so `main()` can refuse to run without it, as it already does for the private-names file. (3) The staged tar carries that set as the hidden file `ops-stage/.own-addresses`. The scan reads it with `--own` and it is deleted after the scans and on every reset. `work_sync.py` never mirrors hidden files. |

The patch was made against the published `ops_sync.py`. If a hunk doesn't apply to the workstation copy, apply the change by hand: the three items above are the whole patch.

Checks run on aws2 with these exact files:

```
$ python3 -B -m pytest -q -p no:cacheprovider test_public_scan.py
41 passed in 0.06s
$ python3 -B t.py   # patched ops_sync.py with a temporary home directory
lab set ok: True
missing config gives empty set: True
own file outside the copied trees: .own-addresses
lab host for files: aws (hostname <cloud-host> is not published)
public_scan.py UNCHANGED by scrub
test_public_scan.py UNCHANGED by scrub
ops_sync.py UNCHANGED by scrub
```

Not run by this lane: `ops_sync.py --check` (it needs the workstation), and a `work_sync.py` pass. After installing, run `ops_sync.py --check`. Its output should now include an `own addresses checked: 14 from 1 file(s)` line for each tree. Then let the next `work_sync.py` run rewrite the 66 `work/` files with the host name, and rerun the whole-tree scan:

    python3 /srv/qubes-lab/scripts/public_scan.py --path . --own <file with our addresses> --examples 3

The result should be 1 hit, the line in `verification/maintainer-triage/upstream-status-2026-12-10.md:63` (see SCAN-B3.md), or 0 once that line is reworded.
