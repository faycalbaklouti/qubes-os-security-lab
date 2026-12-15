# Responses to council round 1 (plan), item EXP-U38-PR-TEXT

Author of the responses and of the text: anthropic/claude-fable-5-1 (the writer gate put this lane on Fable 5.1 because Fable 5.2 access is constrained; the plan was written by Fable 5.2 before a context loss). Every point below is accepted (A), accepted in part (P) or rejected (R) with the reason.

## GPT 6.3 Astra

Blocking:

1. Opening attributes both inputs to either qube; PDF seen only in the template description. A. Sentence 1 keeps one short subject ("A compromised UpdateVM ... and so can a compromised qube that holds a backup", the commit message's form). The next sentence gives each role its own input: the Template Manager lays out template descriptions and failed-operation output from the UpdateVM; the backup and restore dialogs lay out the backup qube's error output. The observed-run sentence names the SVG places and says the PDF image was drawn in the template description only. No ambiguous "It".
2. Explanation describes the wrong fix for one path. A. The fix paragraph says: the dialogs show the text as sent; the output of a failed template operation stays plain text and gets its red error line appended; the "Failed to fetch template list" box already showed plain text because Qt guesses the format from the first line, which dom0 writes, and it is escaped too so the guess no longer matters.
3. Folds incomplete, no commands, no raw links, reconstructed CI summaries. A. The body carries all ten blocks of the published traces plus the pixel comparison (the regression evidence), one fold per run: versions, package swaps (the rpm commands and checksums), the three driver logs (before, after, official again), the crash records, the package difference, the pixel comparison, the unit tests, the mutations, the CI jobs. Every fold links its raw log at the permalink. The CI fold is the per-job summary of the raw logs (a full verbose log of 430 tests per job would be six times 100 KB); each job entry links its own log folder, and the "Made from the logs in this folder" lines are replaced by those links. The driver logs are what the driver wrote; the fold names the driver script in the proof folder.
4. "Normal use looks the same" overstated. A. The visible text says what was compared: the template list, an installed template and two templates listed by the Qubes repository gave the same pixels with both packages; a backup and a verify-only restore ran as before and their screens differ only in size figures and the backup file name. The pixel comparison with its exclusion of the top panel is in a fold.

Non-blocking: title 1A (A); `[sec:mid]` kept, no "inside Qt's SVG code" (A, the crash sentence says an SVG from the Qt SVG test suite crashed the Template Manager); plain paragraphs, roles split (A); demonstration scope reworded, Qt version and signal out of the visible text (A); "I didn't try to run code in dom0" (A); "The official templates tested had one-line descriptions" (P: the text says real template descriptions are one line, which the builder's spec shows, and that the installed and repository templates gave the same pixels; the empty-output case is left out as suggested); two separate whole-screen captures with one line each (A); live package and test coverage stated as suggested, counts in the folds (A); "doesn't apply cleanly to `release4.3`, tested cherry-pick in the record" and #451 as a plain overlap note (A); copyright sentence out, Debian build note only on the proof page, no "CI builds it" (A); no `Fixes`, proof link then folds then the two trailer lines (A).

## Gemini 4 Neon

Blocking:

1. Models line incomplete, no `by`. A. The line is built from the transcripts and both councils (work/model-counts-aws2.txt of 14 Dec 21:29 UTC, taken while the earlier lanes' transcripts still existed, and work/model-counts-aws2-resume.txt): finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (patch council and this council, Carbon answered the spare seat and part of Neon's session), text by Claude Fable 5.2 (plan) and Claude Fable 5.1 (body). Every step keeps `by`. It will be checked again against the last round before the item is queued.
2. 11-word subject and ambiguous "It". A. See GPT 1.
3. Folds: package swaps missing, dangling "Made from the logs" lines, `'s` and "arm" in summaries. A. All blocks are in, the summaries are rewritten in plain words ("Run 1, official package", "Crash records in dom0 during runs 1 and 3", no possessives), one line above the folds says that the logs call the runs arm 1, 2 and 3, and the "Made from the logs in this folder" lines are replaced by links to each job's log folder.
4. Visible prose crowded: three caveats, "six of the seven places", Qt version, duplicate 4.3 notes, wrong path, "not ours". A. One limitation sentence (no code execution attempt), one untested item (the Template Manager has no unit test because CI doesn't install `qui`); the live package sentence says positively what was tested and why that package, in one clause; the places are named instead of counted; Qt 6.8.3 and the test counts stay in the folds; one clause on `release4.3`; the path is `qubesmanager/tests/test_restore.py`; no "not ours" and no rebase offer.

Non-blocking: no semicolons, triggers separated so "fails" has its own subjects (A); observed run in past tense, no inanimate `'s`, no two-item parenthetical (A); first person for the limitation and "I tested" for the run, fix stated in active voice with the append case (A); two separate 1280x800 captures from the `raw/<sha>/` permalink, one caption line each (A); decisions 1A, 3A, 6, 7 kept, no claim that CI builds the Debian package (A).

## Gemini 4 Carbon

Blocking:

1. Models line incomplete. A. See Neon 1.
2. Qt version string and three limitation items visible. A. See Neon 4. The `main` package note is one clause of the verification sentence ("rebuilt with this commit, because the package of `main` needs 4.4"), which says what was tested rather than what was not.
3. Folds: use all ten blocks, no dangling arm-3 references. A. All ten plus the pixel comparison; the body stays under 65,536 characters (checked with the final file).
4. "Normal use looks the same" contradicts pixel-diff. A. See GPT 4; the pixel comparison is folded because the visible text cites it.

Non-blocking: no duplicated run narration (P: the grounds paragraph states what was observed on which system once; the verification paragraph states the three runs, the regression result and the tests; the stand-in services get half a clause there, not a setup story); short subject in sentence 1 (A); no semicolon chains, template-selection trigger separated, one clause on the backport (A); dialogs named instead of "six of the seven places" (A); no inanimate possessives (A); `I` for the limitation and the run, path with `qubesmanager/`, `sys-firewall` in backticks, no "(open, not ours)" (A); active fix sentence covering escaping and the appended red line, no "four new tests" count in the visible text (A); images from `raw/<sha>/` URLs, one caption line each (A).

## Choice after round 1

1A (title `Show text from other qubes as plain text [sec:mid]`), 2B tightened, 3A, 4A as two separate whole-screen captures, 5 amended to every block of the published traces plus the pixel comparison with plain-word summaries and raw-log links, decision 6 as planned (copyright line out, CVE and Debian build only on the proof page, no empty-output claim), decision 7 with `I` for the limitation and the run, no `Fixes`, and a transcript-complete `Models used:` line.
