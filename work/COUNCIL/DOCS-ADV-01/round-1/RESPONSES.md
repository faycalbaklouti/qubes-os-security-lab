# DOCS-ADV-01, round 1 (plan): answers to every point

Author: Claude Fable 5.2. Critics: Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon. All three chose option B and blocked the plan as written. Every blocking point is accepted. The decisions are recorded at the end of `PLAN.md` and were applied to all 22 pages before round 2.

Outcome words: "accepted" means the pages were changed as said; "rejected" gives the reason and its evidence.

## Claude Opus 5.5

Blocking:

1. The "Affected" row listed fewer versions than the old page. Accepted. On the Xen page the row now names `4.19.6-6` (tested), `4.19.6-7` (adds only XSA-543) and the unpatched upstream branches, and the text under the self-check says which versions are affected. Rule for every page: the "Affected" row carries everything the old page called affected.
2. The test environment was weakened to "a booted system". Accepted. Every evidence table has an "Environment" row that says nested KVM or bare metal, taken from the trace or, where the trace is silent, from the lab description (listed in SUMMARY.md). Pages about memory reuse or timing also state the KSM state, or say that the trace does not record it.
3. The first screen understated the strongest result. Accepted. The Xen lead says that the payload ran as root in a dom0 test process after a helper in dom0 placed the page by hand, and the title names the cross-qube read and write.
4. The mechanical check can't see a weakened claim. Accepted. Three gates were added. Each advisory has a table "What was shown, and what was not" with the evidence tier of every claim. Every item that `build.py` reports as dropped (code span, number, link) is either restored or recorded with its reason in SUMMARY.md. The prose rounds give the whole diff to two or three other model families with a list of the intended changes of meaning.
5. The model line only disclosed the text step. Accepted. The lines are built from the review ledgers: models per claim for the second pass, the recorded Claude and Gemini pairing for the third pass, Gemini 4 Neon for the fourth pass. Where the repository has no record, the line says so.

Non-blocking:

1. Keep one "Earlier ID". Rejected. `style-check --kind issue` fails on audit IDs in advisory text, and the workspace rules strip them from public prose. The lookup still works: the IDs remain in the trace and reproducer file names that each page links, and the ledgers link the pages.
2. The retracted page drops the keys for splitting patch 03. No longer applies: the file `03-qubes-core-admin-firewall-restore-devices.patch` is now a placeholder without a diff (checked in the tracker), so nothing is left to split. The page says that instead.
3. The same limit repeated five times. Accepted. Each limit is stated once per section, and the signpost sentence is gone.
4. "The lab showed the rest live." Accepted, removed.
5. A sentence opening with lowercase "dom0". Accepted. Sentences were turned so that none starts with it.
6. The stray sentence about `security@xenproject.org`. Accepted, moved into the dated entry.
7. "strictly worse" without a reason. Accepted: "QEMU would then run in dom0, which is strictly worse."
8. "Upstream status" left out what Qubes will do. Accepted, added with the maintainer's words in the history.
9. British spelling. Accepted. American spelling on all pages.
10. The retracted page didn't say the linked claim is also retracted. Accepted.
11. Phone: date column and a 60-word cell. Accepted. The upstream history is a dated list, and long cells were split.
12. The plan named neither `style-check` nor dark renders. Accepted. Both are gates for every page.
13. The reason for rejecting option C. Accepted: two files per finding would drift apart, and the documentation norms say not to duplicate.
14. The unlinked quote. Accepted, dropped from the plan as evidence.
15. No worked example of an index page. Accepted. The three index pages are part of round 2 with phone renders.
16. The empty header cell. Accepted: "At a glance | Details".

## GPT 6.3 Astra

Blocking:

1. The verification can't establish that facts survived. Accepted, as Opus 4.
2. The active report overstated the live test. Accepted. The four quoted sentences are gone. Leads say what a test showed and what it did not.
3. "Can it run attacker code? No." Accepted: "No code execution was demonstrated, and the static check found none in the code it examined."
4. Upstream status stronger than its dated evidence. Accepted. Statements about Xen branches, packages and advisories carry the date of the check.
5. Lost distinctions between withdrawn claims, and an invented order of events. Accepted. The retracted first-stage claims and the retracted workaround have separate sentences with their own limits, and "followed" is gone.
6. The phone postpones the action. Accepted. "What to do" follows the lead directly, before the table.
7. Inbound section links. Accepted and checked. `git grep` over the tracker and a search of the snapshot of our upstream posts found no link with a fragment into any of the 22 pages. Links out of the pages are checked by `render_md.py --check`.

