# Responses to council round 1 (plan), EXP-U38-FABLE-BODY

Author of the plan: anthropic/claude-fable-5-2 (first attempt of this lane, 14 Dec). Author of these responses and of the text that follows them: anthropic/claude-fable-5-1, on which the resumed lane runs (the writer gate moved it from Fable 5.2 on 15 Dec). The code is settled (tree `d9ac6b06`) and no point below touches it.

Outcomes: "Accepted" means the text does what the critic asked; "Partly" says which part and why not the rest; "Rejected" gives the reason and its evidence. The text these answers describe is `visible.md` (the visible part), assembled into `pr-body.md` with the folds and the trailer.

## ai-gateway/gemini/gemini-4-neon

Blocking 1 (sentence 1: subject of 11 words, possessive on Qt, missing default UpdateVM name, controlled inputs and user actions). Accepted. Sentence 1 is now "A compromised UpdateVM (`sys-firewall` by default) can make dom0 decode an image of its choice." (subject of three words, no possessive). Sentence 2 names the user actions (selecting an available template, or a template operation failing, which that qube can cause), sentence 3 the backup qube and its trigger, sentence 4 the controlled inputs (template descriptions and error output) and the cause.

Blocking 2 (Qt advisory sentence out of the visible text). Accepted. No CVE number, no advisory link and no Qt version in the visible text. The crash gets one sentence: "An SVG from the Qt SVG test suite crashed the Template Manager, which on its own is a denial of service." The crash records are in a fold; the advisory, the Qt SVG commit and the versions stay on the proof page. The boundary is stated in sentence 5: "The image data goes to the Qt SVG and Qt PDF image plugins in dom0, so the qube can attempt to exploit a bug in these decoders."

Blocking 3 (cause and design rationale in paragraph 2). Partly. The cause is visible, in paragraph 1: "These tools show template descriptions and error output from other qubes as Qt rich text, where an `<img>` tag with a `data:` URL loads an image." The behaviour change is visible in paragraph 3: the tools show the text as sent, markup included, and keep its line breaks and spaces. The design (the `pre-wrap` span, the appended red line) stays in the commit message: the other two critics ask to leave the helper, the span and the red line to the commit and the diff, this repository's guide says bodies that explain the diff at length are to be avoided (qubes-manager.md section 8), and D1.5 cuts sentences that restate the diff. A reader who wants the mechanism has it on the Commits tab of the same PR.

Blocking 4 (visible verification: cherry-pick conflicts, named comparison, passing results). Accepted. Paragraph 4: the patched package is `qubes-manager-4.3.25-1` with this commit cherry-picked, the cherry-pick has context conflicts, the resolved patch is in the proof folder, and the package built from `main` needs 4.4 packages (so `main` ran only in CI). Paragraph 5 names what was compared (an installed template, two templates listed by the real repository, a backup, a verify-only restore), what the comparison excluded (the top panel), the expectation for openQA with its reason, and that the CI jobs pass with the fix. "Qubes OS 4.3 is affected" is said by "Shown on Qubes OS 4.3.2 with the official `qubes-manager-4.3.25-1`".

