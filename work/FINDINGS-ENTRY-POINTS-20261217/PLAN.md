# PLAN: tracker pages for the 17 Dec entry-point wave

Problem: six audit areas (finder plus verifier each) produced two security findings, a dozen bugs without security impact, duplicates and refuted claims. Every one has to be published in the tracker, and the two security findings need advisory pages once their proof folders are in the tracker.

Options for the audit page:
1. One page per area (six pages). Easy to write, but a reader has to open six pages to see the two security results, and the counts are split.
2. One audit page with a results table of every finding, a counts table per area, a section per area, then duplicates, refuted claims, clean checks and gaps. This is the shape of the existing `docs/audits/dom0-core-and-xen-notes-2026-12-13.md`.
3. One short page with only the results table and links to the lane records. The records are not public (the tracker mirror leaves out `*.log`), so readers couldn't check any claim.

Choice: option 2, the tracker's own pattern for multi-area audit notes. Live results quote their decisive lines in folds, with role names for qubes, because the raw logs aren't published.

Advisory pages: only L1 (limited GUI domain) has its proof folder at origin/main (`8ad86e9a`), so it gets `advisories/02-outside-threat-model-worth-fixing/92-LOW-OPTIN-limited-gui-domain-can-assign-dom0-pci-devices.md`, named and laid out like its neighbours 84 and 89 (sec:low, opt-in). FINDING-02 (R4.4 `@releaseDomain`) has no proof folder yet, so the audit page lists it as confirmed and in preparation, and SUMMARY.md says its advisory page is still owed.

Kept out on purpose: lab host names, qube names from shared hosts, lane and finding IDs, harness details beyond what a reader needs, and the GUI screenshot (binary, not part of a text patch).
