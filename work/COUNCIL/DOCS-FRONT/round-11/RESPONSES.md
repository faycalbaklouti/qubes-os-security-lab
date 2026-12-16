# Council DOCS-FRONT, round 11: responses

Author of record: `anthropic/claude-opus-5-5`, in the eleventh lane session (from 16 Dec 01:20 UTC) and the twelfth (from 02:36 UTC, after the eleventh ended on provider errors at 02:30 UTC). The round ran on the three pages exactly as `docs.patch` had them before the round (sha256 `afb2e5f8`, `337f2fe3`, `40a8b408`), against base `32b422b2`. Result: `clean (0 open reader points)`.

`git diff --shortstat` against the base: `1228 insertions(+), 184 deletions(-)` after round 10, `1247 insertions(+), 184 deletions(-)` when round 11 started, and `1262 insertions(+), 184 deletions(-)` at the end. The 15 added lines all come from corrections made after the round (last section). In the README, five table rows (four reports and QSB-130) and five link definitions arrived, and the two lines of the old QSB-130 paragraph went. The index gained one table row and five link definitions, and SECURITY.md one table row. The cuts and the answer-6 deletions changed lines but added none.

## Before the round

The pages started from round 10's cut texts with the restorations recorded in `round-10/RESPONSES.md`. Round-10 index cut 9 was taken in part (the deletion of "of this folder") and cut 13 was declined, both only for D0 warnings. Round 11's critic proposed the same two edits again as index cuts 5 and 8, and both are now taken (see the index section).

The tracker had moved 17 commits past the base. These made statements on the pages wrong or incomplete, and they were corrected before the round:

- Folder `02` held 72 reports, not 69. `77-LOW`, `78-LOW` and `79-LOW-UPSTREAM` were added on 16 December between 00:34 and 00:48 UTC (commits `0b6d415f`, `105d9c32`, `30df593d`).
- The README says that the advisory index lists every report, so the index got links to the three new reports.
- The index count of reports added after the instruction-pointer runs went from 19 to 22, because none of the three links such a check.
- The README "Recent changes" section got a 16 December entry, one row per new report, from each report's lead, table and fix-state section.
- The OpenBSD row of the 15 December table now says that this audit reported the missing errata fix as `Nio692001/qubes-bsd-guests#1` on 15 December. The issue was opened at 22:27 UTC (GitHub snapshot of 00:55 UTC, `docs/submissions.md` of 00:56 UTC).

## How the cuts were taken

The rule comes from `council.py`'s next step for the author and from the orchestrator's note for this round. Take each cut text as the page, and restore only a required fact that a cut removed: a number, a fix state, an evidence tier, a caveat or a command. Also delete the sentences the reader quoted in answer 6 unless they hold such a fact. A cut that makes a sentence false or breaks it is repaired with the smallest change. A new D0 warning is no reason to decline a cut, so each such warning is answered in `SUMMARY.md`. The eleventh session had declined README cut 10 in part and index cuts 5, 8 and 9 for D0 warnings only, and the twelfth session took all four as written.

## README.md

GPT 6.3 Astra proposed 30 cuts, and `council.py` applied 29. Applying the parsed list to the round's input reproduces `cut-README.md` byte for byte. Cut 30 didn't match, because the critic escaped the quotes of "still apply", so the sentence "All of these "still apply" results are apply-only checks." stays. It gives the evidence tier of the package record.

All 29 applied cuts are taken as written, cut 10 included. These were checked against the page before they were taken:

- 2: the headings of sections 1b and 1c give both dates.
- 6: "dom0's title bar and colored frame identify the qube" keeps who draws the frame and what it is for. Unlike the rejected round-10 cut, it doesn't make dom0 the one who identifies the qube.
- 10: "still in `current-testing` and `security-testing`, not `current`" keeps the fix state. It adds a W11 warning (three code names), answered in `SUMMARY.md`.
- 16: the two sentences before it name the paranoid-mode restore and the later `qubesctl` run for the target, which is the precondition.
- 20: the heading of section 2 ends in "(ranked)".
- 22: the heading gives the date and names the community audits.
- 25: the opening of section 2 lists the three requirements of folder `01`.

Cuts 2 and 20 left a single trailing space at the end of a paragraph, which was removed.

Reader, GPT 6.3 Astra. Answer 1 restates the page as "the public record of an independent security audit of Qubes OS 4.3.2" that "ranks eleven findings reproduced on running systems, explains which fixes users can install, and links to evidence, workarounds and upstream submissions". That is the gate for tracker pages, so the README passes. Answer 3 says that what changed against the previous README is not stated. A current-state page doesn't carry that.

Answer 5 has three points:

