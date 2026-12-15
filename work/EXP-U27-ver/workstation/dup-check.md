# Duplicate check for EXP-U27's two findings

Read from the GitHub API on 14 Dec 2026, 03:45-05:10 UTC, and the main items again at 06:35 UTC (read-only). Raw search results: `dup-check-raw.json`.

## Finding 01: a temporary firewall rule outlives its end after a suspend

Not a duplicate. Nobody has reported the suspend case; one 2018 comment foresaw it.

| Item | State | Relation |
|---|---|---|
| QubesOS/qubes-core-admin#999 (ours) | open; marmarek reviewed on 11 Dec (changes requested, both threads answered the same day) | Same timer. It restores the timer after a qubesd restart or a clone. It does not look at suspend: the unit test of the suspend fix fails on #999's head (unit arm 4). |
| QubesOS/qubes-issues#11319 (ours) | open | Issue behind #999. |
| QubesOS/qubes-core-admin#1000 (ours) | open | Disposables and inherited firewall rules; not the timer. |
| QubesOS/qubes-issues#1173 | closed 2018 | The issue today's timer comes from. One comment proposed a polling loop "for avoid problems with suspend/resume" (donob4n, comment of 2018-02-06, id 363576160). The timer was then moved into qubesd as a single `call_later`. All 22 comments read; no later report of the suspend case. |
| QubesOS/qubes-issues#2423 | closed 2016 as duplicate | R3.2: temporary access not ending (the old systemd timer). |
| QubesOS/qubes-issues#11395 (ours) | open | Qube Settings restarts the period on OK after Apply; different bug. |
| QubesOS/qubes-core-admin#921 | open draft (ben-grande) | "Skip pause on already paused qube". Its 11 files do not include `qubes/api/internal.py`, so no textual overlap with the fix. |

Searches on QubesOS/qubes-issues, qubes-core-admin and qubes-manager for suspend / resume / "full access" / expire / monotonic / SuspendPost: no other match (list in `dup-check-raw.json`).

## Finding 02: forwarding is enabled although qubes-firewall failed to start

Not new. EXP-U27's duplicate check missed two issues.

| Item | State | Relation |
|---|---|---|
| QubesOS/qubes-issues#2248 "firewall on-failure lockdown mode" | **open**; labels `help wanted` and `security` added by ben-grande on 2026-01-19, plus `C: core`, `P: default` | Asks for exactly this: "In case of failure of some firewall related systemd service [...] Prevent the network from coming up so everything fails closed". Finding 02 is one concrete case of it, with a reproduction and a fix. |
| QubesOS/qubes-issues#3269 "Unsafe firewall fallback defaults" | closed 2017 (completed) | The maintainer's design decision for this area: "not starting qubes-firewall should not lead to unusable network", and "What we can do now [...] is adjust qubes-firewall to block by default when the service is running (or crashed, but not intentionally stopped). And ensure it is started early enough - before enabling IP forwarding." (marmarek, comment of 2017-11-19, id 345516809). A failed start is the case this left open: the ordering exists, but forwarding does not wait for a successful start. |
| QubesOS/qubes-issues#11352 | open, no maintainer comment yet (8 comments, re-read 14 Dec 06:35Z) | Stop and restart delete the tables. By #3269 an intentional stop is meant to leave the network usable, so only the documentation sentence disagrees with the code there. The reporter said on 12 Dec that blocking on a stop "will be perceived by the user as network disruption", and on 13 Dec that the issue is "the discrepancy between documentation and actual behaviour, not necessarily the behaviour itself". Another user asked on 14 Dec whether leaks can happen while sys-firewall starts up or shuts down; finding 02 is the start-up case where they do. A fix for finding 02 should not change what a stop does. |
| QubesOS/qubes-issues#7801 | closed, not planned | marmarek: other services can order themselves before `qubes-network.service`, "maybe even with `Requires` type of dependency". |
| QubesOS/qubes-issues#5269 | open | marmarek: "if firewall for a given VM fails to load for any reason, traffic is blocked to avoid unintended leaks". Per-qube rules fail closed; the service start does not. |
| QubesOS/qubes-issues#9238, #3277 | closed | Real start failures: a missing Python module in the Arch template (2024), a crash on an unresolvable DNS name (4.0-rc2). |
| QubesOS/qubes-issues#10643 | open | A crash after the start; the tables stay in place then. |
| QubesOS/qubes-core-agent-linux#680 | open (third party) | `KillMode=` for the cleanup on stop. Touches `qubes-firewall.service` and tests, not `qubes-network.service` or `network-proxy-setup.sh`. |
| QubesOS/qubes-core-agent-linux#704, #714 (ours) | open | Rule handling in `firewall.py`; no overlap. |

## Open pull requests that touch the same files (GitHub API and `git merge-tree`, 14 Dec 07:58 UTC)

Lists: `logs/open-prs-overlap.txt`. Merge checks: `logs/open-pr-merge-check.log`.

| Repository | Pull request | Result |
|---|---|---|
| qubes-core-admin | #999 (ours) | merges cleanly with the finding-01 commit |
| qubes-core-admin | #939, #970 (type-annotation clean-ups), #871 (per-volume LUKS2) | each already conflicts with `main` in other files; the list of conflicting files is the same with and without the finding-01 commit, and `qubes/api/internal.py` merges automatically |
| qubes-core-agent-linux | #462 (IPv6 virtual DNS) | already conflicts with `main` in `vm-systemd/network-proxy-setup.sh` and two other files; its change there is in the DNS lines, not near the new check |
| qubes-core-agent-linux | #680 | merges cleanly with the finding-02 commit |

Neither planned pull request has to name an overlap.
