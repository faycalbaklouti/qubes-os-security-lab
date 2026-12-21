# DOCS-REFRESH-20261221-0954: plan

## Problem

Since the last refresh (published as `f7030cb68` at 05:01 UTC; its last checks ran at 04:58 UTC), the audit filed seven Qubes issues for Xen and Linux bugs and edited two more issue descriptions, and it wrote to the Xen security team again about rank 1. The tracker still says "No Qubes OS issue has been filed" for advisory 79, its Xen report rows link no Qubes issue, and three pages date the first ioreq report to 10 December, although the Sent folder and the recheck show 2 December. NOTES.md has every fact with its source and check time.

1. New issues on QubesOS/qubes-issues: #11431 (FRED leak, sec:low, 08:38 UTC), #11432 (grant-table cache flush, bug:low, 09:06), #11433 (far single-shot timer, bug:mid, 09:06), #11434 (block backend crashes its client, bug:low, 09:27), #11435 (failed acquire_resource leaves a freed page mapped, sec:mid, 09:37), #11436 (MSI-only device bind crashes Xen, bug:low, 10:05), #11437 (unchecked bind_pt_irq bounds, sec:mid, 10:11; advisory 37).
2. Issue edits: #11369 (09:49, AMD Zen 5 results, asks for eager FPU switching by default in R4.3) and #11420 (10:05, the shipped Qubes Windows Tools packages and the 21 Dec upstream state; advisory 67 already says the same since 09:43).
3. Mail: on 21 Dec 08:52 UTC the audit asked the Xen security team whether anyone handles the #11325 report and whether an advisory is planned. It got no reply to its report of 2 Dec or its follow-up of 10 Dec.
4. Older staleness found on the pages above: the folder 02 index says the Xen reports of advisories 85 and 87-LOW are "written but not sent", but both went to the Xen security team on 17 Dec (done notes EXP-U39-XEN-FABLE-mail-08 and -02; both advisories say so).

Not changed by the window: no package reached `current` (dom0: GUI daemon 4.3.20, qubes-db 4.3.3, Xen 4.19.6-9; Arch: qubes-vm-gui 4.3.21-1), no merge or close of our items, no new maintainer comment, no new QSB. Pending items (not posted at the last check): the #11325 body edit, the vPIC and MSI-X race issues, and two Xen mails.

## Options

A. Only fix the false sentence in advisory 79 and add the issue links where pages list a finding's reports.

B. A, plus a "21 December 2026" entry in the README's Recent changes that lists the seven issues in one table (issue, tag, what breaks and its evidence), with one paragraph each for #11369, the #11325 follow-up and the Windows package note. Correct the 2 Dec report date where pages date it (README rank 1, advisory 00a history, folder 01 index, the xen-qemu patch README) and add the 21 Dec follow-up there and in UPSTREAM-STATUS. Update advisory 00a's two source-check dates to the 21 Dec recheck.

C. B, plus the two stale "not sent" clauses of the folder 02 index (item 4), and a shorter UPSTREAM-STATUS opening that gives the number of GitHub checks and the latest time instead of a list that grows with every refresh.

D. C, plus moving the two "Not rated" UPSTREAM-STATUS rows (#11433, #11435) into rated sections by the new issues' tags, and adding the issues to the proofs index.

## Trade-offs

- A leaves the reader without the day's main event and keeps a wrong date in three places.
- B is what a reader needs: one place that says what was filed, and each page that lists a finding's reports names the new issue. Each changed line states a fact with its date.
- C fixes two false statements a reader of the folder 02 index would act on, at the cost of two short edits. The opening change drops nine check times that nobody uses, and the previous refresh's round-3 reader skimmed that list; the count and the latest time stay.
- D changes the page's counting rule: the intro rates a row by its first report, and the Xen team rates the 16 Dec reports itself. Moving rows would change five counts for a tag the row now names anyway. The proofs index is a list of proof folders by submission target that the publisher appends to; its rows say "see README".

## Choice: C

Pages: README.md (rank 1 row; new 21 December entry; the advisory 48 row in section 2), advisories/UPSTREAM-STATUS.md (opening; the High ioreq row; the Medium gnttab row; the Low FRED row; the two Not rated rows), advisories/01-.../00a (What to do, status row, history), advisories/01-.../README.md (00a Upstream list), advisories/02-.../79 (Fix state), 77 (Upstream row, Fix state), 48 (status table, Fix and upstream), advisories/02-.../README.md (rank 8, the 48, 79 and 87-LOW rows), patches/verified/xen-qemu/README.md (the 11325 row). Models lines of the changed advisories gain one clause.

Not changed: WORKAROUNDS.md (no section covers the new issues, and its #11325 lines carry no date), advisory 67 (already current since 09:43), SECURITY.md, advisories/README.md, the proofs index, dated proof pages and audit notes, docs/submissions.md (generated).
