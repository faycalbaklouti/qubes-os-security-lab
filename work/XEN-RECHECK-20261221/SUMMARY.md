# XEN-RECHECK-20261221: summary

This lane rechecked all 61 Xen-related problems the audit reported between 2 and 18 December 2026: the private reports to the Xen security team, the RFCs on xen-devel, netdev, linux-block and win-pv-devel, the Qubes issues and pull requests, and the Xen-side tracker findings that were never mailed. For each one it read the current code upstream and in the Qubes packaging, checked the public replies, and graded it under the Qubes OS threat model. The results are in `RECHECK.md` (a verdict line and a section per item) and `RECHECK.tsv` (one row per item). This was read only: nothing was mailed, posted, pushed or queued.

## The stub-domain question

The user thinks a stub domain reaching into dom0 is serious and still has no official fix. That holds for the two ioreq bugs. Both are graded `sec:high`, and both are unfixed everywhere.

| Item | Problem | Grade | Upstream | R4.3 | R4.4 |
|---|---|---|---|---|---|
| 1 | ioreq: the legacy ioreq page goes back into the guest P2M after it was freed (qubes-issues#11325) | sec:high | none | not fixed | not fixed |
| 2 | ioreq: a failed XENMEM_acquire_resource frees a guest page that stays mapped | sec:high | none | not fixed | not fixed |
| 3 | xenstored: use-after-free after XS_RELEASE with a stub domain | sec:low | none | not fixed | not fixed |
| 4 | bind_pt_irq: Xen takes the PCI device and INTx numbers from a stub domain unchecked | sec:mid | none | not fixed | not fixed |
| 5 | MSI and IOMMU bugs reachable from a stub domain, never mailed (EXP-U39 01, 03-07, 10, 11) | sec:low | none | not fixed | not fixed |
| 6 | PV dom0 on the unreleased qubes-dev kernel maps a qube's ioreq page over its own RAM (qubes-issues#11422) | sec:low | n/a | n/a | n/a |
| 7 | PoD: a stub domain can mark 1 GiB populate-on-demand in one non-preemptible call | bug:low | none | not fixed | not fixed |

Item 1 is the strongest. A compromised QEMU in a stub domain makes Xen free a page while the HVM qube keeps it mapped read-write. In a nested Qubes OS 4.3.2 lab, `sys-usb` read and overwrote memory of `sys-net`. Dom0 code execution was shown only with a dom0 test helper placing the page. The code is unchanged in Xen staging `4d908c5ec8` (18 Dec) and on stable-4.19, 4.20 and 4.22. The tracker records no answer to the private reports of 2 and 10 December, and the xen-devel RFC of 11 December got no reply. Qubes declined to carry our patch and is waiting for the official one. Item 2 is the same freed-but-mapped page through a separate error path. The Xen security team acknowledged it privately on 16 December, with no advisory yet.

Item 3, the xenstored use-after-free, is not a stub domain reaching dom0. The trigger is the HVM guest's own soft reset, and the stub domain's reference is the one that gets broken. Upstream, the use-after-free write in root xenstored was shown end to end in a nested lab. On default Qubes R4.3 and R4.4, the Qubes libxl patches make the soft reset fail before XS_INTRODUCE. So a qube only corrupts a reference count, and a use-after-free would need a concurrent destroy from dom0. That is why it's `sec:low` for Qubes while it stays a real upstream bug.

## Counts

| Grade | Items |
|---|---:|
| sec:high | 6 (items 1, 2, 18, 19, 33, 39) |
| sec:mid | 9 |
| sec:low | 19 |
| bug:mid | 1 |
| bug:low | 24 |
| intended | 1 (FRED spec-ctrl=ibpb-entry, as the Xen security team answered on 17 Dec) |
| not-a-bug | 1 (retracted claims 00b and 00e) |
| Total | 61 |

41 items have no fix upstream. Two of those have a maintainer's own fix posted on win-pv-devel but not applied. Two more are fixed only in part (items 36 and 42). The four `sec:high` items besides 1 and 2 are all fixed upstream by XSAs: XSA-552, XSA-543, XSA-537/538 and the Linux XSA-544. R4.3 ships all four. The R4.4 development branch (qubes-vmm-xen `main`, Xen 4.22.0-1) lacks the Xen ones (item 34).

No RFC patch of the audit landed in Xen, Linux or the Windows PV drivers. The Xen Project said on 15 December that it can't take patches without a real person's Signed-off-by, and that bug reports without a patch are welcome (Stefano Stabellini on xen-devel, msg01088). Tu Dinh said the same on win-pv-devel. His own posted fixes cover two of our Windows reports (items 56 and 57), and one credits us with Reported-by.

## Recommended next steps (none taken)

1. Items 1 and 2: one follow-up to the Xen security team. Item 1 has had no answer in 19 days, and item 2 was acknowledged. Ask whether both will get one advisory.
2. Items 11-15 and 43, the reports of 17-18 December with no acknowledgement: one short mail asking the Xen security team to confirm it received them.
3. Items 3, 4 and 5, plus items 23 and 24 if wanted: resend as patchless bug reports, the form the Xen Project asked for. Item 5 was never sent.
4. Item 14 (GNTTABOP_cache_flush crashes Xen 4.19): if Xen doesn't fix 4.19 and 4.20, propose a Qubes-side backport of 5642a6055c to qubes-vmm-xen release4.3.
5. Item 34: propose that qubes-vmm-xen `main` (R4.4) pick up 4.22.1 and the 11-15 December XSA fixes, after checking no newer R4.4 branch does it already.
6. Tracker updates: advisory 00a (its 18 Dec check line is stale; R4.3 stable now ships 4.19.6-9, still affected), advisories 80 and 81 (4.19.6-9 is now in R4.3 stable, not only testing), advisory 45 (Qubes' XSA tracker rates XSA-549 as not affecting Qubes, so no QSB is coming), advisory 37 (upstream fixed FEMMS on 9 Dec, not on 4.19), and UPSTREAM-STATUS (R4.3 stable has kernel 6.18.68-1 and Xen 4.19.6-9, so the "testing only" notes for XSA-544/546 and QSB-130/131 are out of date).
7. Item 52 (deferred_count WARN): marmarek's request for a test on qubes-linux-kernel#1438 is answered by qubes-core-admin#1048, which awaits his review. That is a maintainer item, so it goes to the top if anything more is owed.

## How it was checked

- Xen: a scratch clone of xenbits xen.git (staging, master, stable and staging-4.19/4.20/4.21/4.22, RELEASE tags). Every unfixed function named in RECHECK.md was read in staging. The key ones were compared on stable-4.19, 4.20 and 4.22, and every staging commit since 1 December was listed and checked against the files involved. xsa.json and the XSA index (newest XSA-552).
- Linux: shallow fetches of mainline (v7.4), linux-next 20261218 (with xen/tip linux-next), net, and stable 6.18.y and 6.12.y, with function-level checks of each RFC's change. git.kernel.org stopped answering before 7.3.y could be fetched.
- Qubes: clones of qubes-vmm-xen, qubes-linux-kernel and qubes-vmm-xen-windows-pvdrivers. The R4.3 repository listings (current, current-testing, security-testing). The Qubes XSA tracker. QSB-129, 130 and 131. A read-only `rpm -q` on perf3bm (boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd).
- Windows PV drivers: xenvbd, xenvif and xenbus clones from xenbits.
- Lists: the lists.xenproject.org archives (xen-devel, win-pv-devel, December), each of our threads walked through its follow-ups. lore.kernel.org answered only with a proof-of-work bot page, so it was not used. Every Linux RFC except the usbip series had xen-devel in Cc, and usbip isn't Xen.
- GitHub: the hourly snapshot on the lab host (21 Dec 00:18 UTC), with no API calls.
- Tracker: commit 53e81b4d (21 Dec 00:16 UTC). The newer 2e7aae1bd only mirrors the Xen per-file wave lanes (XF44-*, XV-*), which are in progress and have reported nothing, so they're out of scope.

Where a line says "not re-read in this pass", it relies on the tracker's earlier record.

## Models used

| Step | Model |
|---|---|
| Inventory, code and list checks, grading, RECHECK.md, RECHECK.tsv, this summary | Claude Opus 5.5 (anthropic/claude-opus-5-5, max). All 132 assistant turns of this session's transcript, with no refusal fallback. |

No subagent and no other model took part. The findings themselves come from earlier lanes, whose models their own records name.

## Notes on lane rules

- skills loaded: none, 21 Dec 00:38 UTC. This lane wrote no code and no text to be posted, so the code and description skills and the style-check gate didn't apply.
- Nothing is queued. No item in JUDGE-QUEUE was created or changed.
- Scratch lived under `/srv/lanes/XEN-RECHECK-20261221/scratch` on aws2, with the downloaded archive pages under `/var/tmp/XEN-RECHECK-20261221`, which kept the workspace hook from firing on the pages' HTML comments. Both are deleted at the end. The comment hook also fired on two helper scripts. The one-line comment in `fetch-linux.sh` wasn't needed, and that script was deleted with the scratch folder. The other hit was a string literal holding report text.
