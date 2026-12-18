# DOCS-PROOFS-12-A2: plan for 15 proof READMEs

## Problem

Fifteen proof pages of the tracker (three shaker PRs, a v4l2loopback PR, the Devuan template mail, nine Xen staging patches on one page, five Xen hypervisor or toolstack findings, one Windows PV driver patch) are linked from upstream PRs and mails, usually at a fixed commit. A reader arrives to check one claim. Today the pages open with function names instead of the effect, carry lane IDs and lab qube names, use bold-label lists and dashes, and 14 of 15 have tables that scroll sideways on a phone (147 to 1061 px; three also on desktop). Several statements are out of date: shaker#38 has a new signed head with the tested tree, shaker#36 and v4l2loopback#685 now link newer records, most Xen RFC patches were held after the Xen Project said on 15 Dec it can't take patches without a real person's sign-off, four bugs went to the Xen security team as reports without a patch on 16 Dec, one bug became XSA-552, and xenvif's maintainer answered on 16 Dec.

## Options

A. Fix the checker failures and add a status line, keep the rest.
B. Rewrite each page in the shape the sibling rewrites of 18 Dec use (DOCS-PROOFS-01..05-A2): what was shown first, then where the upstream item stands and whether this page is its current record, then the result table, how it was run, environment, what was not covered, files, the model line.
C. Like B, but merge pages that now have newer records into those records.

## Trade-offs

- A leaves the walls of identifiers and the wide tables, which the user asked to fix.
- B changes every page but keeps file names, folders and every fact; there are no incoming `#anchor` links into these pages (checked), so headings can change.
- C would change what upstream permalinks lead readers to expect and drops the dated record of the earlier runs.

## Choice: B

- Lead: one or two plain sentences on what breaks, who can trigger it, what was shown and on what build. Security grounds in the lead for the items reported as security issues (shaker#36, the four Xen reports of 16 Dec).
- Status paragraph from today's sources, each cited in SUMMARY.md: GitHub snapshot of 18 Dec 04:40 UTC, the posting queue's done and held notes, `advisories/UPSTREAM-STATUS.md` (checked 18 Dec 02:13 UTC), the list archives (hpet msg00936, PoD msg00937, Stefano Stabellini msg01088).
- Tables narrowed for 390 px: long commands and hashes move under the table, as byte-identical code or a fenced block.
- Verbatim blocks stay byte for byte. The `<!-- models: ... -->` sections stay byte for byte; the closing `Models used:` line and `Written with AI assistance.` go after them (the checker wants the model line last).
- Lab qube names leave the prose; logs and verbatim command blocks keep them, and the prose gives the name suffix to match them.
- Model lines name only what the records say (queue notes, lane summaries, attribution file); the rest is "not recorded".
- Checks: a fact guard against `main` (fences, models sections, numbers, hashes, code spans, URLs, relative links), `render_md.py --check`, table widths at 390 px, `style-check --kind issue` (`--sec` on the shaker#36 page), renders at desktop and phone.

Evidence for readers' preference: the sibling rewrites applied on 18 Dec in the same shape; unman, "The user facing material should be at the head" (QubesOS/qubes-posts#146); lists or prose where a table renders badly on mobile (QubesOS/qubes-doc#1589).
