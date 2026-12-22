# XEN-WAVE-TRIAGE-B4-20261221: summary

I triaged the seven Xen leads that the lab lanes XL-014, XL-016, XL-017 and XL-042 reproduced. Every decision was checked against the code in r44, r43 and today's upstream branches (my own clone of xen.git), not only against the lane records. Nothing was posted, mailed or queued.

Four leads go out now. X44-0343-01 (CPU 0 keeps an MSR_SPEC_CTRL value without BHI_DIS_S) is the strongest: an incomplete XSA-456 fix on common Intel hosts, shown on unmodified 4.22.0 and 4.19.6, so it goes to the Xen security team and to qubes-issues as `[sec:mid]`. X44-0343-02 (Qubes' built-in `spec-ctrl=unpriv-mmio` with `smt=off` keeps TSX on without guest VERW on TAA-affected parts) was shown on bare-metal Cascade Lake. It goes to both as `[sec:low]`, with a `tsx=0` workaround for the Qubes team. V-016-02 (an MSI-X disable race that leaves a passed-through device masked for its next owner) and X44-0122-04 (one PoD decrease that holds a host CPU for up to 505 ms) are DoS only. Xen counts that as security, so each gets a Xen security mail. Under the user's 21 Dec rule they get no Qubes issue.

Two leads have fact sheets but are gated on one more lab step. X44-0134-01 is a deferred TLB flush during domain build that has never run since 4.8.0. Upstream fixed it by accident with the XSA-511 patch, which Qubes skipped as "not affecting". The lab showed the missing flush, not a stale access. X44-0155-01 is AMD IOMMU translation switched off during S3 and S5 despite `force_iommu`. The lab showed the IOMMU go off under emulation, not a device write getting through. If the lab steps succeed, both go out as the sheets say. Otherwise they become tracker notes. One lead, V-016-01, is on hold: the nested interrupt re-entry into `queue_invalidate_wait()` is real, but the harmful early return needs real asynchronous VT-d hardware to show.

Our tracker wrongly records XSA-511 as inapplicable and `populate_physmap()` as clean (work/EXP-U24-ver/SUMMARY.md:19, work/EXP-U68/covered-clean.md:37,87). That needs a correction note whatever X44-0134-01's lab shows.

## Counts

Per route, counted by deliverable (a lead with two routes counts once in each):

| Route | Count | Leads |
|---|---:|---|
| xen-security | 6 | V-016-02, X44-0122-04, X44-0343-01, X44-0343-02 (send now); X44-0155-01, X44-0134-01 (after the lab; for X44-0134-01 only an advisory-scope note) |
| qubes-issue | 4 | X44-0343-01, X44-0343-02 (file now); X44-0155-01, X44-0134-01 (after the lab) |
| qubes-patch | 0 | none: no defect is in a Qubes patch. X44-0343-02's trigger is the Qubes build config, handled in its qubes-issue |
| tracker-note | 0 now | X44-0134-01 and X44-0155-01 fall back to tracker notes if their lab step fails, plus the XSA-511 correction note |
| hold | 1 | V-016-01 (needs a bare-metal VT-d run) |
| duplicate | 0 | |

Per kind and priority under the Qubes threat model:

| kind:priority | Count | Leads |
|---|---:|---|
| sec:mid | 2 | X44-0343-01; X44-0134-01 (if the lab shows the stale access) |
| sec:low | 2 | X44-0343-02; X44-0155-01 (if the lab shows the device write) |
| bug:low | 3 | V-016-02, X44-0122-04, V-016-01 (for now) |

Under Xen's own policy: yes for V-016-02, X44-0122-04 and X44-0343-01. Probably yes for X44-0343-02 (a command-line caveat, left to the team) and X44-0155-01 (a passed-through device as attacker, dom0-started suspend). In principle yes for X44-0134-01, but its code is already fixed in public. Not settled for V-016-01.

## Decisions

| Lead | Verdict | Lab | Route | Facts |
|---|---|---|---|---|
| X44-0134-01 | agree | needed: a PV test domain still reaching a page after dom0 gave it to a new domain | qubes-issue + xen-security note after the lab, else tracker-note | FACTS-X44-0134-01.md |
| X44-0155-01 | agree | needed: device DMA outside its mappings landing during a diagnostic delay after `iommu_suspend()` (emulated AMD-Vi kit) | xen-security + qubes-issue after the lab, else tracker-note | FACTS-X44-0155-01.md |
| V-016-01 | agree on the re-entry, effect unshown | needed on bare-metal VT-d (perf3bm or perf2bm, under /root/e2e/LOCK) | hold | - |
| V-016-02 | agree | not needed | xen-security | FACTS-V-016-02.md |
| X44-0122-04 | agree, with XL-017's corrections | not needed | xen-security | FACTS-X44-0122-04.md |
| X44-0343-01 | agree | not needed | xen-security + qubes-issue | FACTS-X44-0343-01.md |
| X44-0343-02 | agree | not needed | xen-security + qubes-issue | FACTS-X44-0343-02.md |

Where the brief's wave plan ("a QubesOS/qubes-issues issue for every verified, unpatched problem") conflicts with the user's 21 Dec rule (qubes-issues only for `sec:*`, never DoS-only), I followed the 21 Dec rule. That rule is why V-016-02 and X44-0122-04 have no Qubes issue.

## Style check

I ran `style-check --kind issue` on each fact sheet and on TRIAGE.md. These are internal fact sheets for the writer lanes, not texts to be posted, so the checker's FAILs here are expected categories, not defects of a post:

- `disclosure` (2 per file): the sheets carry no "Written with AI assistance" line. The writers add it to the mail or issue they write.
- `model-name`: the sheets name models in their header and in the "Model record" table on purpose, so the writers can fill the disclosure line. No model name appears in the text sections meant for the reader.
- `internal`: this lane's ID in each header, lab lane IDs and tracker paths under "Internal notes", and the words "nested lab" or "KSM" in the "Evidence tier" sections. The tier and KSM state are required by the claim bar, and the writers place them in the Testing fold or proof page. Every sheet says the "Internal notes" never go into a mail or an issue.
- I fixed every semicolon the D0 check flagged in prose. The WARNs left are W11 (identifier density) in the code tables, test steps and "what a fix has to do" lines, where the identifiers are the point. There are also S6 long sentences in the same places, plus S11 and W12, which I left for the writers, who rewrite every sentence for the reader.

TRIAGE.md also names our earlier lanes (EXP-U24-ver, EXP-U68, EXP-U56, EXP-U39) as duplicate-search evidence. It is an internal record.

## Searches that couldn't run

- lore.kernel.org answered every query with a bot check. I used the lists.xenproject.org monthly subject indexes (August to December 2026, 9,027 subjects) instead, and read the two closest threads.
- The anonymous GitHub API was rate-limited from aws2. The same queries ran from the lab host (9 searches), and #11369 came from the GitHub snapshot.

## Model record (from this lane's transcript)

| Step | Model |
|---|---|
| Reading the leads, verdicts and lab records; code checks on r44, r43, upstream and dev-qubes; duplicate searches | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Kind, priority, Xen policy and route judgements | Claude Opus 5.5 |
| TRIAGE.tsv, TRIAGE.md, the six FACTS files, this summary | Claude Opus 5.5 |

The session transcript records `claude-opus-5-5` for every assistant message (87 of 87 when I wrote this). No refusal fallback answered any part. The models of the upstream lanes are in each FACTS file's "Model record" table, taken from their SUMMARY.md files. XV-016 ran on the Gemini 4 Neon refusal fallback after Claude Opus 5.5 was stopped, so for X44-0155-01 and V-016-02 the second-family check is XV-016B (Claude Opus 5.5).

## Files

- TRIAGE.tsv, TRIAGE.md
- FACTS-X44-0134-01.md, FACTS-X44-0155-01.md, FACTS-V-016-02.md, FACTS-X44-0122-04.md, FACTS-X44-0343-01.md, FACTS-X44-0343-02.md
- STATUS

Scratch on aws2: /srv/lanes/XEN-WAVE-TRIAGE-B4-20261221/tmp/ (partial xen.git clone and copies of the inputs). No VM was started and no lab host was changed. On amd1bm and perf2bm I ran read-only commands only (`xl dmesg`, `xl info`, `/sys/power/*`, `qvm-prefs`, `ls`).
