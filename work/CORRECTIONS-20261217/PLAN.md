# CORRECTIONS-20261217 plan

Problem: three tracker advisory pages and one of our GitHub issues were reported as behind the facts (brief of 17 Dec). The pages are user-facing, so only the lines that the facts made wrong change, and nothing is renamed or rewritten beyond them.

## Decisions

1. Page 87 (qubes-ansible). The brief names the "Not reported" line. QubesOS/qubes-ansible#60 also made other lines of the page wrong: the revised patch was tested end to end after a real paranoid restore (the page said it "awaits end-to-end testing and is unpublished", and listed both the restore and the revised patch as untested), the restored qube read an inventory variable (the page said theft of variables wasn't confirmed), and the pull request is tagged `sec:low` while the page said `sec:mid` "as the Salt twin". Options: (a) change only the Upstream row, leaving the page contradicting the PR it now links; (b) change every line the PR's published proof contradicts, keeping the page's structure, rank and file name. Chosen: (b). The rank in the file name (MEDIUM) stays; the Classification row states both tags.
2. Page 67 (xenvbd). Besides the Upstream row, the Fix row and the Fix section said the three checks were never built or tested and listed a second check ("refuse a sector size above the page size") that the tested reference change and the upstream report don't contain. Chosen: replace those lines with the reference change as the proof README and the report describe it. The "Affected versions" caveat (which commit <public-ip> was built from wasn't checked) stays, because no record shows that check; the mail states it as fact, which goes to SUMMARY.md as a follow-up.
3. Page 34 (Whonix). The page has no upstream row; add one table row linking onion-grater#15 and #16, saying which finding they cover and that #16 differs from the page's own patch. The page's 18 existing style-check failures are in text this lane doesn't touch; a rewrite is for the documentation refresh lane.
4. mirage/qubes-mirage-firewall#238. The live body (sha256 9f8ac17b..., last edited 2026-12-16T08:07:31Z by queue item RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238) already points item 1 at palainp's open #243 and no longer mentions #242 or an "Update (12 Dec)" line. The brief's note came from SEC-GROUNDS-20261214 (14 Dec). Another edit would duplicate a done item, so none is written or queued.

## Checks

style-check `--kind issue` on each page (no new FAIL or WARN), render_md.py `--check` and screenshots (desktop and phone, light and dark), one council prose round on docs.patch with FACTS.md as the fact sheet.