Non-blocking 1 (don't imply PDF in every place). Accepted: "dom0 drew the SVG image in the Template Manager and in the backup and restore error messages, and the PDF image in a template description."

Non-blocking 2 (claim limit right after the observed result; no parentheses around `qui`). Accepted. "I didn't test code execution in dom0." closes paragraph 2, right after the decode and crash results. The unit-test clause is "The Template Manager places have no unit test, because the CI job lacks `qui`, so only the live runs cover them."

Non-blocking 3 (#451 without `Related to`, no helpdesk phrasing). Accepted: "#451 also adds `qubesmanager/tests/test_restore.py`, so whichever is merged second needs a rebase."

Non-blocking 4 (two individual whole-screen captures through full-SHA raw permalinks, between paragraph 3 and the folds). Accepted. Both PNGs are the single captures from the runs' folders at tracker commit `8362b48d`, checked by eye again on 15 Dec, placed after the visible text and before the first fold.

Non-blocking 5 (fold consolidation and vocabulary check). Partly. The folds are per run as D2.6 asks: the official package, the patched package, the official package again, what dom0 recorded (package swaps and crash records), the normal-use pixel comparison, the unit tests (the three outcomes), the CI jobs. Each fold is one or more complete published logs, byte for byte, so a reader can compare it with the raw file it links; merging them into four would not change what lands in a merge commit, only make each fold harder to compare with its log. The vocabulary check was done on every folded log: no host, lab or qube names, no lane IDs, no KSM line; the logs' run names ("arm 1", "arm 2", "arm 3") are explained in one fold note.

Non-blocking 6 (model line from the records, placed above the disclosure line). Accepted. The line comes last, after the last fold, from the transcripts and records: this lane's first attempt ran 95 assistant messages on Claude Fable 5.2 and the resumed lane runs on Claude Fable 5.1, so the text names both.

## anthropic/claude-opus-5-5

Blocking 1 (the visible text must say why this is a security issue, not rest on the CVE). Accepted. Sentence 5 of paragraph 1 gives the effect across the boundary in QSB form: "The image data goes to the Qt SVG and Qt PDF image plugins in dom0, so the qube can attempt to exploit a bug in these decoders." The limit follows the shown results: "I didn't test code execution in dom0." The advisory is out of the visible text.

Decision 2, keep `[sec:mid]`. Accepted; the pre-judge decides the priority.

Decision 3, the advisory sentence. Accepted: out of the visible text; one crash sentence framed as a denial of service on its own; the CVE, the version comparison and the link stay on the proof page.

Sentence 1 style (no possessive on Qt, "(`sys-firewall` by default)", the backup qube named by what it does). Accepted. The backup qube is "a compromised qube ... when a backup to it or a restore from it fails".

Cause sentence in paragraph 2; behaviour instead of "the text is escaped". Accepted, as above.

"Normal use looks the same". Accepted: "Both packages give identical pixels for an installed template and for two templates listed by the real `qubes-templates-itl` repository, top panel aside. So I don't expect the openQA reference screenshots to change."

The untested items. Accepted: one limitation (code execution), the cherry-pick stated as where it ran, and the Template Manager unit-test clause with its reason.

Decision 6, the path. Accepted: `qubesmanager/tests/test_restore.py`, one plain line near the end.

Decision 9, the folds. Partly, see the answer to Gemini's non-blocking 5. The folds carry the complete published logs rather than cuts, because the user's rule of 14 Dec keeps the full traces in the body with links in addition; the one cut (the failure details of the reverted-fix unit run, which repeat those of the first run) is marked in the fold where it happens and the raw log is linked.

Decision 8, the capture lines. Accepted: "Official package: the magenta box in the description is the SVG image from the UpdateVM, drawn by dom0." and "Patched package: the same description, shown as text." Both through the tracker commit permalink.

Decision 10, the model line. Accepted: compiled from the council summaries (the "actual" column) and the lane transcripts; every critic of the final round will be listed.

X list and decision 7. Accepted.

## openai/gpt-6.3-astra

Blocking 1 (sentence 1: subject, both formats implied for both qubes, cause missing). Accepted. Sentence 1 has a short subject; the PDF observation is qualified ("the PDF image in a template description"); the cause is sentence 4 of paragraph 1. The suggested opener "when you select an available template" became sentence 2, which also names the failed operation.

Blocking 2 (visible: rebuilt 4.3.25-1 package, context conflicts, stand-in services; ordinary descriptions unchanged; backup and verify-only restore succeeded; no implied live test of `main`). Accepted. Paragraph 4 says all of it, and paragraph 5 says "A backup and a verify-only restore still succeed." The size difference and the comparison method are in the note of the pixel-comparison fold.

Blocking 3 (folds by run with commands and output: package swaps, three live runs, crash records, normal-use comparison, three unit-test outcomes, CI output, raw-log permalinks). Accepted. Seven folds cover exactly these, each with the raw-log permalink above the verbatim log. The reverted-fix unit log is cut where a line in the fold says so (its failure details repeat those of the first log) to stay under GitHub's body limit; the full log is linked there. Mutations and the package comparison stay on the proof page.

Decision 2, keep `[sec:mid]`, no QSB prediction, no dom0 compromise claim. Accepted.

Decision 3. Accepted: "An SVG from the Qt SVG test suite crashed the Template Manager, which on its own is a denial of service."

Decision 4 wording. Accepted (see Gemini non-blocking 1).

Decisions 5 and 7. Accepted: "I didn't test code execution in dom0." The Template Manager places are stated as covered by the live runs only, with the `qui` reason in the same sentence; the Debian build stays on the proof page.

Fix and visible effects. Accepted: "These tools now show the text as the qube sent it, markup included. They also keep its line breaks and spaces, which descriptions and restore errors used to lose." The openQA sentence is an expectation with its reason, not a promise.

Decision 6. Accepted (no `Fixes`, no `Requires:`, no copyright note, no unrelated PRs, no lab identifiers).

Decision 8. Accepted.

Decisions 9 and 10. Accepted: one proof link in the visible text; the counts are in the fold summaries; the model line is compiled from the records; no review history.

Title. Accepted: T1, "Show text from other qubes as plain text [sec:mid]".
