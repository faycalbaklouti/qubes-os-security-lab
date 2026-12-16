# Responses to council FINDINGS-EXP-U42-A2, round 2 (prose)

Round 2 ran on the text after round 1 (`docs-prose-r2.md`). `openai/gpt-6.3-astra` proposed 20 edits (19 replacements, 1 deletion), all found; the reader restated what the pages are about, so `RESULT: clean`. The author (anthropic/claude-opus-5-5) applied them page by page as below and made two changes for the reader's answer 5. Round 3 runs on the result.

## Edits

Taken as written (11): 2 (heading "Finding summaries"; no page links the old anchor), 3 ("None was reviewed or sent."), 4 (the lead-in "The evidence comes in four kinds:"; the four bullets name the kinds), 6 (the patch message on the NULL pointer), 7 ("No such install was checked.", which the "Not tested" heading already says), 8 (run 16C command line), 11 (the 282 MB estimate in one sentence), 16 ("The four boots are an observation, not a finding."), 18 (S3: "its effect here is unknown"), 19 (kernel update), 20 (the identical OEMDRV welcome screen, without the cleft).

Taken with a change (5):

- 1. Kept the verdict first and took the shorter wording: "None was shown to be a security issue under the Qubes threat model. Five are new." The verdict is the point of the page (D0 T1); "Five are new" is secondary.
- 5. "Run 15C-2 shows the option checks only USB devices" would credit the run with what comes from the source of patch 0361. Now: "In run 15C-2 an internal duplicate still won, because the option checks USB devices only." The run shows the SATA duplicate winning; the next sentence names the patch for the reason.
- 9. "The serial console shows why Xen stopped" asserts the cause; the page explains the cause separately in point 2. Now: "The serial console shows the reason Xen gives (`logs/wave6.log`, section 16A)."
- 13. "Whether the real `pesign` rejects or signs a truncated image was not tested." has a ten-word subject (D0 S2). Now: "The audit didn't test whether the real `pesign` rejects or signs a truncated image."
- 17. "Those options included `smt=off`." reads as a detail of the test. The point is that the unsigned entry decided every Xen option, which `wave6.log` section 16E-4 shows (the Xen command line equals the load options). Now: "In run 16E-4 the firmware entry set every Xen option, `smt=off` included."

Not taken (4):

- 10, 12 and 14 would open the image builder, signing service and `pecheck` pages with code names in sentence 1. Sentence 1 states the problem in plain words and the next sentence names the code (D2.1 and D6 row 3; `style-check` warns on a lead that names code).
- 15. "A third run for this page" says that the lane that wrote the page made that run, not the finder or the verifier. Who ran what is part of the evidence on these pages, so "for this page" stays.

## Reader, answer 5

- The command that adds `--root-dev-only`: the warning now says "It is not a tested fix, so read the note on the NULL-pointer fix under "Not tested" before you use it:", before the command.
- The image builder's reproduction: step 1 now says "This run used an RPM made by hand with the package's file layout." ("Not tested" already lists a package built by the Qubes builder.)
- "A second, independent pass confirmed all six findings": kept, as in round 1; the next three sentences give the verifier's method and what it didn't repeat.

## Reader, answers 6 and 7

The same sentences as in round 1, kept for the same reasons (KSM state with the timing statement, the replaced lab names and the `U42` markers in raw logs, the status of prototype patches, where the helper scripts are, and the evidence that the installer wrote the stub). No "Testing and verification" fold: these pages are the test records.

## Diff size

Markdown only, against the base: 16 files, 1,194 insertions and 1 deletion before this round; after it, see round 3's `RESPONSES.md`.
