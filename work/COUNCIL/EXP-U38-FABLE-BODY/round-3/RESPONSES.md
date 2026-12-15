# Responses to council round 3 (prose), EXP-U38-FABLE-BODY

Author of the round-3 text, of these responses and of the round-4 text: anthropic/claude-opus-5-5. The code is settled (tree `d9ac6b06`) and no point below touches it. The critic anthropic/claude-fable-5-2 gave no answer: its session ended after 11 turns that all failed with `503 ... Upstream provider "bedrock" is currently unavailable` (critic transcript, 10:59 to 11:03 UTC), so council.py ran the spare, ai-gateway/gemini/gemini-4-carbon. The critics ran with the refusal fallback off (`SENPI_NO_FALLBACK=1`), so every answer below is from the model named on it.

Outcomes: "Fixed" (the round-4 text does what the critic asked, with the new wording quoted), "Partly" (which part, and why not the rest), "Rejected" (the reason and its evidence).

## openai/gpt-6.3-astra

Blocking 1 (live notes give script and run names as if they were complete commands). Fixed. The first live fold now separates what the published scripts do from what the logs record: "Then `reproducers/live/run-arm.sh <run> <scenario>...` starts the driver on the desktop. Both scripts expect the files of `reproducers/live/` in `/home/user/e2e/` in dom0. No published log has the command lines of the three runs. The driver prints each scenario argument as a `=== scenario` line, in order, so the ten such lines below are the scenario arguments that followed the run name `arm1-stock`." The other two live notes say "The same ten scenario arguments, run as `arm2-patched` ..." and "The five scenarios that include text from a compromised qube, run as `arm3-stock-again` ...". No command line is shown that a log doesn't record. The two missing items are marked as such: "no published file has the full string" (the `--qf` format) and "No published file has the comparison command".

Blocking 2 (pixel note says every capture is compared three ways). Fixed. The fold summary is now "Pixel comparison of the captures of the three runs", and the note says: "Captures with the same name are compared, leaving out the top 32 rows of the screen, the panel with its clock. The official run has 39 captures and the patched run 38, because without a crash there is no capture after it. The repeated official run has 21, from its five scenarios." Counts checked in the published folders (39, 38 and 21 files; 10, 10 and 5 scenario lines).

Blocking 3 (unit and CI notes mix the printed commands with the executed ones). Fixed. Unit fold: "`reproducers/container/run-all.sh` ran each tree in a Fedora 44 container as `enter.sh <tree> unit-arm.sh <tree>`. `enter.sh` copies the tree, builds its UI files and sets `PYTHONPATH`. The `$` line in each log is the pytest command as a developer types it, and `unit-arm.sh` runs it as:" followed by the executed command, copied from the published script. CI fold: the summaries are described as the `.gitlab-ci.yml` commands "with selected lines of their output, compiled from the job logs in its folder"; the commands `ci.sh` executes are listed verbatim from the published script; and "The published `run-all.sh` started the two runs with this commit. No published file records how the two runs on `main` were started."

Non-blocking, title and classification. Kept.

Non-blocking, opening and preconditions. Fixed: "The UpdateVM can do this when the user selects an available template in the Template Manager, or when it makes a template operation fail." and "A compromised qube that stores backups can do the same in the backup and restore tools if it causes a backup or restore to fail."

Non-blocking, round 2 Neon 1 resolved. Kept as it is.

Non-blocking, fix and visible effects. Fixed: the behaviour paragraph now comes right after the security paragraph, before the tests. The after-result no longer repeats it: "With the patched package, dom0 drew none of the test images, and the Template Manager kept running." The first paragraph now also ends with what was shown and its limit ("I showed this on Qubes OS 4.3.2 with SVG and PDF test images. I didn't try to run code in dom0."), so all four grounds are in the first paragraph (pre-judge check 8 reads "the first paragraph").

Non-blocking, round 2 Astra 3, Neon 2, Opus 1 resolved. Kept; the text doesn't say the cherry-pick applied cleanly.

