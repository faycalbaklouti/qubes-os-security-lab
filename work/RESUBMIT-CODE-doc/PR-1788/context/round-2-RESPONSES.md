# Responses to council round 2 (patch), QubesOS/qubes-doc#1788

Author: Claude Fable 5.2, 14 Dec 2026. Result of the round: clean (3 valid critiques, 0 blocking points; GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5). All three chose option E, the patch, over D, and all three found three commands per step the smallest form to ship. Every non-blocking point is answered below.

What changed after the round: the commit message only. The page is byte for byte what the round saw.

| | commit | tree | `git diff --shortstat 43dfee9c` |
|---|---|---|---|
| PR head | `5a2771e9` | | 16 insertions, 1 deletion |
| seen by round 2 | `3a711adc` | `3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83` | 6 insertions, 2 deletions |
| after round 2 | `8fd757e103c1065026e206fa4858e3090180e784` | `3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83` | 6 insertions, 2 deletions |

For the record: between 15:59 and 16:13 UTC the checkout also held a variant with quotes around `$f_enc` (commit `89cfcd39`, tree `b2bad75a`). It was dropped again for the reasons under G3 and was never given to a council round, built into the proof folder or exported.

## Tested after the round (files in `PR-1788/design-tests/`, copies in `PR-1788/context/`)

| Question | Result | File |
|---|---|---|
| Does quoting `$f_enc` change what step 8 does with a file name that contains a space? | No. A copy of the first part under the name `private.img.000 x.enc`, bzip2 backup: the commit's command makes `scrypt` print its usage text (three file arguments), the quoted variant makes it print "Passphrase is incorrect". In both the loop stops there, the step exits with status 2, the image holds the first part's data only, and no file is left. | `name-with-space-test.out` |
| What happens when `mktemp` fails? | With the quotes around `$tmp` (the commit): `scrypt: Cannot open output file`, nothing is extracted, exit 2. Without them `scrypt` writes to its standard output again, and 254120960 bytes of a modified first part were extracted. So these quotes are part of the fix. | `mktemp-fails.out` |
| Step 6 of the PR head (`5a2771e9`) decrypts to `qubes.xml.000` in the working directory. Can a modified backup prepare that name? | Yes. One symlink member added to the outer tar under that name: step 1's command extracts it, `scrypt` writes through it and a file of mine is overwritten, while the step ends with status 0. With the commit's step 6 the file is unchanged. | `step6-link-test.out` |

## GPT 6.3 Astra

| Point | Outcome |
|---|---|
| G1. The message leads with the implementation, and "tar extracts the data of a modified part before scrypt reports the error" overstates: in 3 of the 16 `qubes.xml` runs gzip rejected the input | Accepted. The body now opens with the effect, "Steps 6 and 8 extract the data of a backup part before scrypt has verified it", which holds for every part, modified or not. The consequence is stated with "can": "whoever can modify the backup file can get changed data into qubes.xml or private.img" (13 of 16 and 40 of 40 runs). The sentence on exit status 0 keeps its "can". |
| G2. "Step 8 still keeps one decrypted part on disk at a time": the page's pipeline keeps no file | Accepted. Now: "ef940956 introduced the pipe to avoid storing all decrypted parts as files. Step 8 now stores one of them at a time." |
| G3. Quote `"$f_enc"` on the line that changes anyway | Rejected. (1) It is not part of the bug: `name-with-space-test.out` shows the same outcome with and without the quotes, and the critic says itself that the evidence shows no bypass. (2) The page has had `scrypt dec -P $f_enc` unquoted since `ef940956`, which Marek approved. In that review (qubes-doc#1052) a reader asked to change the quoting of the `find` pattern in this loop, and Marek answered "This shouldn't make any difference"; nobody asked for quotes on `$f_enc`. So the evidence of the maintainers' preference is to leave quoting alone where it changes nothing. (3) `"$tmp"` is quoted for a reason that is part of the fix (`mktemp-fails.out`), not for style. |
| G4. Replace "If this pipeline fails ..." with "If any command reports an error, do not mount `private.img`. It may be incomplete." | Out of scope, recorded as its own item (lane `TRACKER-NOTES.md`, item 3). The page's commands leave an incomplete image after a failure today as well (24 of 24 first-part runs wrote a partial image with changed data and exit status 2), so this is not something the change brings in. A sentence that tells readers not to mount is new guidance for the maintainers to word. Gemini 4 Neon argued the opposite in this round (no added prose, unman on qubes-doc#1676). |
| G5. Keep both hunks in one commit, no shared shell function, no second loop; leave the outer archive, older formats and the RPM link out | Agreed; that is the patch. Nothing to change. |
| G6. Keep prompts, example output and the imperative subject; the first section of `design-tests.out` failed to build its fixtures | The first section was broken in the copy the round saw. It was regenerated at 15:51 UTC (`design-tests.out`, sections 1 and 2 now both run); the comparison of file names rests on `symlink-tests.out` and `final-form-tests.out`, as the critic says. |
| Choice: E | The patch. |

## Claude Opus 5.5

| Point | Outcome |
|---|---|
| O1. Sentence 1 of the body restates the code; start with the effect | Accepted, with the critic's sentence: "Steps 6 and 8 extract the data of a backup part before scrypt has verified it." The pipe moved into the second sentence. |
| O2. "still" makes the step 8 sentence wrong; move the `ef940956` sentence next to it | Accepted, both. See G2. |
| O3. "pass the file on" is vague | Accepted: "pass it to gzip and tar only if scrypt succeeds, as qvm-backup-restore does." |
| O4. The body never says who can modify a backup | Accepted: "So whoever can modify the backup file can get changed data into qubes.xml or private.img." |
| O5. `ef940956` with its subject in parentheses, or keep the bare hash if the line gets too long | Kept bare. The subject is 59 characters long and would take a line of its own in a 72-column body; the hash resolves in the repository. |
| Choice: E, three commands per step | The patch. |

## Gemini 4 Neon

| Point | Outcome |
|---|---|
| N1. "Step 8 still keeps one decrypted part on disk" is false against main and imprecise about "on disk" | Accepted. See G2; the new sentence says "stores" and names no medium. |
| N2. "succeeded" is past tense in a present-tense statement | Accepted: "only if scrypt succeeds". |
| N3. "the file" repeated; the `mktemp` sentence should follow the sentence that introduces the file | Accepted: "pass it to gzip and tar", and the `mktemp` sentence now comes right after it. |
| N4. `$f_enc` unquoted beside `"$tmp"` | Rejected, as G3. The review comment the critic cites (Marek on qubes-doc#1052) is about the quotes of the `find` pattern and says they make no difference. |
| Remark: two commands per step are possible by chaining `tmp=$(mktemp) &&` in front of the command | Not taken, for the reason the critic gives: in step 8 it makes a 118-column line or a continuation line with the same line count and a wider diff. A prompt of its own also matches step 3 (`set +H`) and step 9 on the same page. |
| Choice: E | The patch. |

## Mechanical checks on the new commit

- `style-check --kind commit-msg --repo QubesOS/qubes-doc`: 0 failures, 0 warnings (subject 49 characters; repository median 44, p90 57). With `--all-linguistics` one low-confidence hint on the first sentence ("heavy subject"); its subject is "Steps 6 and 8", so nothing was changed.
- Read the Docs' build on `8fd757e1`: exit 0, 0 warning or error lines, 205 pages (16:18 UTC); main and the #1787 commit the same.
- The command files generated from `8fd757e1` have the same sha256 as those of the pass at 15:25 UTC; the restore runs were started again on this commit and are reported in the proof folder.

Next: the shape round on tree `3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83`.
