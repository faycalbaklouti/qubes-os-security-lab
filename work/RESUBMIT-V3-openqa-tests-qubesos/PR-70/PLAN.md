# Plan: QubesOS/openqa-tests-qubesos#70 to the 15 Dec standard

Author: Claude Opus 5.5 (lane RESUBMIT-V3-openqa-tests-qubesos), 16 Dec 2026. Code author: Claude Fable 5.2 (lane EXP-U46-FABLE-PR, 14 Dec).

Problem. PR #70 stops the openQA trigger API from restoring the symlinks of a PR's repo archive, through which it moves server files into a published build or publishes links to them. The code meets the rules, but the description has 608 visible words, a table of test results in the visible text, four folds of full logs and the older `Models used:` line.

## Code: options

- A. Keep commit `077adcd` (tree `e407fbde`) and queue `pr-keep`. One commit, one file, no tests in this repository to split off. DECISION.md has the owner note and the duplication counts (2 copies on `main`, 1 helper on the head).
- B. Shrink the helper: drop its comments, or check only the top-level `repo` symlink. Checking only `repo` leaves the published symlinks to `/etc`. The comments say why the three name checks keep link and target inside the temporary directory, which a reviewer would otherwise have to work out.
- C. Split the commit: move the block into the helper first, then switch to `zipfile`. Two commits for one logical change. marmarek's own change to the same lines, 500709b, is one commit.

Choice: A. Evidence: DECISION.md, the shape round on `e407fbde`, and 500709b.

## Text: what the reader needs first

marmarek wrote this API and 500709b, and runs the server. He needs, in order: what a PR author can make the API do; the security grounds (attacker, what they control, boundary, precondition, what was shown); the cause and the fix in behaviour terms; why not keep `unzip`; the one behaviour change (modes from the service umask). The testing goes into the bold fold.

## Text: options

- A. A body as short as this repository's merged explanations (#49, #46 and #51 have 51 to 87 words): one paragraph of problem and security grounds, one of cause and fix with the reason for `zipfile` and the change of modes and times, then the bold "Testing and verification" fold with three to five sentences and the proof link, then one plain fold per run (before, after, the real-archive regression check) with the commands and their decisive output lines, then the disclosure sentence.
- B. Keep the visible table of the three cases. Before and after are quick to scan, but that is test evidence in the visible text, which marmarek asked to keep out ("That information is useful, but should not be mixed with the actual description", 15 Dec).
- C. Two sentences and the proof link. This leaves out the security grounds that a `sec` item must show in its first lines, and the mode change.

Choice: A. Evidence: the guide (section 6: the norm is a sentence or three, run links and logs in a fold), marmarek's 15 Dec request, D2.1 of the description skill.

## Placement of the facts

- Visible: the symptom; the grounds (PR author without write access; controls the repo archive, inferred from the pipeline settings of three projects and marked as inferred; the boundary is the published build directory against the other files of the openQA server; the precondition is an `openQArun` from an allow-listed user, and the API takes the PR head at the time it handles the request; shown on a test openQA instance: server files moved into the published build and were served, and symlinks to files outside it were published); the cause (`unzip` restores symlinks, and the rename loop follows a symlinked `repo`); the fix (`zipfile`, publish only `repo/`, re-create only a symlink whose target is the bare name of a regular file beside it, refuse any other); why not check after `unzip` (one sentence); the change of modes and times.
- Testing fold: where it ran (openSUSE's openQA container image, Apache and two nginx configurations, the API under uwsgi), before and after for the crafted archives, which web server served what, the three real archives published as on `main`, the reverted run, the 59-archive function check, what wasn't covered (no real PR, nothing sent to openqa.qubes-os.org, no worker ran the jobs), and the proof link.
- Trace folds, one per run: before (`main`), after (the fix), the regression check (the real qubes-core-qrexec archive on both), the reverted run and the function-level check, each with the commands and their decisive lines from the published logs.
- Dropped (on the proof page only): version lists, nginx and uwsgi set-up, owners and modes, the ETag observation on openqa.qubes-os.org, the count of `openQArun` comments, the edge-case table.
- Last line: `Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on a test openQA instance, with nothing checked by hand.` No `Fixes` line, because no issue exists.

## Decision

After plan rounds 1 and 2 (GPT 6.3 Astra; answers in `round-1/RESPONSES.md` and `round-2/RESPONSES.md`): code A, keep commit `077adcd` (tree `e407fbde`, shape round 1 `ship`); text A, with the test set-up moved into the bold fold, one plain fold per run (before, after, regression, reverted, function check), and both modes and times in the behaviour change.

## Hold fix 1 (16 Dec, pre-judge verdict of 04:57 UTC)

Author: Claude Opus 5.5, this lane.

- PROOF_URL. The body's testing fold ended with the placeholder `PROOF_URL`, and the item had no `proof_published_from`, so the placeholder would have been posted. It is now the permalink of the proof README at tracker commit 4c136ed (https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4c136ed641f0215b16a3496d547ee3b059851530/proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/README.md), with no punctuation after it. No other byte of the body changed: `diff body.pre-holdfix-1.md body.md` shows only that line. The queue format leaves this substitution to the publisher ("write PROOF_URL in your text where the link goes; the publisher replaces it with the permalink"). No sentence was written or cut, so no new plan or prose round was run. A third round would be the last one allowed, and it would have no text decision to judge. The title is unchanged. style-check: 0 failures, 0 warnings; render_md.py: 0 errors, 0 warnings.
- Proof page model list. The tracker is read only for this lane. The brief says the pipeline writes the 'Models used for each step' table from the item's `models` field (`ops/tools/models_step.py`), not the lane. That tool skips any item that has a `verdicts/<id>.json`, which is why it didn't write the table for this item at 05:55 UTC. The `models` field is complete, with one key per step, and now records this hold fix too. Before the next pre-judge, the orchestrator runs `models_step.py RESUBMIT-V3-openqa-tests-qubesos-PR-70` or supersedes the verdict. That run also points the body's proof link at the new tracker commit. The tool leaves the 14 Dec one-line `Models used:` line above the table, as on the other proof pages it handled (for example `proofs/QubesOS__qubes-anaconda__42/README.md`). Removing it means editing the tracker, which is the orchestrator's call.
