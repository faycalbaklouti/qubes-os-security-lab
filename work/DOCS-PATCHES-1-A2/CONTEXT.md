# Fact sheet for the council: DOCS-PATCHES-1-A2

What this is: a rewrite of 23 user-facing pages of the public audit tracker github.com/faycalbaklouti/qubes-os-security-lab, the notes next to the patch files in `patches/` and `patches/verified/`. The user asked for better prose and a clearer rendered page. They are tracker pages, not upstream PRs or issues.

Rules the rewrite follows (please judge against them):

1. Every fact stays: numbers, versions, dates, verdicts, commands, link targets. Verbatim trace and log blocks are copied byte for byte from the base by script; only their fold and position changed. Style findings inside those blocks (lab paths in test output) are exempt.
2. Out-of-date states were corrected only from sources in the tracker: docs/submissions.md (every issue and PR of the audit, 18 December 2026), the retracted-reports index, the root README bulletin table (QSB-126 to QSB-130), the 04-MEDIUM advisory (gui-daemon 4.3.20 reached current on 16 December), and the folder listings (file counts). Upstream PRs are named only where the PR title and commits match the patch; otherwise the text says "related" or lists the items this audit opened in that repository.
3. No lab host names, cloud provider names, lab paths or internal lane names in prose. Lab paths were replaced by the published copies (audit/phase1, audit/phase2) or by "stayed on the lab host and are not in this repository".
4. Model names appear only in folds ("Review records") and in the closing model line, as the tracker's publication checker requires. Internal audit IDs of the forms M4-01 and W2-5-05 were replaced by their public issue or a plain description; finding IDs that other tracker pages use as keys (H10-01, 11327-01, F1..F9) stay.
5. Each page ends with "Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra." and "Written with AI assistance.", as on the sibling pages already rewritten in this tracker.
6. Wide tables that scrolled sideways (several even on desktop) were turned into sections, lists or two-column tables; measured at 390 px and 1280 px, no table scrolls on any of the 23 pages.

The screenshots attached show the README and WITHDRAWN pages before and after, at desktop width.