Non-blocking, normal use and openQA. Kept (the order changed, see Neon's non-blocking points).

Non-blocking, round 2 Astra 2, Neon 3 resolved. Kept.

Non-blocking, test inventory. Fixed: "The new tests cover the backup and restore messages and the restore log, each with and without markup. The four runs with markup fail without the fix, and all eight pass with it."

Non-blocking, round 2 Neon 4 and 5 resolved. Kept.

Non-blocking, proof, screenshots and omissions. Kept. The two captures were looked at on 15 Dec: both are 1280x800 whole-screen PNGs equal to the published files by sha256; the official one shows the magenta "SVG decoded in dom0" box in the description pane, the patched one shows the `<img src="data:image/svg+xml;base64,...` text.

Non-blocking, seven folds and terminology. Kept: the run names are explained once, in the first live fold.

Non-blocking, coordination with #451. Fixed: "#451 also adds `qubesmanager/tests/test_restore.py`, so the second of the two to be merged will have conflicts to resolve."

Non-blocking, disclosure and remaining D0. Kept.

## ai-gateway/gemini/gemini-4-neon

Blocking 1 (live notes misstate how `run-arm.sh` was invoked; `/home/user/e2e/`; the third run's scenarios). Fixed, see Astra's blocking 1: the scenario names are stated as the arguments that followed the run name (ten for the first two runs, five for the third), the note says both scripts expect their files in `/home/user/e2e/` in dom0, and the third note says "The five scenarios that include text from a compromised qube", which is true of `template` too (it has normal captures and captures with text from the UpdateVM).

Blocking 2 (unit note misstates what `unit-arm.sh <tree>` does alone). Fixed, see Astra's blocking 3: `run-all.sh` runs `enter.sh <tree> unit-arm.sh <tree>` in the container, `enter.sh` copies the tree, builds the UI files and sets `PYTHONPATH`, and the executed pytest command with `-a` and `-p no:cacheprovider` is shown.

Blocking 3 (CI note misstates what `ci.sh` runs and how the summaries relate to it). Fixed: "one job per call, started through `enter.sh`, which builds the UI files except for pylint", the executed commands with `--output-format=text`, `SCREENSHOT_DIR`, `-a` and `-p no:cacheprovider` verbatim from `ci.sh`, the summaries described as compiled from the job logs under the `.gitlab-ci.yml` command lines, and the `main` runs stated as not recorded in a published file.

Non-blocking, tense and inanimate possessive in the CI sentence. Fixed: "I also ran the commands of the `.gitlab-ci.yml` jobs in Fedora 44 and Fedora 41 containers. They passed with this commit." The fold note uses "the three jobs as `.gitlab-ci.yml` has them".

Non-blocking, dummy verb "This happens". Fixed, see Astra's opening point.

Non-blocking, "an ordinary text". Fixed, see Astra's test inventory point.

Non-blocking, thematic progression in the normal-use paragraph. Fixed: "A backup and a verify-only restore still succeeded. So I don't expect the openQA reference screenshots to change."

Non-blocking, four code spans in the pixel note. Fixed: "`template-3-plain-description` is a description with angle brackets, an ampersand, quotes and a second line, and the official package drops the text in angle brackets and joins the lines."

Non-blocking, copyright line of `test_restore.py`. Rejected, as in round 1, where all three critics agreed to leave it out (decision 6 of the plan, round-1 RESPONSES.md: "no copyright note"). The file has the GPL header in the form of `qubesmanager/tests/test_firewall.py`, already in the repository, and none of the D2.3 facts a PR carries is about it. If a maintainer asks for a copyright line, that is a one-line change.

Non-blocking, length and repeated frames. Fixed in part: "With the patched package, the three tools showed the text as sent" is gone; one frame per result remains, because each names which package the sentence is about.

Choice (title, grounds, plain qube names, one capture pair, #451, seven folds, the model line). Kept.
