# Context for the prose review of docs.patch (tracker faycalbaklouti/qubes-os-security-lab)

The patch updates the tracker's public status page `advisories/UPSTREAM-STATUS.md` from its check of 17 Dec 23:05 UTC to a re-check that ended at 18 Dec 02:13 UTC. Readers: Qubes maintainers and users. The page must keep its structure, its state definitions and exact counts. Private mail is never quoted and its authors are never named. The page's rules: a label alone is not a maintainer reaction, and an unreviewed PR of ours doesn't move a row to "fix under review". The plan with the options is below the table.

## Facts and the evidence behind each changed row

| Change | Evidence |
|---|---|
| zfs row: our fix went out as QubesOS/qubes-zfs#5 "Skip qube volumes in zpool import [sec:mid]", opened 17 Dec 23:14:02 UTC, "Fixes QubesOS/qubes-issues#11424". No comment, review or label by anyone (GitHub data of 01:29 UTC and search at 02:04 UTC). | https://github.com/QubesOS/qubes-zfs/pull/5 |
| Its first CI pipeline 3215604896 failed: prep and build jobs passed, the install job failed at 23:23:34 UTC while pulling the host-fc41 image, log line `dial tcp: lookup cdn.registry.gitlab-static.net: no such host`; the allowed-to-fail repro job also failed. No later pipeline. The proof page says: "Outside CI, the same script then installed that pipeline's packages in the same image (build/ci-2026-12-17/install-ci-artifacts.log)". | https://gitlab.com/QubesOS/qubes-zfs/-/pipelines/3215604896, job https://gitlab.com/QubesOS/qubes-zfs/-/jobs/19099541445, tracker proofs/QubesOS__qubes-zfs__zpool-import-qube-volumes/README.md (commit 44ca6ae3) |
| #6829 row: ben-grande on #1044, 21:15:25 UTC: "I don't like how it was and neither how it is now. It also doesn't fix the original issue ... because `detach_network` failure can break the loop also." We pushed a revision at 23:13 UTC (new first commit "Continue default_netvm updates after an attach error") and commented at 23:20:13 UTC: "One qube's libvirt error no longer stops the `default_netvm` loop." ... "Should a failed detach also block that qube's traffic through the old net qube (qubesd doesn't do this today), or is the warning in its log enough?" No answer since. The PR stays a draft. | https://github.com/QubesOS/qubes-core-admin/pull/1044#issuecomment-7824336521 |
| New Medium row, not reported: Xen grant tables. Proof page title: "Xen 4.20 and earlier: an x86 PV guest can crash Xen with GNTTABOP_cache_flush"; "The flush runs into the next page of the Xen direct map"; "For Qubes OS this is denial of service only, which Qubes OS doesn't count as a security issue." Priority: Xen sec:mid (verifier EXP-U67-ver). The mail to security@xenproject.org is unsent; a new Claude writer lane is rewriting it (orchestrator's fact; findings table, Held). | tracker proofs/xenproject__xen__gnttab-cache-flush-page-overrun/README.md (published 17 Dec, commit a4961130) |
| Not rated, not reported: the forum guides #3354 and #13749 join #35168. The findings table (18 Dec 02:00 UTC) added them as their own held rows: "The user decided on 17 Dec that every forum guide with a live-confirmed leak gets a drafted courtesy note, which the user posts. All three are drafted". Agents never post on the forum (workspace rule: the forum account is the owner's). No [kind:priority] judge ran on any guide, so they are not rated. | findings table rows "Forum guide #3354" and "#13749"; advisory 03/02 rows #3354 and #13749 (MEDIUM, LIVE-CONFIRMED, Trace 45) |
| #3354 facts: the guide says "you can prevent dns-leak" with the firewall option "Limit outgoing internet connections to…", which always adds DNS and ICMP rules. With a stand-in tunnel down, 3 of 4 test DNS queries and a ping left sys-net in cleartext; port 80 stayed blocked. First post last edited 2023-09-07, last post 2024-03-14 (forum JSON, 02:12 UTC). | advisories/03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md; traces/45-...txt section D |
| #13749 facts: the first post's iptables rules don't exist on 4.2 and 4.3, so all test queries bypassed the local resolver in cleartext; the advisory: "the guide's sole promise of DNS encryption silently does nothing on 4.2/4.3". Post #119's nftables rules protected DNS at first, but after the sys-dns net qube was set to none and back all test queries left in cleartext. First post last edited 2023-09-07, last post 2026-05-20. | same advisory; Trace 45 sections A to C; README.md row 6 |
| #35168: first post unchanged since 2025-07-31, last post 2026-11-21 (forum JSON). | https://forum.qubes-os.org/t/35168 |
| #11423 row: the advisory page `02-outside-threat-model-worth-fixing/92-LOW-OPTIN-limited-gui-domain-can-assign-dom0-pci-devices.md` was published at 00:04 UTC (commit 986d19c36). Its "scripts and logs" link is the proof the row linked before. | tracker |
| Wyng link: https://github.com/tasket/wyng-backup/issues/311 returns 404 (the repository exists on GitHub). Codeberg API: issue 311 "Unencrypted archive can be swapped in place of encrypted archive", closed 13 Dec, updated 15 Dec. Newest tag still v0.8.1 (31 May). | https://codeberg.org/tasket/wyng-backup/issues/311 |

Re-checked with no change since 23:05 UTC: GitHub search `involves:faycalbaklouti`, `org:QubesOS`, `repo:linuxboot/heads`, `repo:mirage/qubes-mirage-firewall` updated since 23:05 (only our #1044, qubes-zfs#5 and non-security items); every lore thread of ours (newest message 17 Dec 14:41 UTC); win-pv-devel December (ends at our msg00083); the SeaBIOS thread (0 replies); virglrenderer-devel (newest month September); xen-announce (newest XSA-552, 15 Dec); secpack (newest commit 17 Dec 13:59 UTC); Xen staging, Linux master and QEMU master feeds (nothing touching the reported code); xenvif and xenvbd master heads unchanged (c042e3b, df4cd2c). Private mail rests on the orchestrator's verified facts; the action log shows no mail of ours after 22:41 UTC.

## Counts after the patch

Fixed 12, merged not released 3, under review 18, maintainer reaction 14, no reaction 53, not reported 4, total 104. High 4, Medium 31, Low 37, Not rated 20, Fixed 12. Every heading equals its rows.

## Plan (PLAN.md)


# PLAN: status page update of 18 Dec 2026 (FINDINGS-UPSTREAM-STATUS-20261218)

skills loaded: qubes-description-quality, clear-human-communication, qubes-code-quality, qubes-submission-council 2026-12-18T01:54Z

## Problem

`advisories/UPSTREAM-STATUS.md` was last checked at 17 Dec 23:05 UTC. Since then, our fix for the zfs report went out as QubesOS/qubes-zfs#5, and we answered ben-grande on QubesOS/qubes-core-admin#1044. The findings table behind the page (SUBMISSION-GAP-20261217/TABLE.md, the source of the page's first 98 rows) counts 105 findings since 18 Dec 02:00 UTC: it holds the Xen grant-table report and three forum guides (#35168, #3354, #13749) as unsent. The page counts only #35168 of these four.

## Options for the unsent items

1. Count all four as "not reported yet": the Xen report under Medium (its tag is Xen sec:mid), the three guides under Not rated (no tag). Total 104, which is the table's 105 minus the FRED report that the page already leaves out by the Xen team's ruling.
2. Count only the grant-table report (102, the number of the status room's pinned list, edited at 23:48 UTC, before the table added #3354 and #13749).
3. Count nothing new (101).

Choice: 1. The page's rule is "Written up here but not sent to the project". All four have a published write-up (proof page or advisory) and are unsent. The orchestrator's brief says to keep the grant-table report as unreported and to keep counting the forum guides by the page's rules. Option 2 would leave two live-confirmed guides out without a rule that excludes them. The pinned list is the orchestrator's to update (noted in SUMMARY.md).

## Options for the forum wording

1. One short paragraph under "Not rated: not reported yet (3)" says once that agents never post on the forum and that the audit's owner will post the drafted notes (their decision of 17 Dec); each row keeps only the finding and the thread's state.
2. The same two sentences repeated in each row, as the old single row had them.

Choice: 1. The fact is the same for all three rows, and a repeated sentence makes the list harder to scan. The page calls the person running the audit "the audit's owner", as docs/pr-999-duplication-root-cause.md does; "the user" could be read as a Qubes user.

## Other rows

- zfs (#11424): add qubes-zfs#5 and two sentences on its first CI run, which failed on a DNS error while pulling a container image (GitLab job 19099541445), with the proof link. The PR page shows a failed run, so a reader should learn it isn't the change. The state stays "no reaction yet".
- #6829: one sentence for our revision of #1044 and one for the question we asked ben-grande (23:20:13 UTC comment). The row stays "fix under review".
- #11423: the advisory page 92-LOW-OPTIN was published at 00:04 UTC; link it like the other rows. It links the same proof the row linked before.
- Wyng: the page linked github.com/tasket/wyng-backup/issues/311, which returns 404; the issue is on Codeberg (API: closed 13 Dec, last update 15 Dec).
- Intro: the check time from `date -u` after the last re-check (02:13 UTC); one sentence that the forum guides are not rated because they get courtesy notes, not tagged reports.
- "How this was checked": one sentence that the forum threads were checked.

## Left out

- No row for QubesOS/qubes-linux-kernel#1438 ([bug:mid]), #1045, #1046 and #1047 (not security) or the R4.4 `@releaseDomain` note (bug:low): the page lists security findings only.
- README.md's index row says "Checked on 17 December 2026". It is a date, not a count, and the brief limits index edits to counts that are wrong; follow-up for the orchestrator.

Maintainers' preference: the page is our own tracker page for maintainers and users. The tracker rule for user-facing docs keeps facts, links and counts exact and keeps file names stable, and marmarek asked for concise texts without narration; so the patch changes only the rows the facts change and keeps the page's structure.
