# DOCS-FRONT plan: README.md, SECURITY.md, advisories/README.md

Base commit: 32f9e19e33e29ddfcbb71f709588856293f0bab7 (tracker `main`, 14 Dec 2026 19:14 UTC).

## Problem

The tracker's front page is 132 KB in 174 lines. A visitor scrolls past a 1.8 KB sentence and six boxes before the first ranked table, and each table row is 1.2 to 2.7 KB in five columns. The page is 39,361 px tall on a desktop and 60,029 px on a phone, and `render_md.py --check` reports 3 errors (two dead anchors, one table wider than the page). SECURITY.md and advisories/README.md have the same faults on a smaller scale: bold-labelled bullet walls, 1.5 to 3 KB table cells and paragraphs, and one stale count.

## Options for the README

A. Keep every sentence in place and only fix the prose (split sentences, drop bold labels and dashes). No fact can be lost. The page stays about 130 KB, and the first table still starts after two screens.

B. Front page first, detail by reference. A three-sentence lead, then the ranked table. Each row says what breaks and for whom, what was and was not shown, how it was proven, and links the advisory and the fix. Detail that a linked page already carries (upstream chronology in an advisory, the precedent table in the folder 02 index, lists of sub-fixes) is left to that page. Detail that only the README holds stays in the README, folded in `<details>` with a summary that says what is inside. A script checks every number, version, hash, quoted string, code span and link target of the old file: each must be in the new file or on a page linked from the same row or section.

C. A bare index: titles and links only, everything else on the linked pages. Shortest page, but it would drop the caveats ("lab-assisted", "crash only", "not shown live") from the first place readers look, and README-only facts would need new files.

## Trade-offs

A is safe and fails the task (first screen, phone tables). C reads fastest and loses the limits of each claim on the page most people read; the claim bar says impact is never stated without them. B costs the most checking: it needs the per-row fact check and a reading of each linked page where a row is shortened.

## Choice: B

Evidence for what the readers of this page prefer:
- Marek, 14 Dec (Matrix status room): "AI-assisted is one thing, but unfiltered LLM output is another". Ben on qubes-core-admin#905: AI "tends to generate very verbose descriptions".
- qubes-doc reviewers: "we prefer not to duplicate material available elsewhere" (qubes-doc#1676); "The user facing material should be at the head" (qubes-posts#146); a list or prose where a table renders badly on mobile (qubes-doc#1589, #1677).
- QSBs put user action and the effect first and code detail last, and scale severity by the effect and its limits, never by adjectives (`references/security-writing.md`).
- The workspace rule for this page: it opens with ranked tables, most important real issues first, showing how it was proven, plain-English impact, advisory and verified fix.

## Decisions

1. Ranked tables use three columns: rank, "impact and how it was proven", "advisory and verified fix". Test render at 390 px: five and four columns scroll sideways, three fit. All four required pieces stay in every row. Ranks 1 to 11 keep their numbers, because other pages cite them.
2. Order of the README: lead (what this is, not official, what to install), section 1 ranked table, official Qubes updates with the "Am I affected / Fix / Verify" commands in one table, 1b and 1c (headings kept: WORKAROUNDS.md links `#1c-...`), section 2 as a compact table, the 11 and 12 December sub-sections, a short bulletin-precedent summary that points to the full table in the folder 02 index, the instruction-pointer summary with its five-path table, section 3 as an index table. The two "New" boxes become a short dated "Recent changes" list. The lab package chronicle and the review attribution (13 KB, README-only detail) are folded, re-paragraphed by date, facts unchanged.
3. SECURITY.md: one lead (nothing here is confidential, nothing here is an official bulletin), then short sections: why it is public, where to start (table), how to read the evidence, withdrawn patches, upstream reports, refuted claims, credentials, official bulletins first. The provider list and every number stay.
4. advisories/README.md: lead, a four-row folder table with short cells and report counts, one short section per folder for what the cells held, bulletins that match (table), retracted chains and what remains (table), instruction-pointer checks, then the dated status changes, one fold per date with a summary line.
5. Terms follow the Qubes glossary in new prose (qube, net qube, disposable, dom0); identifiers, file names, severity labels in file names, quotes and commands stay byte for byte. No emoji, no bold-labelled bullets, no dash chains. No lab host names, lane names or internal finding IDs are added; internal IDs already in the text stay only where a linked file name or patch name needs them.
6. Facts corrected from the sources (each cited in SUMMARY.md): folder 02 holds 64 reports, not 57 (directory at base); qubes-issues#11391 is closed as completed (docs/submissions.md); dead anchors fixed to the headings that exist at base. Checked and kept: no bulletin after QSB-129 (qubes-secpack `808dbca8`, QSB-130 gives 404), `#11404` and `#11406` carry the `security` label, the ten 12 December items are open (snapshot 14 Dec 19:17 UTC). qubes-issues#11414 and qubes-core-admin#1033 were closed on 14 Dec and are not added.
7. Not done: no file renamed, moved or added; no new finding, rank or severity; verbatim blocks untouched.

## Changes after round 1 (added 15 Dec 2026, ninth session)

- Decision 1: the ranked tables have two columns, not three. The rank moved into the bold title of the first cell, and the fix status follows the title in italics, so a phone reader sees both first (round 5, the arbiter answers of Astra and Neon; round-5 RESPONSES.md, point 11).
- Decision 6: later checks changed three of its facts. QSB-130 came out on 15 Dec (qubes-secpack `main` `030c4f22`). qubes-issues#11391 was reopened on 15 Dec. Folder `02` has 69 reports and a folder `04` exists since 15 Dec (tracker `main` `6ba87e62`). SUMMARY.md lists every corrected fact with its source.
- Decision 4: the advisory index has a five-row folder table, because folder `04` was added.
