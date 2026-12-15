# Plan: rewrite 26 proof pages of the audit tracker

Item DOCS-PROOFS-02, repository `faycalbaklouti/qubes-os-security-lab` (our own tracker), base commit `57913c40`. Author: Claude Fable 5.2. The files are the 26 `proofs/<owner>__<repo>__<topic>/README.md` pages in FILES.all.txt. Nothing goes to another project. The result is one `docs.patch` that the tracker's publisher applies.

## Problem

Upstream issues, PRs and mails link these pages, mostly at a fixed commit, and a reader arrives wanting to check one claim fast. Today the pages read as lab notes. Measured on the base commit: 31 of 34 tables scroll sideways at phone width (the text column is 324 px wide at 390 px) and 2 at desktop width, every page fails `style-check --kind issue`, and twelve statements are out of date or point at files that are not there.

## Options

A. Light edit. Keep each page's structure and repair sentences, links and the tables that overflow.

B. One reading order for all 26 pages, with parts left out where a page has nothing for them:
1. Title: the upstream item and what the page shows, in sentence case. File names stay.
2. Lead of two to four short sentences. The observation comes first, in words. Then where it ran, in ordinary words (a bare-metal Qubes OS 4.3.2 system, Qubes OS 4.3.2 running nested under KVM, a container). Then the one limit that changes how the result reads.
3. One line on the upstream state, written as a dated event, and one line that links the raw logs.
4. `## Result`. A table stays only if it fits in 324 px: at most three columns, short plain-word cells. Before and after columns only where two revisions ran the same steps. The log lines that decide the result follow in a fenced `text` block, copied from the linked log.
5. `## What was tested`: revisions, packages, environment. Full commit ids and package hashes go into one fold whose summary says so.
6. A commands section only where the page already has a command block. Existing fenced blocks stay byte for byte and keep their label.
7. `## Not covered`, every item carried over.
8. `## Files`: each file linked, with one line on what it shows.
9. The model line and the disclosure line, as on the pages added on 14 December (`proofs/QubesOS__qubes-core-qrexec__263`).

C. B, plus longer log excerpts and screenshots on every page.

## Trade-offs

- A changes the fewest facts by accident. It leaves results, versions and logs in a different place on each page, and wide comparison tables cannot be made to fit a phone without restructuring.
- B has a large diff. Six guards cover it: (a) the inside of every existing fenced block is byte-identical; (b) every hash, commit id, version and number of the old page is on the new page; (c) every inline-code span of the old page is on the new page, as code or inside a block, or is a named exception in SUMMARY.md; (d) every line of a new excerpt is a byte substring of a file in the same folder; (e) every "Not covered" item and the KSM statement is ticked off by hand per page; (f) every result row is read against its raw log for revision, direction and environment.
- C repeats logs that are one click away, and a copy can drift from its log.

## Decisions for the critics

