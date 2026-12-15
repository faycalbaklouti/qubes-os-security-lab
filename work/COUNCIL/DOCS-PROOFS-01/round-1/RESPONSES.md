# DOCS-PROOFS-01, round 1 (plan): responses

All three critics chose option B with changes. Every point is answered below. "Accepted" names the change to the plan; "rejected" gives the reason and its evidence.

## Claude Opus 5.5

Blocking 1, style-check gate and lab names. Accepted in part. `style-check --kind issue` is run on each of the 26 pages and a FAIL in prose blocks the page. Prose uses role names only, the sentence that names the lab qube is dropped, the `/srv/qubes-lab` sentence on the four issue pages is removed, and the tier reads "Qubes OS 4.3.2 running nested under KVM". Rejected: replacing names inside the existing fenced blocks. The brief for this item says every verbatim block stays byte for byte ("you may fold or move a block, never edit its inside") and exempts such blocks from the checker ("verbatim blocks are exempt; say so where the checker flags one"). So the 16 existing blocks stay as they are, and each checker finding that sits inside one is listed in SUMMARY.md. New excerpts are taken from log lines that carry no lab name wherever such a line shows the result.

Blocking 2, the fact guard. Accepted. The guard now has five parts: (a) the inside of every existing fenced block is byte-identical; (b) every hash, commit id, version and number of the old page is on the new page; (c) every inline-code span of the old page is on the new page, as code or inside a block, or is a named exception in SUMMARY.md; (d) every line of a new excerpt is a byte substring of a log in the same folder; (e) each "Not covered" item and the KSM statement are carried over and ticked off by hand per page. The KSM sentence keeps its note on timing or memory, which is also what the checker needs. The privleap `printf` block with the literal newline stays unchanged under the brief's rule and is noted in SUMMARY.md together with the form the log has.

Non-blocking:
- Short SHAs, full ones folded. Accepted. Full commit ids go into the same fold as the package hashes. Commit links are kept only where the page already had them, because I can't check new commit URLs without API calls.
- Plain-word verdicts in result cells, no sideways scroll at 390 px. Accepted. A script measures every table on the rendered page at 390 px and I look at the four screenshots of each page.
- Reason for the status line and dated events. Accepted. The plan's reason was wrong: a reader on a fixed commit never sees the new line. Final states are written as dated events. Open items get the link and "open on 14 December 2026", the form the tracker's advisories already use ("Upstream (checked 14 December 2026)").
- Scope of the privleap and quBSD pages. Accepted. The privleap page says its runs cover PR head `643255e8`, not the maintainer's commit. The first quBSD #14 page says its head was superseded and links the later record.
- The one limit that changes how the result reads goes into the lead. Accepted.
- Byte counts inside the shared Files list. Accepted. The separate table goes.
- One commit for corrections, one per page. Rejected. The deliverable is one `docs.patch` that the tracker's publisher applies, so I don't control commits. Instead SUMMARY.md lists each corrected statement with the old text, the new text and the source, so each one can be found in the diff.
- D0 findings on the old leads. Accepted. Each lead states the result first, in words, and identifiers move to the excerpt or the table.
- "VM kernel". Accepted for Qubes qubes: "qube kernel" in new prose.
- Review by another family. The prose rounds of this council are that review.

## GPT 6.3 Astra

Blocking:
1. Refresh and pinned links. Accepted, as above.
2. Not every record is a paired run of "the fix". Accepted. Before and after columns are used only where two revisions ran the same steps. The two quBSD #14 records link each other. A replacement commit is named separately with a statement that it was not tested here.
3. Guards would pass with swapped hashes or a reversed result. Accepted. Besides the scripts, every result row is read against its raw log (revision, direction, environment, KSM state, negative results, limits). Statements the logs don't support are corrected from the log and listed in SUMMARY.md.
4. Tables conditional on width, all 26 pages inspected at desktop and 390 px, light and dark, folds open and closed. Accepted.
5. Roles in prose, recorded identifiers in the evidence. Accepted. Boot ids and the FreeBSD host UUID move into the folded block of run identifiers, so the numbers stay on the page.
6. "Commands as run". Accepted. An existing block keeps its own label ("Reproduction commands", "Commands"). No Commands section is added where the page had none; the scripts are linked under Files.
7. Link and publication checks. Accepted. `render_md.py --check` on each file, a script that tests every backticked or linked file name against the folder listing, and `style-check --kind issue` on each final file.

