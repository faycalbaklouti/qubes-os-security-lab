# DOCS-PROOFS-06-A2, council round 1: responses

Round 1 (prose, `docs.patch`, author Claude Opus 5.5) was clean: GPT 6.3 Astra made 57 cuts, and its reader test restated the lead with 0 open points. `council.py` applied the cuts to the patch file itself, where some matched removed lines, so I applied them to the README sources by hand. 47 were taken as written or with a small change, and 10 were not applied. Each answer below gives the page.

## Cuts taken as written or with a small change

| # | Page | Cut | Answer |
|---|---|---|---|
| 1 | qubesdb 89 | "The earlier version of this pull request..." to "The earlier PR..." | taken as "The earlier version of the PR": "earlier PR" alone reads as another pull request |
| 2 | qubesdb 89 | lead sentence on both builds | taken: the paragraph below the table names the qubes and the daemon |
| 3 | qubesdb 89 | "So the log also has..." | taken as written |
| 4 | vchan 49 | ioctl name into the first sentence | taken in part: "the PR" yes, but the identifier stays in its own second sentence, so the first sentence names no code (lead check) |
| 5 | vchan 49 | delete the "So with the PR..." paragraph | taken: the lead and the two tables give all three outcomes |
| 6 | vchan 49 | "To test the PR for real..." | taken as "The test added the ioctl to the `xen-evtchn` module of the Qubes VM kernel" (no possessive on a program) |
| 7 | vchan 49 | delete "Then came the peer-death check." | taken; the next sentence now starts "For the peer-death check," so the reader knows what it describes |
| 9 | common 84 | the two role sentences | taken as one sentence without two possessives |
| 10 | common 84 | the screenshot sentence | taken, keeping "Thunar in dom0": the file manager runs in dom0, which is the point |
| 11 | manager 363 | the stuck row | taken, keeping "of that template" |
| 12 | manager 363 | the stderr lead-in | taken as "With the PR, the only line is `Terminated`, from the test's `kill`" (a full sentence) |
| 13 | manager 365 | qube A and B | taken as written |
| 14 | manager 366 | "(..., row cut by the open submenu)" | taken as written |
| 15 | manager 366 | the throwaway test qube | taken as written |
| 17 | 10754 | "The lists that the menu is built from..." | taken as written |
| 18 | 10754 | the 14 Dec rerun | taken as written |
| 19 | device rules | "called A, B and C here" | taken as "The qubes that get the devices are A, B and C." |
| 20 | 10754, device rules, qmemman | unit test sentence | taken as "The upstream unit tests pass: 355 on `main` and 356 with the whole series", on all three pages that have it; "pass" stays because it is the result |
| 21 | 10754, device rules, qmemman | "put back afterwards" | taken as written, on all three pages |
| 23 | qmemman | read-only `qmemman.conf` | taken as written |
| 24 | 8753 | the third run | taken as written |
| 25 | qmemman, 8753 | "real XFCE session..." | taken as written on both pages |
| 27 | 10896 | the three outcomes | taken, keeping "such" (only rules of unplugged devices change) and "still" (the duplicate check is unchanged) |
| 28 | 10896 | stock screenshot caption | taken as written |
| 29 | updater | the lead | taken as written |
| 30 | updater | delete "That happens, for example..." | taken: the lead and the fast-click list item describe it |
| 31 | updater | the `unit-ci.log` limit | taken with "has only the run with the fix" |
| 32 | xfce4 | the lead's second sentence | taken as written |
| 33 | xfce4 | the KSM sentence | taken, keeping "a key" |
| 34 | r43 LVM | "This is an independent check..." | taken as "The finding and its fix were checked independently on 13 Dec 2026." |
| 35 | r43 LVM | where the logs are | taken as written |
| 36 | r43 LVM | the arm 2 package | taken with "the" |
| 37 | ConnectTCP | example 3 | taken, keeping "in the order of the page", because the line was added after example 1's line |
| 38 | emergency restore | the change | taken as "Like `qvm-backup-restore`, the change checks every part before it extracts anything." |
| 39 | emergency restore | delete "The two kinds are..." | taken: the next sentence names both kinds with their run counts |
| 40 | emergency restore | `dash` and `bash` | taken as written |
| 42 | security pages | what a folder holds | taken as written |
| 43 | gentoo 41 | delete the first lead sentence | taken; the next sentence now starts "The eclass change of this version", so its subject stays clear |
| 44 | 280 | the lead | taken as written |
| 45 | 280 | the PR RPMs | taken, keeping "For the PR run" (the template carries the base RPMs) |
| 46 | x11vnc live | the lead | taken, keeping "The VNC server of" (a qube doesn't listen, its server does) |
| 47 | x11vnc live | how each run starts | taken, keeping "fresh" and "the normal way" |
| 49 | x11vnc container | delete "The other changed line..." | taken as "The last row is the backup guard." so the explanation still points at its row |
| 50 | Wayland 1 | the cause | taken as written |
| 51 | Wayland 1 | "without the shim" | taken as written |
| 52 | Wayland harness | lead-in to the exact results | taken as "The exact results for `f1d8c10`, stock and with the patch:" |
| 53 | Wayland harness | why the agent wasn't booted | taken in part: "because it isn't shipped in Qubes 4.3" stays, as the reason for the untested scope |
| 54 | Windows 15 | the lead | taken in part: two sentences with the main clause first, instead of a sentence that opens with the build |
| 55 | Windows 15 | the PR build | taken without the two possessives |
| 57 | 190 | the merge-base caption | taken as written |

## Cuts not applied

| # | Page | Cut | Reason |
|---|---|---|---|
| 8 | common 83 | shorten the "Not covered" sentence on the app menu | it is the reason the missing screenshot doesn't matter (the PR only skips updates for disposables that never get menu entries), so it stays |
| 16 | 10754 | drop "real" from "the real tray menu ... real pointer input" | the page contrasts the real widget in the panel with the widget class that a script ran; "real" carries that distinction |
| 22 | qmemman | delete "The faulty loop exists." | it is the verdict on the part of the claim that holds; without it the "Not confirmed" section reads as an all-clear |
| 26 | 10896 | lead opening with "With two USB devices unplugged," | it puts a condition before the main clause (T1) and adds a possessive; the two short sentences say the same |
| 41 | security pages | merge the commit into the first sentence | the first sentence of a page names no code (lead check); the second sentence was shortened instead |
| 48 | x11vnc container | lead opening with "In a container with x11vnc and Xvfb," | condition before the main clause (T1), and it drops "real", which separates the real x11vnc from a mock |
| 56 | 190 | lead opening with "On the merge base," | condition before the main clause (T1); the current lead already gives cause, effect and recovery |

The table numbers follow the order of the cuts in `round-1/SUMMARY.md`. Cut 20, 21 and 25 matched one line of the patch each but stand for the same sentence on several pages; the answers name every page where the change was made.

## Reader points

- Answer 2 (what goes wrong) and 3 (what the change does) were restated; no gap.
- Question 5, first point: do the links to later revisions point to the records of the stated commits? Checked for every page that names one. The tree in each later record equals the tree of the current PR head in the judge-queue record that pushed it: qubesdb 89-rev2 `45e5eb1e` (head `2128bd8f`), vchan 49-rev-866285a `4871cd11` (`69b83b52`), common 83-revision `7a92541d` (`2bd6048f`), common 84-revision `6a89d029` (`8a49dd0f`), 365-r2 `c99c7c8f` (`8f33cf98`), 366-r4 `69378b22` (`950cf747`), 368-r2 `7774fe9a` (`106a39c9`), doc 1787 `a2102025` (`d7a88f06`), doc 1788 `3f3e1257` (`714f8ec8`), gentoo 41-tagcheck `3a34d48e` (`8e8fd610`), 280-v3 `b69eff53` (`99f6d81e`), 190-revision `c1befca7` (`a3b86af8`), dist-upgrade 26 `d307e4e6` (`8e94a438`). The Wayland revision record names commit `f30ef3e7` without a tree; the PR body links that record as its proof (GitHub snapshot), and its tree was not recomputed. The quoted lines of every page were checked against their logs by the guard script.
- Question 5, second point: `v4.3.26` as both `04cf4265` and `04b471e4e88b`. In the lab clone of the repository, `git rev-parse v4.3.26` gives the tag object `04b471e4e88b` and `v4.3.26^{commit}` gives `04cf4265`. The 10896 page now says "tag object `04b471e4e88b`, commit `04cf4265`". The pages 363, 365 and 366 named their backport commits (`d400041e`, `5e1cbdc4`, `ef2a822e`) as if they were the tag; their logs say "backported onto v4.3.26 as ...", and the pages now say "as commit ...".
- Question 5, third point: the container page now says that the live check found a NetVM alone not enough; the qube's input firewall drops the connection until TCP 5900 is opened there (the live record's table).
- Answer 6 (skimmed sentences): they repeat across the 26 pages because each page is read on its own, from the issue or PR that links it. The KSM state is required on every proof by the workspace rules; the unit-test, lint and "eleven commits" sentences are facts of each Global Config record; the disclosure line stays. None was removed.
- Answer 7: a tracker proof page has no "Testing and verification" fold; the page is the verification record.
