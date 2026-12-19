# DOCS-REFRESH-20261219-1525: plan

## Problem

Since the last refresh (facts up to about 09:45 UTC, published as tracker commit `0083142f8`), hughsie, a fwupd maintainer (fwupd's MAINTAINERS file lists Richard Hughes <email>), commented on our fix fwupd/fwupd#11617 at 15:23:37 UTC: "I am getting a bit frustrated by the amount of code the qubes support requires. Now that jcat is handled inside fwupd, we shouldn't really be requiring to use `jcat-tool verify`". It was the first comment on the pull request by anyone other than a bot. The pull request is still open and not merged. Three pages now say something old: UPSTREAM-STATUS.md lists the finding under "Low: no reaction yet", the folder 04 index says "no review yet", and advisory 08 says "It had no review on 18 December 2026."

Nothing else in the window changes a page (sources in NOTES.md): no issue or pull request of ours changed state; ben-grande's questions on the draft qubes-core-admin#1047 (13:44 UTC) concern a perf pull request that no page tracks; no judge-queue item, lane verdict, proof folder, retraction, package, bulletin or XSA changed.

## Options

A. UPSTREAM-STATUS.md only: move the fwupd row out of "Low: no reaction yet" with the quote, fix the counts and add the 15:30 UTC GitHub check to the opening.
B. A, plus the two other pages that say "no review": the folder 04 index cell (with its check date) and the "Fix state" paragraph of advisory 08.
C. B, plus a paragraph in the README's 19 December entry, as the previous refresh did for valpackett's answer on #11422.
D. C, plus the proof READMEs and the audit notes that mention #11617.

## Trade-offs

- A leaves two pages that say there was no review.
- D edits pages whose sentences are still true ("which is open on 18 Dec", "fix sent as ... on 17 December 2026"); the brief says not to touch what nothing changed for.
- C fixes every statement that is now wrong and tells front-page readers the one new maintainer answer on a security fix, like the entry of 19 December already does for #11422.

## Category

The page defines "Fix under review" as "A maintainer is reviewing or testing a fix, or wrote one", and "Maintainer reaction, no fix" as "A maintainer answered, but no fix is in progress: they declined, asked for something else first, or acknowledged a private report".

First choice (before round 1): "maintainer reaction, no fix", by analogy with qubes-issues#6768. Revised after round 1, when the reader asked whether a maintainer questioning the implementation on an open fix PR counts as reviewing it. The page's own rows answer yes. omeg "proposed a different approach" on our open qubes-core-agent-windows#21, and DemiMarie only commented on our open qubes-gui-daemon#198 ("No formal review yet"); both rows are under "fix under review". The rows under "maintainer reaction, no fix" are declines, a closed pull request, answers on an issue or a feature request without engaging with our fix (#6768 has no fix pull request), a request for something else first (#1013), private acknowledgments and #11422. hughsie answered on our open fix and didn't decline it, so the row goes under "Low: fix under review": 18 to 19 and 3 to 4; no reaction yet 52 to 51 and 29 to 28; maintainer reaction stays 15 and 4.

## Choice

C, with the category above. Quotes stay exact (the original has no final period; the period goes outside the quotation marks). The folder 04 cell gets a short faithful summary instead of the full quote, because the cell is narrow on a phone; advisory 08 and the upstream-status row carry the full quote. The folder 04 check-date line adds the 19 December GitHub check, because its six other GitHub rows were checked again (no reply from anyone else, snapshot of 13:27 UTC and a GitHub search at 15:29 UTC); its mail and private-report rows keep the 18 December date.

Out of scope, with the reason, in SUMMARY.md: the bot review of the igb RFC (18 December 14:41 UTC, before this window and not a maintainer answer), #1047 (no page tracks it), docs/submissions.md (generated).