Non-blocking: all accepted. The manifest is called FILES.all in the plan. Titles become a sentence-case observation. The lead is followed by a pointer to the raw logs. The place of each check is said in ordinary words, and a page may hold a unit check and a live run. Excerpts are labelled with their revision and link their source. The fold summary names what it holds. Limits that change the reading stay beside the result. The four issue pages are described as "list the logs without reporting their results", and each log gets one linked entry with what it shows. Each correction gets its own entry in SUMMARY.md with source and date. The comparison of A and B is restated: A fixes the layout with less risk but leaves results and logs in different places on each page. Existing screenshots stay; none is added by default.

## Gemini 4 Neon

Blocking:
1. style-check plan. Accepted. Each page ends with a `Models used:` line built from records: the attribution record of 14 Dec (which model produced each proof folder), the lane summaries where that record is silent, and this council for the review. A step no record names is written as such. Prose loses the internal strings (`/srv/qubes-lab`, the cloud provider's name, lane names, "the judge", bold-label lists, "nested ... lab"). The KSM statement stays on every page that has one, in a sentence that also says no timing or memory figure is claimed, which satisfies both the workspace rule and the checker.
2. Rigid template. Accepted. Option B becomes a shared reading order with optional parts: screenshots stay where they are embedded and large sets are listed with links; a page with several topics keeps one section per topic; a Commands section exists only where the page has a block; a tracker-only page says in its second paragraph that nothing was sent upstream.
3. Phone width. Accepted. Full commit ids, long package names and long paths stay out of tables. A table is kept only if it fits at 390 px; otherwise the content becomes a list or per-case sections. The issue pages use list items.
4. Stale-fact audit and the status line. Accepted. All 26 pages are checked against `docs/submissions.md`, the snapshot, the judge queue notes, `advisories/retracted/` and the folder listing. The cases named by the critic are included (sdwdate#60, the rebased quBSD #14 on the probe page, PR #67 and its issue on the archive page, the installer issue and PR with the maintainer's answer, the missing patch file on the USB keyboard page, and the links for the image converter and the two pdf-converter issues).
5. Guard definition. Accepted. The guard compares the inside of each block and allows a `text` tag on the two fences that have none. Boot ids go into the fold. New excerpts are limited to the lines that decide the result and are screened with the checker.

Non-blocking:
- Slips in the plan. Accepted: 8 tables in 7 files are wider than the desktop view (not 9), the manifest is FILES.all, and the trade-off of A is restated as above.
- Glossary scope. Accepted. Qubes terms replace legacy Qubes terms only. FreeBSD jails and cells and plain KVM VMs keep their names.
- The `printf` newline. It stays and is noted in SUMMARY.md.
- Links for the cited norms: accepted for the plan's record below. American English: rejected for these pages. They belong to our tracker, not to qubes-doc, and the tracker's own prose is British by a wide margin (in its README, advisories, docs and proof pages: "behaviour" 74 to 19, "colour" 22 to 5, "labelled" 16 to 4, "favour" 7 to 0, counted on base commit `9ea40829`). The rewrite keeps the repository's spelling.
- D0 findings on the plan's prose. Accepted for the pages: no "verbatim" as praise, sentences end at a semicolon, at most two code spans per prose sentence where the content allows it, one parenthetical per sentence, no possessive on a program or file.

## Choice

Option B as revised above. Norms cited: https://github.com/QubesOS/qubes-posts/pull/146 (user-facing material at the head), https://github.com/QubesOS/qubes-doc/pull/1589 and https://github.com/QubesOS/qubes-doc/pull/1677 (list or prose where a table renders badly on a phone), https://github.com/QubesOS/qubes-doc/pull/1676 (no duplicated material).
