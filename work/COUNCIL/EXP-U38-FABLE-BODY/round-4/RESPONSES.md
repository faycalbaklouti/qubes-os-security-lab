# Responses to council round 4 (prose), EXP-U38-FABLE-BODY

Author of the round-4 text, of these responses and of the round-5 text: anthropic/claude-opus-5-5 (the writer gate found Claude Fable 5.2 unavailable at 13:09Z; this lane's transcripts have no message from any other family). The code is settled (tree `d9ac6b06`) and no point below touches it. The critics ran with the refusal fallback off (`SENPI_NO_FALLBACK=1`, `REFUSAL_FALLBACK_CHAIN` unset); SUMMARY.md names only the configured model for each critic that answered.

Outcomes: "Fixed" (the round-5 text does what the critic asked, with the new wording quoted), "Partly" (which part, and why not the rest), "Kept" (the critic agreed with the text), "Rejected" (the reason and its evidence).

Before this round the author also corrected one claim of the pixel fold against the published captures (the failed-refresh box and the crash capture, see Astra's second non-blocking point). After it, style-check on the fold prose alone (it skips `<details>`) flagged one sentence of the CI note with four identifiers (W11); that sentence is now three.

## openai/gpt-6.3-astra

Blocking 1, the CI sentence claims the `.gitlab-ci.yml` commands ran unchanged. Fixed. The visible sentence is now "I also ran the equivalent of the three `.gitlab-ci.yml` jobs in Fedora 44 and Fedora 41 containers. All three passed with this commit." The fold title is now "CI checks in Fedora 44 and Fedora 41 containers: ...", and its note still lists the four commands of the published `ci.sh` that differ from the summaries.

Non-blocking, round-3 fold notes resolved. Kept.

Non-blocking, make the direction of the 9-pixel shift explicit. Fixed: "In `template-8-failed-refresh` the patched package draws the same text in a box of the same size, 9 pixels lower." The size comes from the published captures, not from the log: the dialog frame is on rows 248 to 436 with the official package and on rows 257 to 445 with the patched one, 188 rows each (measured on the PNGs at tracker commit `8362b48d`), and the note links every capture. The same check found that the official `template-marker-svg-in-description` capture shows an empty desktop, because the Template Manager had already been killed (the driver logs exit code -11 right after it), so the note now says "Most show an image against text. In `template-marker-svg-in-description` the official package left an empty desktop, because it had killed the Template Manager."

Non-blocking, title, classification and opening. Kept.

Non-blocking, "I showed this ..." can read as showing the exploit attempt (W7). Fixed: "On Qubes OS 4.3.2, I showed that dom0 decodes and draws SVG and PDF test images from these qubes." The suggested "On Qubes OS 4.3.2, dom0 decoded both SVG and PDF test images" was tried first, but then the first two paragraphs no longer say that something was shown, which `style-check --sec` requires (FAIL security-grounds, "missing: what was shown"); the sentence keeps the first person for our own action (W10) and names what was shown.

Non-blocking, leave implementation details out. Kept.

Non-blocking, the package sentence (S3, S6). Fixed in three short sentences: "The package from `main` needs Qubes OS 4.4 packages. So I rebuilt `qubes-manager-4.3.25-1` with this commit cherry-picked. The cherry-pick adds and removes the same lines as the commit."

Non-blocking, "The screenshots matched below the top panel ...". Rejected. The sentence names the two packages it compares and says "identical pixels", which is what `pixel-diff.txt` records ("identical" means that no pixel differs below the top 32 rows); "matched" says less and drops which packages were compared. The openQA sentence stays an inference, as the critic asked, and now follows the pixel evidence (see Neon's fourth point).

Non-blocking, the Template Manager and `qui` (W3, T3). Partly. The suggested "CI doesn't install `qui`, so I tested the Template Manager changes only on the live system" leaves out why `qui` matters, so the text now says it: "The CI jobs can't import the Template Manager, because they don't install `qui`. So only the live runs cover its changes."

Non-blocking, the cut in the third unit log and the size wording (T5, S6). Fixed: "The third log leaves out its failure details, which repeat those of the first log. A line marks the place, and the raw log has them." The marker line in the fold gives the count (99 lines), so the note doesn't repeat it. The pixel note now says "they differ only in the backup size or in the backup file name, which has the time in it." The CI note already calls the summaries "selected lines of their output, compiled from the job logs in its folder", so it doesn't present them as complete transcripts.

Non-blocking, proof links, screenshots, folds and vocabulary. Kept.

Non-blocking, the #451 sentence (S3, T5). Fixed: "#451 also adds `qubesmanager/tests/test_restore.py`. Whichever lands second will need a rebase." The number stays bare, because GitHub links `#451` in a PR of the same repository.

Non-blocking, disclosure. Kept; the `Models used:` line was checked against the SUMMARY.md of every round: the text critics with a valid critique are GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (rounds 1 and 2), GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (round 3), GPT 6.3 Astra and Gemini 4 Neon (round 4). It is checked again against round 5 before the item is queued.

Choice (describe the container checks as equivalent to CI). Adopted, see blocking 1.

## ai-gateway/gemini/gemini-4-neon

Blocking: none.

Non-blocking, the direction of the 9-pixel shift. Fixed, see Astra's second point; the note now also says that the box keeps its size.

Non-blocking, two parentheticals in one sentence of fold 1 (S11). Fixed: "The logs call the three runs arm 1, arm 2 and arm 3. Their files are named arm1-stock for the official package, arm2-patched for the patched one, and arm3-stock-again for the official package again."

Non-blocking, heavy subject and passive in the visible text (S2, S3). Fixed: "The UpdateVM and the backup qube ran test scripts that sent text with `<img>` tags." The #451 sentence is fixed as in Astra's point.

Non-blocking, verification density, the overlap of paragraphs 1 and 3, and the "So" before the openQA sentence. Partly. Paragraph 3 no longer repeats the SVG and PDF images of paragraph 1: "With the official `qubes-manager-4.3.25-1`, dom0 drew their images in all three tools." The openQA inference now follows the pixel evidence it rests on: "A backup and a verify-only restore still succeeded. Below the top panel, the official and the patched package gave identical pixels for an installed template and for two templates listed by the real `qubes-templates-itl` repository. Their backup and restore screens differ only in the size and the file name of each backup. So I don't expect the openQA reference screenshots to change." Nothing else was cut: each remaining sentence is one of the facts the critic lists as required (the virtual machine, the test scripts, the official package result, the crash as denial of service, the cherry-pick, normal use, the tests, the `qui` gap). The past tense stays in the verification part, where S4 puts it.

Non-blocking, `enter.sh` in folds 6 and 7. Fixed, checked against the published `enter.sh` (`make -s ui res` unless `NO_MAKE=1`): fold 6 says "`enter.sh` copies the tree, builds its UI and resource files and sets `PYTHONPATH`", and fold 7 says "Each call goes through `enter.sh`, which first builds the UI and resource files. For pylint, `run-all.sh` skips that build with `NO_MAKE=1`."

Non-blocking, the differences between the two official runs. Fixed: "The two official runs also differ from each other only in the backup size and file name." Checked on the published captures of `restore-hostile-data-4-result-box`: `qubes-backup-2026-12-14T195137` and "19.4 MiB to restore" in the first run, `qubes-backup-2026-12-14T195602` and "22.5 MiB to restore" in the repeat; the other differing pairs of that section are the summary and source pages, where only those two values change.

Non-blocking, the model line and the style-check warning. Kept: the one WARN (S6 on the one-line `Models used:` line) is the fixed form the rules require, and the reviewer list was checked as in Astra's last point.

Choice (keep the structure, title, grounds, omissions and seven folds). Kept.

## ai-gateway/gemini/gemini-4-carbon

No critique: the session ran into council.py's 900-second limit with an empty answer (SUMMARY.md: "failed or refused (timeout)"). There is nothing to answer, and Carbon isn't counted as a round-4 reviewer. No spare was left in the pool (Claude Opus 5.5 is the author, and `.fable.state` didn't name a Fable writer), so the round has two valid critiques, from two families.

## Next round

Round 4 was the fourth round of this text's council (plan in round 1, prose in rounds 2 to 4). As qubes-submission-council asks after four rounds, round 5 is an arbiter round: it judges the final text and asks which side the maintainers would take on each point that was rejected or taken only in part (Astra's "screenshots matched" and `qui` wording, Neon's length point).