Non-blocking:

1. Title on effect and component; explain the terms. Accepted for titles. The Xen page explains the stubdomain in "Who is affected".
2. Facts table without repeated status. Accepted.
3. Two-column evidence table with short cells. Accepted.
4. Interpret the self-check. Accepted on every page with a self-check.
5. Fold rule and redundant navigation. Accepted.
6. Upstream history without a long table and without positional references. Accepted.
7. Proof layout wording. Accepted: "The analysis files ... under Class X".
8. Retraction first, no "unchanged", direct advice. Accepted.
9. Ranked indexes judged by the render, not by a word cap. Accepted. No table on any of the 22 pages is wider than a 390 px screen.
10. IDs out of prose and out of link labels. Accepted: labels such as "proof notes" and "JSON verdict".
11. Name the environment, don't infer it. Accepted where the trace states it. For traces that don't, the page uses the lab description, and SUMMARY.md lists those pages.
12. American English. Accepted.
13. Define the literal comparison. Accepted. `build.py` compares block contents after removing list indentation and reports blocks whose indentation changed.
14. Model line that separates the writer from the investigators. Accepted, as Opus 5.
15. Coverage of the visual check. Accepted. All 22 pages were rendered on desktop and phone, light and dark.

## Gemini 4 Neon

Blocking:

1. `style-check` fails on verbatim traces, and gates were missing. Accepted for the gates. The failures inside verbatim blocks stay: those blocks may not be edited, and the task exempts them. SUMMARY.md lists each one. A tracker mode for the checker is a matter for the tool's owner, not for this lane.
2. Four weakened claims, and no semantic review. Accepted. The four spots are fixed: the victim-domain answer, the scope of the QEMU sentence, the plural of the earlier QEMU claims and the patch warning on the retracted page. The gates are those of Opus 4.
3. "the lab" nine times, no environment, no KSM state. Accepted. The Xen page names the helper in dom0 and what it did, has the environment row with the KSM note, and no longer shows an internal path. The Xen version and commit `b359f28` are in the evidence table. The commit of the tree used for the apply check is not recorded, so the page does not claim one.
4. Incomplete model disclosure. Accepted, as Opus 5.
5. The plan contradicted itself on order, tables, mobile layout and folder 03. Accepted. One order for advisories: lead, what to do, at a glance, who is affected, what was shown, mechanism, evidence, fix, references. Retracted pages have few headings. The VPN pages have their own layout. One suggestion is rejected in part: "Tested on" and "References" stay two-column tables, because their items share a name and a value and they fit a phone (measured: no overflow).

Non-blocking:

1. A published lookup path for IDs, and raw file names in link text. Link text accepted. Lookup path: as Opus non-blocking 1.
2. American English. Accepted.
3. Word-level points on the Xen page (W1, W3, W4, W5, W7, W9, W10, W11, W12). Accepted, each fixed: the duplicate sentence about the official patch, "may make this call", the bulletin candidate now marked as this repository's assessment, "straightforward", pronoun antecedents, self-reference sentences, code font on plain numbers, possessives on program names.
4. Sentence- and text-level points (S2, S3, S4, T1, T2, T3). Accepted. The hypercall steps keep the mechanism in the present tense and give each live return value in its own sentence.
5. Unqualified issue and PR numbers. Accepted: `qubes-issues#N`, `qubes-vmm-xen#228`, `qubes-gui-daemon#198`.
6. Long single-line commands, and maintainer quotes. Commands stay as they are and scroll inside their block, because verbatim blocks are not edited. Quotes of maintainers and of bulletins are kept word for word.

## Choice

Option B, as all three critics chose, with the changes above. Evidence for the order: Qubes bulletins open with the user action and then summary and impact, and unman asked for "the user facing material ... at the head" (qubes-posts#146, cited by two critics).
