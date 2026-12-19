# DOCS-REFRESH-20261219-2128: plan

## Problem

Since the last refresh (facts up to about 16:05 UTC, published as tracker commit `3a7423e70`), two of our security fixes landed. marmarek merged QubesOS/qubes-builder-archlinux#83 (`sec:high`), which keeps the pacman master secret key out of newly built Arch Linux templates, at 18:15 UTC. No template built with it is published yet. maiska merged QubesOS/qubes-doc#1787 (`sec:low`) by hand into `main` and `r4.3` at 16:10 to 16:14 UTC, so GitHub shows it as closed, and doc.qubes-os.org already shows the one-port rules. marmarek also requested changes on the companion fix for installed templates, QubesOS/qubes-core-agent-linux#712, at 18:06 UTC. Seven pages now call #83 or #1787 open or list #1787 under "no reaction yet".

Nothing else in the window changes a page (sources in NOTES.md). marmarek's comment on #1045 concerns a pull request whose review state no page tracks. besendorf's "This is fixed upstream now" on #11425 could not be verified. No judge-queue item, lane verdict, proof folder, retraction, package, bulletin or XSA changed.

## Options

A. UPSTREAM-STATUS.md only: the Arch key row, the #1787 row and the counts.
B. A, plus every other page that now gives a wrong state: the README's Arch key row ("(open)"), advisory 53 (status table and "Fix and upstream"), WORKAROUNDS.md §20 ("Two fix PRs are open."), the folder 02 index ("Fix proposed, not merged"), and the two qubes-doc proof pages that call #1787 open.
C. B, plus a paragraph each for the two merges in the README's 19 December entry, as the previous refreshes did for new maintainer answers.
D. C, plus pages that only name the pull requests without a state: the advisory index's history row for advisory 53, the #83 and one-port proof pages, and the #1045 backport page.

## Trade-offs

- A leaves six pages that call merged fixes open.
- D edits sentences that are still true; the brief says not to touch what nothing changed for.
- C corrects every wrong statement and tells front-page readers that a `sec:high` fix was merged but needs a new template, which changes what they should do (re-key new installs too).

## Categories on UPSTREAM-STATUS.md

- #1787 moves to "Fixed upstream". The fix is on both branches, and the published documentation (latest and R4.3) shows it. The page's own precedent: QubesOS/qubes-builderv2#276 is listed under "Fixed upstream" with "The builder runs from its git tree, so no package release is needed." "Fix merged, not released" doesn't fit, because users already read the fixed page.
- The Arch key stays under "High: fix under review". Its fix has two parts. The part for new builds is merged, but no template built with it is published, and the part for installed templates has changes requested. "Fix merged, not released" would hide that the fix for existing templates is still under review.
- Counts: Fixed upstream 12 to 13, No reaction yet 51 to 50, "Low" 37 to 36, "Low: no reaction yet" 28 to 27. The total stays 104.

## Choice

C. Quotes stay exact. The README and WORKAROUNDS.md say that no template built with #83 is published yet, so new installs of the template still need the re-key steps, which is the one thing that changes what a reader should do. maiska is named without a role, because the only verified facts are the commits and the close (author association CONTRIBUTOR). Every page that gains a dated fix state keeps its existing model line where it stays true, and advisory 53's line names the review of the 19 December state.

Out of scope, with the reason, in SUMMARY.md: #1045 (no page tracks its review), #11425 (claim not verified), #1048 (bot comment only), #921 (not ours), the openQA-pending pull requests (no change), docs/submissions.md (generated).
