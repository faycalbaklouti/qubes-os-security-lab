# FINDINGS-EXP-U38-A2, round 1 (prose): responses

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (cutter and reader). RESULT: clean, 0 blocking points. The pages are tracker pages, so every cut was judged against the brief's facts and the style check (D0), not against a PR size.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | 36 pointer: "dom0 also decodes images in that text..." | accepted; added "which was closed without being merged, so no release has it" (reader question 2) |
| 2 | advisory: "See the audit logs, fix and test logs and audit notes" | accepted, with articles |
| 3 | advisory: merge the two rich-text sentences | accepted without the two possessives ("the bold labels from dom0 and the description from the UpdateVM", W12) |
| 4 | advisory: one sentence for the seven-place test | accepted in part: kept "Six more places show text from a qube the same way", the fact that the issue isn't only the description |
| 5 | advisory: "The audit lists eight more untested CVEs on this path" | accepted |
| 6 | advisory: delete "The crash shows that the qube's image reaches the decoder" | rejected as a delete; rewritten to state the basis of the rating: the crash and the invalid writes show that qube data reaches code with memory-corruption bugs (reader question 4) |
| 7 | advisory: plugin file names | deleted (reader answer 6); the rpm check decides, the file names add nothing |
| 8 | advisory: one workaround sentence with three commands | rejected: three identifiers in one sentence (W11, which the style check flagged in an earlier draft), and it drops "instead of the Template Manager and the backup and restore tools" |
| 9 | advisory: delete the repeated "No qubes-manager release has the fix yet" under Verify | accepted |
| 10 | advisory: one sentence for the verification scripts | accepted |
| 11 | advisory: one sentence for the proof-folder contents | accepted, "has" for "contains" |
| 12-14 | advisory: 36 pointer, backup and restore-log rows | accepted |
| 15 | advisory: untested main package | accepted, split in two sentences |
| 16 | notes: "checked each third-party package ... against that statement" | accepted ("statement" kept, the documentation's word) |
| 17 | notes: delete "That is the one security issue" | rejected: the notes page must say which finding is the security issue; merged with the next sentence instead |
| 18 | notes: OpenSSL refutation sentence | accepted with "claim" for "finding": it was a note of the first run, not a finding |
| 19 | notes: "These pages use the results of the independent second run where the two runs disagree" | accepted; the reader listed it as skippable, but the brief requires the page to say that the verifier's verdict wins |
| 20 | notes: scope bullet | accepted, and "The fix covers seven places" dropped (reader answer 6; the advisory has it) |
| 21 | notes: Pango live bullet | accepted |
| 22 | notes: "See the corrected audit tables" | deleted (reader answer 6); the audit README says the tables are corrected |
| 23 | notes: "Sources: ..." | accepted, with articles |
| 24 | notes: "The open fixes also prevent the Pango crash" | accepted |
| 25 | audit README: delete the "This folder is the record..." sentence | accepted; the title says it |
| 26 | audit README: "See the user advisory and the patch and its end-to-end test" | accepted |
| 27 | audit README: "list the exceptions and the checks that passed" | accepted |
| 28 | audit README: draft fix | accepted without "three-arm" (the style check rejects that word as process vocabulary), and the sentence now names where the sent patch was tested (reader question 3) |
| 29-31 | audit README: build table intro, classification, corrections intro | accepted; the corrections intro is replaced by one sentence in each bullet saying the tables carry the correction |
| 32 | audit README: CPython | accepted, "rows" for "entries" (the table's word) |
| 33 | audit README: stand-in services | accepted |
| 34 | Pango README: lead | accepted, without the fronted "In dom0," (T1) |
| 35-39 | Pango README: no new report, container tests, zenity image, direct zenity call, the shorter run | accepted |

## Reader

1. "Why does the audit proof say only one path reaches unfixed code when the audit notes identify two?" Fixed: the audit README now opens with the two paths, the Template Manager path (security) and the markup path to Pango (denial of service), as the notes page does.
2. "Does Advisory 36's existing 'Fixed' wording imply that users already have protection?" Fixed in the pointer line: the fix was closed without being merged, so no release has it. The rest of 36 is not this lane's text and stays.
3. "Which results establish that the submitted backport prevents the crash?" Fixed: the advisory's "How it was proven" row and the audit README say that the sent patch was tested live in a virtual machine (the published proof of the fix: the test SVG kills the Template Manager with the official package, and the patched one keeps running), and that the bare-metal runs used a draft.
4. "Does the sec:mid classification rest on exposure of vulnerable decoders or on an effect beyond denial of service?" Answered on the pages: the rating rests on qube data reaching code with memory-corruption bugs, with a use-after-free with invalid writes shown under valgrind; the crash alone would be a denial of service. The Classification row of the advisory and the first bullet of "Why only one security issue" on the notes page say so. The Pango crash writes fixed values and is stopped by the stack protector, which is why it is `bug:low`.
5. "Can the command-line workaround be tested before recommending it?" Rejected for this lane: it writes tracker pages and runs no lab tests. The advisory says that the workaround follows from the code and wasn't tested separately; the terminal tools don't load Qt.
6. Skippable sentences: handled in cuts 7, 19, 20, 22, 29-31 above. Kept: "Nothing here measures time or memory, so KSM doesn't affect the results" on all three pages that name KSM, because the workspace rules ask every proof to say whether KSM matters, and the style check fails a page that names KSM without such a sentence (it did when the sentence was cut from the Pango README).
7. "Distinguish the crash test on the draft from the tests on the submitted fix, and which results came from applications rather than widgets": the draft and the sent patch are now named apart (question 3); the results table of the audit README already names the whole Template Manager (bare metal), the class and label (virtual machine) and the widgets (container) per row.