1. Upstream state as dated events from named sources (`docs/submissions.md`, the snapshot of our open items of 14 December 19:17 UTC, the judge queue notes, upstream git). Final states read "merged on 14 December 2026". Open items read "open on 14 December 2026".
2. Four fixes were never sent upstream (the USB port lock for qubes-issues#11120, the two audio fixes for qubes-issues#10313 and #10960, the builder publish fixes). Their pages say so in the second paragraph with the reason. Two of them call the patch "the PR" today.
3. qubes-builderv2#273: the page says the maintainers wrote their own fix (commit `b462830d` in pull request 275, "Supersedes QubesOS/qubes-builderv2#273") and closed qubes-issues#11391, and that this page tested #273, not that commit.
4. Lab qube names leave the prose, which names qubes by role. Existing fenced command blocks keep them (two pages). Output quoted inline in table cells moves into excerpts copied from the logs. Each checker hit inside such verbatim text is listed in SUMMARY.md. The alternative, renaming qubes inside commands and output, would make the page differ from its logs.
5. Test tier and KSM state stay on every page, next to any timing or memory figure the page reports. Where a page reports none, the sentence says so.
6. The model line comes from the attribution record of 14 December (which lane produced each proof folder, with message counts per model) and from lane summaries. A step no record names is written as such. Review names the critics of this council. Text is Claude Fable 5.2. Seven pages were produced by lanes that ran on Gemini 4 Carbon; this rewrite replaces their text.
7. Two wording changes a security-kind review asked for, each quoted from its record: on the split-ssh option-file page "Not a qube-isolation break" becomes "The client is already allowed to use the key; it loses the restrictions the user configured", and on the #543 page the "Not covered" line becomes "Not tried: a restore with a modified restore disposable." (the old line contradicts the test above it, whose backup carried the tag).
8. Other corrections, each listed in SUMMARY.md with old text, new text and source: builder-rpm#161 merged on 14 December; the split-ssh filter page names a `comment.md` and a side-finding log that are not in the tracker (the comment was posted on qubes-issues#1962, the side finding has its own page); the option-file page lists a `build/` folder that was never published; #540 and #541 quote titles that have since changed; the split-gpg page points at a summary that is not public.
9. Qubes glossary terms in new prose (qube, app qube, template, disposable, net qube). Identifiers and recorded output keep their spelling. Spelling follows the tracker's own pages.

## Sample lead (core-admin-addon-whonix#32)

Before: "I built `qubes-core-admin-addon-whonix` as Fedora 41 dom0 RPMs from base `cc2b3689` and PR head `94a3dc3d`, installed each in a Qubes OS 4.3.2 dom0 with `America/New_York` configured as the dom0 timezone, and tested Whonix and Fedora qubes against both builds."

After: "With the base package, a Whonix qube can read the dom0 timezone from QubesDB. With the package built from the pull request the read fails in Whonix-Workstation and Whonix-Gateway qubes, and a Fedora qube still gets the timezone. Both packages were installed in turn in the dom0 of Qubes OS 4.3.2 running nested under KVM. A fresh `qvm-template install` of a Whonix template was not repeated."

## Which option the owner would prefer

B. The owner asked for "better prose and visual design for clarity of the rendered markdown", for a lead that says "what was shown and where the raw logs are", and for tables "narrow enough for a phone". The council round on the sibling item DOCS-PROOFS-01 chose B with a shared reading order and optional parts, and this plan starts from its accepted answers. The Qubes documentation norms agree: "The user facing material should be at the head" (https://github.com/QubesOS/qubes-posts/pull/146), a list or prose where a table renders badly on a phone (https://github.com/QubesOS/qubes-doc/pull/1589, https://github.com/QubesOS/qubes-doc/pull/1677), and no duplicated material (https://github.com/QubesOS/qubes-doc/pull/1676).

## Checks before the patch is handed over

`render_md.py --check` and the four screenshots of every page, looked at with folds closed and open; a script that measures every table at 390 px and 1280 px; a script that tests every linked or named file against the folder; `style-check --kind issue` on every page; prose rounds of this council on the combined diff.

## Choice

Option B, as revised by council round 1 (14 December 2026; GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 all chose B with changes; answers in `round-1/RESPONSES.md`). The changes to the plan above:

- Lab qube names become role names everywhere on a page, also in the two hand-written command blocks and in log excerpts. One sentence per page says the raw logs keep the shared machine's names and tells them apart by suffix. Guards (a) and (d) compare after that recorded substitution. No `style-check` FAIL on any of the 26 pages is a hand-over gate.
- Guard (d): an excerpt is complete lines, in order, of the one linked log, with gaps marked `[...]`. Guards (b) and (c) allow a named exception with old text, new text and source. Boot ids leave the pages and stay in the logs.
- The reading order gains `## Regression checks` (what still works, clean-up state) and a place for unit, lint and CI results.
- The lead states the observation in terms of what the change is meant to do and names each build exactly. A page behind a `sec` item states the attacker, the boundary, the precondition and what was shown.
- Model line: finding, patch and review from the attribution record of the upstream item, verification from the lane that produced the folder, then "text by Claude Fable 5.2, text review by" this council's critics. Unrecorded steps that happened say so; steps with no record that they happened are left out.
- Upstream state is a dated event with a direct link; internal sources appear only in SUMMARY.md. The reason an unsent fix stayed in the tracker is given in plain words.
- KSM is stated as the page or its logs record it, in a sentence that also says whether timing or memory is measured.
- The layout script measures tables, other elements and the page at 390 px and 1280 px with folds closed and open.
- Kept against a critic: the sentence "Not tried: a restore with a modified restore disposable." on the #543 page (a pending upstream edit names this exact text), and the tracker's British spelling.
