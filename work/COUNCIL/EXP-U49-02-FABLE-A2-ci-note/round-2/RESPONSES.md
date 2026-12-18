# Responses, EXP-U49-02-FABLE-A2-ci-note round 2 (author anthropic/claude-opus-5-5)

Critic and reader for both texts: openai/gpt-6.3-astra (all four calls). Result: clean, 0 open reader points. This is the last round. The final texts are the cut texts with the changes below.

## proof-readme-ci-lines.md

Cuts:

1. DELETE " successfully": accepted. "installed that pipeline's packages" states the result, and the linked log shows `Complete!` and exit 0.
2. "The script headers explain the differences from CI.": accepted.
3. "CI build logs for the branch and `main`": rejected, as in round 1. That half of the `build/` item is published text outside this edit.

Reader:

- Answer 6, "The script headers explain the differences from CI.": kept, as in round 1. It qualifies "in the same image", because the runs used CI's images with `/etc/shadow` at mode 0600.
- Answer 6, both sentences of the `build/` item: kept. The item is the folder index under "Files" on the proof page.
- Answer 5, "Has the install job since passed in CI?": not yet. Pipeline 3215604896 is still the latest for `pr-5` (GitLab API, 18 Dec), and nobody has rerun it. Nothing in the text depends on a rerun.

## tracker-note-ci.md

Cuts 1 to 6: all accepted.

Reader:

- Answer 6, "Its digest is `sha256:5087f906...`, matching main's passing install job on 4 Dec.": kept. It shows that the image did not change between main's passing run and the PR's failed one.
- Answer 6, "It adds 12 files ... (see `README.diff`)." and the commit subject: kept. They are the publisher's instructions.
- Answer 5, "the proof files contain no signed download URLs": checked. The only signed URL was the CDN request in the failed job log, and `ci-jobs.txt` shortens its query string. A scan of the new folder for `Signature=`, `token=`, `Expires=`, `KeyName=` and `URLPrefix=` finds nothing.
- Answer 5, "the archived packages match the recorded hashes": `ci-artifacts-sha256.txt` was computed from the downloaded archive, and the lab-host copy has the same archive sha256.

## After the round

style-check: proof README `--kind issue` 0 failures, 1 warning (S6 on the `Models used:` line); tracker note `--kind comment` 0 failures, 1 warning (the title heading of a lane file). Both warnings are answered in the lane summary.
