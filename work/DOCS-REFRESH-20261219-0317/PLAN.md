# DOCS-REFRESH-20261219-0317: plan

## Problem

Since the last refresh (facts of 18 December to about 21:20 UTC, published as tracker commit `5796efe34`), marmarek merged five of the audit's `qubes-core-admin-client` pull requests into `main` (#544, #545, #546 `sec:low`, #547, #548; GitHub merge time 19 December 00:15:13 UTC). The merge closed our qubes-issues#11402 and the user reports #10926 and #9890. No R4.3 package has the fixes: `release4.3` is still at v4.3.36 (16 November), and the R4.3 dom0 repositories stop at `python3-qubesadmin` 4.3.36. On 18 December the audit also revised split-ssh#3 for DemiMarie (one Python loader, 23:51 UTC), lowered #11378 and qrexec#262 to `bug:low` after marmarek's comment, and marmarek mentioned valpackett on #11422 and queued #543 for openQA (label `openqa-pending`, 23:33 UTC).

The tracker pages still call #544, #545 and #546 open. Advisory 12, advisory 61 and the #11401 proof page describe the version of #545 from before its rework of 16 December (scrypt and `qubes.xml` bounds, the #11383 check), which is not what merged. UPSTREAM-STATUS.md says split-ssh#3 has "No revision yet", and advisory 33 describes the behaviour of the 16 December revision. Two older errors sit in the same tables as #543: WORKAROUNDS §3 and advisory 02 list qubes-core-admin#1010 as open (this audit closed it on 16 December), and advisory 02 shows `bug:mid` for #11358 and #543, which are now `sec:low`.

## Facts and sources (checked 19 December, 03:20 to 03:55 UTC; details in NOTES.md)

- Merges: GitHub API (`merged_at` 2026-12-19T00:15:13Z, `merged_by` marmarek, for all five); merge commits on upstream `main` (`faf43d7`, `691ecad`, `dc1053f`, `585eadc`, `eef200f`); issues #11402, #10926, #9890 closed as completed at 00:15:12 to 00:15:14 UTC.
- Merged #545 = two commits: the worker exits 1 when an archive fails to extract or its import process fails (`Fixes QubesOS/qubes-issues#11402`), plus tests; the rework record of 16 December.
- R4.3 state: `git log up/release4.3` (head `57a4b6c` "version 4.3.36", 16 November); yum.qubes-os.org R4.3 `current` and `current-testing` list `python3-qubesadmin` up to 4.3.36.
- split-ssh#3: JUDGE-QUEUE/done/REV-SPLITSSH3-DEMI-20261218-PR-3.md, the posted body and reply, the published proof `3-r4`.
- #11378 and #262: done notes REV-11378-MARMAREK-20261218-*; marmarek's comment in the snapshot of 02:52 UTC.
- #543 label: GitHub timeline (labeled by marmarek at 23:33:46 UTC); #11422: snapshot (marmarek, 22:11 UTC).
- #1010: JUDGE-QUEUE/done/RESUBMIT-V3-core-admin-5-PR-1010.md (closed with comment on 16 December), docs/submissions.md.
- Unchanged: R4.3 `current` has Xen 4.19.6-7 and `qubes-gui-daemon` 4.3.20 and none of the QSB-129 kernels; qubes-secpack `main` is `32b11ee0` (QSB-132); newest XSA is XSA-552. Every issue and pull request named in README sections 1, 1b and 1c, advisory 61's and advisory 33's upstream tables, the coverage page's table 1 and the patch list is in the state the page gives, apart from the items above (submissions.md of 01:18 UTC and the snapshot of 02:52 UTC).

## Options

A. Minimal: a 19 December entry in the README and the UPSTREAM-STATUS.md rows.
B. A, plus every page whose status names a moved item: advisories 12, 33 and 61, the coverage page's status paragraph and U8-04 row, the two patch notes, the #11401 proof page (its "Fix: #545" has been wrong since 16 December and now points at a merged pull request that doesn't fix it), and the README's "checked" dates after re-checking every ranked row.
C. B, plus the older #1010 and tag errors in WORKAROUNDS §3 and advisory 02, plus forward links on older proof pages (split-ssh `3-r3`, #11378).

## Trade-offs

- A leaves five pages calling merged pull requests open, and two that describe a #545 that never merged.
- C's forward links fix nothing that is wrong: the proof index and the pull requests already link the newer records.
- B plus C's two corrections fixes every wrong statement found next to the moved items, with edits a reader can check against the linked items.

## Choice

B, plus the two corrections of C in WORKAROUNDS §3 and advisory 02. No forward links on older proof pages. The owner's preference: the user asked to "keep them up to date in general"; the refresh brief names the README's status lines, advisories' status and fix state, WORKAROUNDS and proof READMEs whose status line is now wrong; the previous refreshes put merges of the audit's pull requests in the README's dated entry (qubes-gui-daemon#193 on 17 December) and kept UPSTREAM-STATUS.md's counts in step with its sections.

Out of scope, with the reason, in SUMMARY.md: SECURITY.md and README section 1a's bulletin table (no bulletin or XSA moved); docs/submissions.md (generated); historical sections such as the 12 December live check of open pull requests.
