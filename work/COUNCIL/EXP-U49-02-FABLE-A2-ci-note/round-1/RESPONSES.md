# Responses, EXP-U49-02-FABLE-A2-ci-note round 1 (author anthropic/claude-opus-5-5)

Critic and reader for both texts: openai/gpt-6.3-astra (all four calls). Result: clean, 0 open reader points. The final texts are the cut texts with the changes below.

## proof-readme-ci-lines.md (paragraph at the end of "Builds" and the `build/` item of "Files" on the proof page)

Cuts:

1. DELETE " before it installed anything": accepted. The next sentence says the install script never ran.
2. "The runner couldn't resolve ... while pulling": accepted.
3. "Outside CI, the same script then installed that pipeline's packages successfully in the same image": accepted. `install-ci-artifacts.log` shows `Complete!` and exit 0, and the next kept sentence qualifies "the same image".
4. "The script headers explain how these runs differ from CI.": accepted.
5. "The repro job, allowed to fail, also failed in the last pipeline on `main`.": accepted.
6. "CI build logs for the branch and `main`": rejected. That half of the `build/` item is the published text, and this edit doesn't change it.
7. "holds the CI check scripts, excerpts from four CI job logs, and build and install logs.": accepted.

Reader:

- Answer 6, "Their logs are in the same folder.": deleted. The `build/` item says the folder holds the build and install logs.
- Answer 6, "The script headers explain how these runs differ from CI.": kept. It holds the qualifier for "in the same image": the runs used CI's images with `/etc/shadow` at mode 0600, podman behind the docker socket and Ubuntu's sq 0.33. Without it the paragraph would claim more than the logs show.
- Answer 7, "which differences between CI and the independent runs might affect the result": answered by the kept sentence. The headers of `ci-build.sh` and `install-stage.sh` list the differences, and none of them changes the packages or the dnf transaction.

## tracker-note-ci.md (note for the orchestrator and the publisher)

Cuts 1 to 12: all accepted.

Reader:

- Answer 6, "The job ran for 48 seconds on Ramen.": deleted. The next sentence became "The public log of [job 19099541445](...) ends like this:".
- Answer 6, the six tracker-edit sentences and the commit subject: merged into three sentences and the commit subject. They tell the publisher what to change, which is what the note is for, so they stay, only shorter.
- Answer 5, "check that the reproducibility failure affects the same packages on both branches": checked after the round. In both repro logs the only file diffoscope reports is `python3-pyzfs-2.4.5-1.qbs4.3.noarch.rpm`. Both texts now say "In both runs, only `python3-pyzfs` differed.", and `ci-jobs.txt` quotes the diffoscope header line of each run. This new sentence goes to round 2.
- Answer 5, "the saved hashes match the original artifacts": `ci-artifacts-sha256.txt` has the archive's sha256 (a56f4158...) and each package's, computed from the archive as downloaded, before the copy went to the lab host. The copy on the lab host has the same sha256.
- Answer 7: the note isn't a PR body and has no Testing fold. The install commands are in `install-stage.sh`, and `install-ci-artifacts.log` shows the packages from the original CI artifacts in the transaction.

## After the round

style-check: proof README `--kind issue` 0 failures, 1 warning (S6 on the `Models used:` line, which must stay one line); tracker note `--kind comment` 0 failures, 1 warning (its title heading, kept because the note is a file in the lane dir, not a GitHub comment). The W11 warning on the merged tracker-edit sentence was fixed by splitting it, and "It adds" became "The update adds" for a clear subject.
