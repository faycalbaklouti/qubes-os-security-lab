# Fact sheet for docs.patch (DOCS-PROOFS-04-A2)

What the patch is: a rewrite of 26 proof pages (README.md files under proofs/) in the public audit tracker
faycalbaklouti/qubes-os-security-lab. Upstream issues, PRs and mails link these pages, often at a fixed commit, so
a reader arrives wanting to check one claim fast. Base: tracker main 6bf3647f (18 Dec 2026 02:18 UTC).

Goals: lead with what was shown and where the raw logs are; a status line when the PR moved on; short sections;
tables narrow enough for a phone; long traces kept exact; no lab host names, lane IDs or internal shorthand.

## Must stay exactly as they are

- Every fenced code block and quoted log line, command, policy line and error message (verbatim evidence).
- The pipeline sections between `<!-- models: X -->` and `<!-- /models: X -->` (byte for byte).
- File names, folder names and link targets; the headings "Conditions and limits" (999) and
  "Trade-off and interactions" (protect-backup-restore-tags), which other notes link to.
- Every number, version, hash, date and verdict. The `Models used:` line and `Written with AI assistance.` end
  each page.

## Facts added or corrected, with their sources

- On 18 Dec 2026 01:29 UTC (GitHub snapshot of our open items) the PRs #997, #999, #1011, #1014-#1019, #1021-#1026,
  #1029, #1030, #1032, #1036 and qubes-core-agent-linux#703, #704 are open. Their descriptions link newer records for
  16 of these pages (e.g. 1011-revision, 1014-r2, 1032-r3, 1036-r3, 704-conntrack); each page now says so.
- #1006 and #1010 were closed without a merge on 16 Dec (docs/submissions.md, queue records); two pages called them open.
- #1033 was closed unmerged and qubes-issues#11414 closed as not planned on 14 Dec; the report is withdrawn.
  marmarek: "I'd say currently it works as intended." ben-grande: "A disposable template private volume shouldn't
  hold any secrets as it can be the base of multiple disposables" (comments checked in the saved threads).
- The open revision of #1026 adds only two admin.property.Get rules, not admin.vm.Create.DispVM (snapshot diff).
- #1029 carried the v2 refusal from 14 Dec; marmarek wrote "I would insist on a proper fix here."; the fix is now
  qubes-vmm-xen#231 and qubes-vmm-xen-stubdom-linux#78; on 17 Dec tests replaced the refusal in #1029.
- The first HVM netvm change (4d7b3a58) and the ZFS fix (#9855) were never posted (held in the queue; the ZFS one
  first for spacing, then on 14 Dec with the other non-security changes).
- pci-live-detach: the "after" runs used commits 1+2, the no-driver row all three (logs live/11, 12, 14, 18).
- features-request-limit: the bare-metal run used the 4.3 form of the change (sha256 3de1dbb1 in bm-swap-run.log).
- Dates of the runs come from the log headers.