- Whether package availability and upstream status match their sources: the issue and PR states were checked against the GitHub snapshot of 16 Dec 01:58 UTC, and no item on the pages changed state. The Xen repository state of 16 December comes from the fix-state log of report 80 (01:16 UTC).
- How the eleven were selected, and why some default-install findings sit outside the ranking: the opening of section 2 gives the three requirements of folder `01`, and the precedent mapping explains why some reports that meet them stayed in folder `02`. One sentence near the ranked table would answer it where the question arises. That is new text, so it is a follow-up.
- Whether "verified" is easy to tell from "tested end to end": the opening defines both terms, so there is no change.

Answer 6 quotes 35 sentences. Five of them hold no fact of their own and only point elsewhere, so they are deleted:

- "Each linked advisory lists the commits, measurements and test counts."
- "Each linked advisory lists the commits, versions and test counts."
- "The package record below gives the exact builds."
- "Those pages retain the refuted and downgraded claims."
- "[Section 1a](#1a-official-qubes-updates-for-issues-listed-here) has their details."

The other 30 stay, because each holds a review state ("Dual review, round 3: 8/8 PASS.", "Code review: 18/18 PASS in round 2, after round 1 found 4 patches needing changes."), an evidence tier ("All 33 Xen driver files were read line by line."), a count or date ("All 238 repositories were audited.", "The 405 verified patch files of 10 December are in `patches/verified/`"), a fix or issue state ("The DoS-only XSA-547 follows Linux `stable`.", the closing dates of `#11315` and `#11328`), the provenance of a bulletin (QSB-127 signed again on 7 December, both bulletins checked at `61a418d387ff`) or a placement fact (`04-MEDIUM` keeps its path, the title-bar issue moved to folder `01` after live Trace 42).

## SECURITY.md

GPT 6.3 Astra returned only its preamble, with no edits, so `council.py` moved on, as in round 10. Gemini 4 Neon proposed one DELETE, and `council.py` applied it. Applying it to the round's input reproduces `cut-SECURITY.md` byte for byte.

Taken: the deletion of "There is no confidentiality guarantee for any finding of this audit." The opening says "None of it is confidential", and the sentence before it in the note says that all vulnerability information in the repository has likely already been exposed to the AI providers. The deletion left a trailing space, which was removed.

Reader, Gemini 4 Neon. Answer 1 restates the page as the security and publication policy page: it says that everything is published openly because the audit ran on third-party AI services, and it points readers to the indexes, withdrawn patches, refuted claims and the official bulletins that take precedence. Answers 2 to 4 are "not stated", because the page is a policy page, not a change description. Tracker pages are gated on answer 1 only.

Answer 5 has six points:

1. The anchor `README.md#1a-official-qubes-updates-for-issues-listed-here` exists in the new README (`### 1a. Official Qubes updates for issues listed here`). The reader compared it with the README of the base. The `render_md.py --check` run on the final pages found 0 errors.
2. The footer credits cuts to Gemini 4 Neon, while the rules say that Gemini models never write user-facing docs. Neon's cuts on this page were deletions only: one in this round, four in round 10. Claude Opus 5.5 checked each deletion before taking it, and no word on the page was written by a Gemini model. The footer names the step as it happened. `SUMMARY.md` flags this for the orchestrator.
3. Neither "Where to start" nor "Evidence levels" links `proofs/README.md`. Adding a row would be new text, so it is a follow-up. The README links `proofs/` in its opening.
4. The sentence names the inventory of 11 December with its JSON snapshot of 10 December, and the newer count of 14 December at the top of the tracker page. That is what `verification/maintainer-triage/README.md` holds. Mailing-list reports are listed in the submission manifest. Naming them here is a follow-up.
5. "Withdrawn patches" describes what `patches/WITHDRAWN.md` marks. That file last changed on 10 December and lists neither the `@dispvm` source-rule patch of advisory 20 nor a bridge-device patch (`grep -c` on tracker `main`: 0 and 0). The README records the `@dispvm` withdrawal. Bringing `WITHDRAWN.md` up to date is a follow-up for its owner.
6. The bare numbers `#9717` and `#11308` left with the answer-6 deletion below. `#11315`, `#11316` and `#11328` stay in the bulletin table as the base had them. Linking them is a follow-up.

Answer 6 quotes 11 sentences. Three hold no fact of their own, so they are deleted:

- "Three pages keep live Qubes OS 4.3.2 tests apart from source-bound compiler and sanitizer proofs: the workaround index, the reproducers and the verified patch suite." All three links stay in the "Where to start" table.
- "The same page lists the repaired patches that are back in `patches/`."
- "For linked issues that this audit did not open, such as `#9717` and `#11308`, follow the links in the tracker."

The other eight stay. The embargo sentence is the page's only reason for publishing everything. The three trace sentences give evidence tiers. The sentence on the 18 bundles gives a fix status. The sentence on the drafts says which suite replaces them. The submissions-page sentence is the only one that gives the scope of that record, every issue and pull request with its state. The maintainer-tracker sentence gives its dates.

## advisories/README.md

GPT 6.3 Astra proposed 34 cuts, and `council.py` applied all 34. Applying the parsed list to the round's input reproduces `cut-advisories-README.md` byte for byte.

