# PREJUDGE-20261216-0441-1

I judged six rework items independently, without editing any of them. Judge model: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, every assistant message of this session). Final live read of each PR at 2026-12-16T04:52:11Z: every head matched the item's recorded head, and no comment or review was newer than the items. Full style-check output for each item is in `logs/<id>.style-check.txt`.

| Item | Decision | Reason | style-check (body / commit / shape) |
|---|---|---|---|
| RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14 | hold | The linked proof page (tracker 6a2a079) lists models only for issue #13. It has no section for PR #14 and doesn't match the item's models record: no code row and no 16 Dec GPT rounds. Fix: the pipeline (models_step.py, orchestrator) adds the #14 section and repoints the proof link; then re-judge. Every other check passed. | 0F/2W (W12, S11) / 0F/0W / 0F/0W |
| RESUBMIT-V3-Whonix-onion-grater-PR-16 | hold | The item has no title_file, so the executor keeps the live title "Group regex anchors, isolate opt-in profiles, fix merger [sec:mid]". That title names the changes this revision drops. Fix: lane RESUBMIT-V3-Whonix-onion-grater adds a title_file with its new_title; every other check passed. | 0F/0W / 0F/1W (S11 on `--complain`) / 0F/2W (size 84, same-stmt) |
| RESUBMIT-V3-anaconda-PR-42 | post | All checks pass. Tree 28bbc58b, title "Import only the RPM keys that dom0 update repositories use [sec:mid]". | 0F/0W / 0F/0W / 0F/0W |
| RESUBMIT-V3-anaconda-PR-43 | post | All checks pass. Tree 0b28108a, title "Do not auto-load kickstart or driver updates from OEMDRV [sec:mid]". | 0F/2W (T6, W11) / 0F/0W / 0F/0W |
| RESUBMIT-V3-anaconda-addon-PR-30 | post | pr-keep body edit. All checks pass, and ryrona2's one review point was answered and accepted. | 0F/1W (W12) / 0F/0W / 0F/0W |
| RESUBMIT-V3-builderv2-PR-272 | hold | The code comes from lane RESUBMIT-CODE-builderv2-w2. It ran on lanes4: its boot_id f5499e3c isn't aws2's, and its NOTES name the machine behind the aws4 alias. No transcript survives, so its author is unverified. Fix: a code lane writes the fix and test again on aws2 and runs a new shape round. | 0F/1W (W11) / 0F/1W (prefix) + 0F/0W / 0F/0W |

## Answers to the warnings

- W12 and S11 on the quBSD-14 body: the sentence quotes the broker's own spec as the security grounds, and the lane answered both in round 1. Not blocking.
- S11 on the onion-grater commit message: the "--" is the `--complain` option name, so the detector is wrong here.
- The shape "size" warning on onion-grater: 84 lines, 46 of them code. DECISION.md explains why no smaller change keeps Bisq 2, Haveno and OnionShare working.
- The shape "same-stmt" warning on onion-grater: the chained `response_rewriter` assignment is how the existing circuit-status rewriter is wired. Accepted.
- T6 and W11 on the anaconda-43 body: in this repository the change is a new patch in the queue, and the sentence names the file, label and boot option that the rule keys on. The lane answered both in its SUMMARY.
- W12 on the addon-30 body: both possessives are on qube names, which W12 allows.
- W11 on the builderv2-272 body: the sentence names the script, the buildinfo section and the path a reviewer looks up. The commit "prefix" warning: `sign_rpm:` is the plugin name and the PR's own title.

## How each check was made

The method was the same for every item:

- Bundles were verified and fetched into fresh clones from GitHub. Head trees were compared with `tree_hash` and with the last shape round's TREE file. Authors and trailers were checked, and so was merge-tree onto current main.
- Each body was diffed against the last prose round's cut text. Every difference is explained in that round's RESPONSES.md, or is PROOF_URL replaced by its permalink.
- Transcripts on aws2 were profiled by the model of every assistant message. lanes4 doesn't resolve.
- Each proof page was read at its permalink commit, for its models section and the body's numbers.
- Tags were checked against PRIORITY-REJUDGE-20261215, SEC-KIND-XFAM and SEC-KIND-SWEEP.

## Other notes (not blocking)

- The staging copy work-staging/OPS-RESUBMIT-APPLY-REPLY/resubmit_apply.py (15 Dec) still requires a `Models used:` line. The 16 Dec ops-stage copy accepts the one-sentence disclosure, and the executor must run that newer copy, or it will hold all three post items.
- BawdyAnarchist/quBSD#13 still shows `[sec:high]` in the 04:07Z snapshot. Its `[sec:low]` retitle (PRIORITY-REJUDGE-20261215) has not gone out yet. #14 already carries `[sec:low]`.
- The anaconda-43 proof page mentions our `lab-capacity.sh` helper. That's internal vocabulary on a published page; for a docs refresh, not this item.

## Models

| Step | Model |
|---|---|
| All checks, the style-check runs, the verdicts and this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`; no refusal fallback) |
| council.py | not run |
