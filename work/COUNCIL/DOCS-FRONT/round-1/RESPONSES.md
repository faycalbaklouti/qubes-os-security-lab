# DOCS-FRONT round 1 (plan): responses

Written 15 Dec 2026 by anthropic/claude-opus-5-5 (writer gate; Fable 5.2 access is constrained), answering the critiques of openai/gpt-6.3-astra and anthropic/claude-opus-5-5 on PLAN.md. Both Gemini critics failed in this round (empty answers), so it had two valid critiques. The drafts written after this round by Claude Fable 5.2 (14 Dec) and Claude Fable 5.1 (15 Dec) already applied most points; the evidence for each answer is from this session's checks (scripts in aws2:/srv/lanes/DOCS-FRONT/scratch/, outputs in the lane SUMMARY.md).

## openai/gpt-6.3-astra

| Point | Outcome | Change or reason |
|---|---|---|
| B1 preservation check contradicts the corrections | accepted | The check runs in two classes (see Opus B1). Deliberate corrections and removals are listed in SUMMARY.md with their sources: folder 02 count 64 (report files in the folder at base), #11391 closed as completed (docs/submissions.md), no dead anchor left (tree-wide check: 0 links into the three pages broken, at base or now). Shortened claims were compared with the base row by row for limit words, and every flagged row was read side by side. |
| B2 rows must keep security grounds and fix status | accepted | Each section 1 row names the attacker and what they control, the precondition, the boundary, the observed effect and the limit in its first sentences. The right column opens with the fix status in words ("No official fix yet", "Fix proposed, not merged", "Fixed by Qubes: QSB-129", "Fixed upstream in `qubes-db` 4.3.4", "User-made setups: fix them with the workarounds"), then the advisory, the issue and PR with their state, and the patch. |
| B3 final rendering and navigation check for all three pages | accepted, done | `render_md.py --check`: 0 errors on all three pages. Screenshots at desktop and phone width, light and dark, folds closed and open, were looked at. 0 of 22 tables scroll sideways at 390 px (`measure_tables.py`). Every link in the tree into the three pages, WORKAROUNDS.md included, resolves (`anchor_check.py`). style-check results and every WARN are answered in SUMMARY.md. |
| N1 three-sentence lead is a quota | partly accepted | No sentence count is used. The lead is three short paragraphs (what this is, what to do first, what "verified" and "not official" mean) and the confidentiality note; the ranked table starts about 790 px down on a desktop. Each paragraph answers a first-visit question, so none was cut. |
| N2 keep numbered sections and anchors, compact index | accepted | Sections 1, 1a, 1b, 1c, 2 and 3 keep their numbers and anchors. Section 3 is an index table. The five-path comparison is a short table with the detail folded, and the full precedent table is linked in the folder 02 index. |
| N3 update instructions wording | accepted | "Check whether you are affected. In dom0, run:", "Install each update ...", "Verify the fix." The steps name dom0, the packages, the fixed versions and the restart; the commands are in a console block, not a table. |
| N4 history folds and the two "New" boxes | accepted | Package history and review credits are folded by date. The two boxes became "Recent changes" with the two latest dates; older dates link to the dated folds of the advisory index. Withdrawals and corrections stay visible in the rows. |
| N5 SECURITY.md lead | accepted in substance | The lead says everything is published, nothing is confidential or official, bulletins take precedence, and links the official updates first; the navigation table follows. |
| N6 SECURITY.md provider list in a fold | rejected | The provider list is one sentence in the confidentiality note and is the reason the page gives for publishing everything. Folding it would hide that reason. |
| N7 advisory index headings | accepted | "Did the tests show control of the instruction pointer?" and "Withdrawn claims, and the source bugs that remain"; each conclusion is stated before any table or fold. |
| N8 status and corrections | accepted | The advisory index says the `qubes-secpack` `main` branch at `808dbca8` still ends with QSB-129. Rechecked 15 Dec about 10:40 UTC: the commit feed of `main` heads at `808dbca8` (last commit 11 Dec 18:24 UTC), `qsb-130-2026.txt` and `qsb-131-2026.txt` answer 404. #11391 is stated as closed, with no release claim. #11414 and qubes-core-admin#1033 are not added. |
| N9 terminology and IDs | accepted | Quotes, commands and output unchanged. New prose uses qube, net qube, disposable, dom0. Internal labels were taken out of visible text where the linked page carries them (`H02-*` in the advisory 20 row, `P6-2`, `F1`, `PV-F2`, `XEN-419-M5-02`, `Class D`); file and patch names stay (`11327-01`, `h02`). Labels inside the instruction-pointer fold stay, because they are the item numbers of advisory 40 and the proof ledger. |
| N10 plan opening and option A wording | accepted for the plan | Internal plan text; no change to the pages. |
| N11 unlinked Matrix quote | accepted | Not used as a requirement. The preference evidence is ben-grande on qubes-core-admin#905 and the qubes-doc reviews, which stand in for this tracker's readers (said in SUMMARY.md). |

## anthropic/claude-opus-5-5

| Point | Outcome | Change or reason |
|---|---|---|
| B1 a row's limits must not move to a linked page | accepted, done | Class 1 (limits, caveats, evidence tier) stays in the row: `row_limit_check.py` maps base and new rows by their advisory and lists limit words that left a row; each flagged row was read against the base. All flagged words were sub-fix detail, file names or anchor titles kept on the linked advisory or trace. Two precision edits followed: rank 1 now says "lab-assisted" as the section intro defines it, and Trace 53 is marked "nested Xen". Class 2: of 339 base tokens not on the new README, 331 are on a page linked from it at base (`linked_token_check.py`); the other 8 are rewritten with the same content (arrow-chain labels as words, `pipewire` `1.2.8`, the `full-tcb-20261210/` patch numbers, the QubesDB timing that Trace 57 carries as `1 -> 0 in 83.7 ms`). |
| N1 heading rename breaks an inbound link | accepted | The heading "Upstream `qubes-secpack` QSB-precedent mapping" is kept. The tree-wide inbound-anchor check finds 0 broken links. |
| N2 commands in a table cell | accepted | Console block with the dom0 prompt. |
| N3 combined impact and proof cell blurs tiers | accepted | Every cell has the same order: effect and who is affected, the limit, then a "Shown live ..." or "Proof: ..." paragraph that names the tier (nested run, bare metal, harness, container). |
| N4 editing diary "Corrected 12 Dec" | accepted | 0 occurrences in the three pages; definitions are stated as current. |
| N5 severity words in prose | partly rejected | Each row carries its severity by the effect and the limits. HIGH, MEDIUM and LOW remain only where they name this tracker's rating of an advisory, which the workspace rule puts in the file names, so a reader can match the row to its file ("rated MEDIUM since 12 December; the file name keeps the earlier HIGH"). No "critical", "severe" or "serious" in prose; `00c-CRITICAL` is a retracted file name. |
| N6 "Recent changes" goes stale | accepted | Two latest dates on the front page, earlier ones in the dated folds of the advisory index. |
| N7 heading and lead rewrites | accepted | Applied as proposed ("2. Other findings: hardening, opt-in components and community projects (ranked)", the instruction-pointer heading without dashes, a lead that states the result). |
| N8 internal IDs | accepted | `XEN-419-M5-02` removed; `11327-01` kept as the patch name. |
| N9 maintainer evidence without a link | accepted | As GPT N11. |
| N10 stale counts elsewhere | accepted | "64" in the advisory index. `git grep` over every `.md` file finds no count-sense "57" left (one unrelated hit in a skill reference about merges). |

Choice: option B, as both critics chose.