Taken as written: cuts 1 to 6, 8 to 12 and 14 to 34. These were checked against the page before they were taken:

- 5 ("Placement reflects this repository's criteria, not Qubes' assessment") is the same edit as round-10 cut 9. It keeps the distinction and its example, and adds a W12 warning.
- 8 merges the three sentences about passwordless root into one and keeps every fact and the rule itself. It is the same edit as round-10 cut 13, and adds a W11 warning.
- 9 keeps the four forum topics, their methods and Trace 45, and adds an S11 warning (three parentheses).
- 17 ("remain verified" to "are verified"): the section heading, "Withdrawn claims, and the source bugs that remain", still says that they remain.
- 27: the sentence after it names both reviewers and their verdicts.
- 29: the next three sentences give each environment and its trace.

Cut 24 left a trailing space, which was removed.

Cut 7 was repaired. Its deletion of ", which share the number 67," also removed the comma between the second and third report links, so "[67-MEDIUM-OPTIN] [69-LOW-OPTIN]" ran together. The list has that comma again.

Cut 13 was corrected after the round. "The seven retracted advisories remain unchanged" is no longer true: tracker commit `2a23142c` (16 Dec 00:33 UTC) rewrote all seven retracted pages, and `advisories/retracted/README.md` (line 3) now links their wording before that rewrite at `32f9e19e`. The sentence now reads "The seven retracted advisories are: ...".

Reader, GPT 6.3 Astra. Answer 1 restates the page as "an index of an independent security audit of Qubes OS 4.3.2" that "directs users to official updates and tested workarounds, distinguishes live findings from modeled results, and records which earlier claims the audit withdrew". Answer 3 says that what changed is not stated, which a current-state page doesn't carry.

Answer 5 has three points:

- Why `06` appears among both the active and the retracted reports: two reports share the number. Explaining that is a follow-up.
- Whether the limits of the instruction-pointer results stand out: the section names the reports without a check (now 26) and the earlier model-only results.
- Whether users can tell which fixes have shipped: the folder-01 table says what was shown live, and the ranked overview gives the fix state per row. A fix-state column here is a follow-up.

Answer 6 quotes eight sentences. Two are deleted, "XSA-546 credits Jiwoo Kim, and XSA-544 lists no credit." and "XSA-544 says its issue "was disclosed in public" and XSA-546 that its issue "was (also) reported in public"." README section 1a, which the index links, holds both in the same words. The other six stay:

- The lists of 15 and 16 December are the index's only links to those twelve reports, and the README says that the index lists every report.
- The sentence on `M1` to `M12` gives the number of mechanisms and links the suite and the ledger.
- The Xen mapping gives the fix state of four patches.
- The two footer lines are the AI disclosure, which always stays.

## After the round, not seen by a critic

1. XSA-552. In README section 2 (the source-fixes row) and in the index's Xen section, one sentence follows the XSA list: "XSA-552 of 15 December fixes the race that `11327-02` fixes", with a link to the retracted page `00c`. The source is `RETRACTED-00c-...md`, line 41. Without the sentence, the list implied that no Xen advisory covers `11327-02`.
2. The retracted sentence of the index, as described under cut 13.
3. Four reports arrived on 16 December after the round's input: `66-MEDIUM` (tracker commit `2cb48f3b1`, 02:18 UTC), and `80-HIGH-UPSTREAM`, `81-HIGH-UPSTREAM` and `82-LOW-OPTIN-UPSTREAM` (commit `fae166efb`, 02:24 UTC). Tracker `main` at `538c83c0` (02:34 UTC) has 76 reports in folder `02`. So the README link table and the index folder table now say 76 instead of 72. The index's 16 December list names seven reports. Its count of reports without an instruction-pointer check went from 22 to 26, "the twelve reports of 15 and 16 December in folder `02`", because none of the four links such a check. The README's 16 December table got one row per new report, from each report's lead, table and fix-state section, and its opening now says "seven reports".
4. QSB-130. Reports 80 and 81 describe XSA-537 and XSA-538, so "Neither is reported here" in the README and "neither reported here" in the index were no longer true. SECURITY.md's "Four Qubes Security Bulletins cover issues that this repository also describes" was wrong for the same reason. QSB-130 now has a row in all three bulletin tables, and README section 1a says "All five bulletins". Its steps give the Xen threshold of QSB-130 (`4.19.6-8`) and the repository state of 16 December. On that day 4.19.6-8 was in both testing repositories and `current` still had 4.19.6-7, from the fix-state log of report 80. The steps also give the Anti Evil Maid reseal that QSB-130 asks for. The README precedent mapping names QSB-130 too. Sources: QSB-130 (`qubes-secpack` `main`, read on 16 December: "All supported Qubes OS releases are affected", "Xen packages, version 4.19.6-8", "XSA-538 affects only AMD systems") and reports 80 and 81.

The last tracker check ran at `f1f19405b` (16 Dec 03:14 UTC). The commits after `538c83c0` add proofs and an ops sync only, and change no count.
