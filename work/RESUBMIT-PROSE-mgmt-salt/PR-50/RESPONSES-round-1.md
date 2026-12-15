# Round 1 (plan): answers

Council RESUBMIT-PROSE-mgmt-salt-50, round 1, plan `RESUBMIT-PROSE-mgmt-salt/PR-50/PLAN.md`. Author: Claude Opus 5.5. Result: blocking (GPT 6.3 Astra 2 blocking points, Gemini 4 Neon 3; Gemini 4 Carbon timed out after 900 s and gave no critique). Both valid critics chose option B. The answers below refer to `PR-50/body.md` v3 (written after this round), which round 2 judges.

## Record note: a forked session shared this round's folder

A forked copy of this lane's session (memory reflection run 1, 13:29-13:34 UTC, transcript under `~/.omo/memory/agents/resubmit-prose-mgmt-salt-7137985f/runtime/reflection/runs/reflection-run-1/` on the lane host) ran this lane's task unsupervised. It wrote an earlier PLAN.md and body.md into the lab-host lane folder, and it started its own round 1 at 13:32:52, which wrote a SUMMARY.md at 13:48:08 (GPT 74 s, Neon 294 s, Carbon timeout). This lane's round 1 started at 13:40:14 on the PLAN.md that is in `inputs/` now. Its SUMMARY.md (13:55:14) replaced the fork's on the lane host and on the lab host. The three critic files are this run's: their write times (GPT 13:44:48, Neon 13:46:35, Carbon 13:55:14) match the durations in this SUMMARY.md (273, 380 and 900 s from 13:40:14), and the GPT and Neon texts discuss this plan's options A, B and C, the README context and the restore log, which the fork's run didn't have. The fork's carbon critic removed the shared `work-ai-gateway_gemini_gemini-4-carbon` folder when it ended at 13:48, which probably caused this run's Carbon timeout. The fork's body.md and PLAN.md on the lab host were overwritten by this lane's files; nothing of the fork's was queued.

## GPT 6.3 Astra

Blocking:

1. The restore trace was left out of the folds. Accepted. `logs/restore-.log` from the published proof (tracker commit 5b975265, 2,510 bytes, byte for byte) is now the first fold, "Setup: the backup that holds a qube named disp-mgmt-work, restored with qvm-backup-restore --paranoid-mode". It shows the paranoid-mode command and the `created-by-disp-backup-restore` tag. Its line about the unset global `management_dispvm` stays verbatim and needs no note: it says the setting was changed for the restore command only, and qubesctl doesn't read it, because `ManageVM` takes the target's own property (`self.mgmt_template = vm.management_dispvm`, `qubessalt/__init__.py` line 73 on `main`), and every test qube had `management_dispvm mgmt-dvm` set (`logs/setup.log` in the proof). The link to the proof README stays; the raw logs are in its folder. The body is 58,023 characters, under GitHub's 65,536.
2. "Normal use and nine failure cases" grouped distinct outcomes. Accepted. The count is gone. The text says "Normal runs worked as on `main`. Failures and interruptions were compared with `main`, and the test record has each result with its log." Each fold's `<summary>` names the runs it holds.

Non-blocking:

3. Lead with the impact once. Accepted: one symptom sentence. The grounds paragraph adds only the attacker, what they control and the precondition, and the table is the only before-and-after statement.
4. "A backup qube whose name must match a target" was imprecise. Accepted: "One of them only has to carry the name of the management DispVM that qubesctl uses for the target, `disp-mgmt-<target>`." The shared-prefix clash isn't mentioned.
5. Keep cause, refusal and the name rationale together, without the qrexec service list. Accepted (third paragraph; no service names).
6. Separate cleanup from recovery. Accepted: "If anything fails after the DispVM is created and before it runs, qubesctl now removes it". The leftovers after SIGKILL or Ctrl-C during creation or start get their own paragraph with the next-run refusal and the `qvm-kill` and `qvm-remove` steps.
7. Keep the 4.3 guard visible, without claiming the branch ran, and say core-admin `main` was read, not tested. Accepted: two sentences give the reason and the effect ("so Ctrl-C still stops qubesctl", the exit status 130 seen in `logs/interrupt-fix-while-the-DispVM-starts.log`). There is no claim that a log shows the branch. The untested case: "qubesd from core-admin `main` cancels a start on kill, so this shouldn't happen there (read in the source, not tested)."
8. Give B one visible example. Accepted as a table of three rows (D1.3 allows one table of at most three rows): the shipped package and `main` in one row, this change, this change reverted; columns for the restored qube started, a command run as root in the target, and the target's pillar in the restored qube. No terminal block, following Neon's point on repetition.
9. Keep verification specific to the tested tree. Accepted in part. The table rows say what ran ("4.2.4-1 as shipped, and built from `main`", "built with this change", "built with this change reverted"), and "three arms" isn't used. The build commit `9c7d05b0` with the same tree as `17909d5f`, the build hashes and the lint result stay on the proof page (D2.5: no version strings or hashes beyond the release and the changed package in the visible text).
10. Keep to the current revision. Accepted: no #10243, backport, shared prefix, worker race, stale rules or PR history, and no claim that the rules always disappear.
11. "Management disposable" in the user-facing sentences. Rejected. W9 asks for one term per referent, and the referent is the DispVM object `disp-mgmt-<target>`: the title, the commit subject and body, and the error messages in `qubessalt/__init__.py` all call it a DispVM. Two names for one object in one short text would read as two objects.
12. Title, issue line and disclosure order, the model line from the finished review, the permalink, D6. Accepted. Order after the folds: `Fixes QubesOS/qubes-issues#11412`, the model line, `Written with AI assistance.`. The permalink's commit 5b975265 is on the tracker's `main`, and its README has the same SHA-256 as the lane copy (6b9226ff...). `style-check --kind pr-body` on the assembled body: 0 failures, 1 warning (the model line, one sentence in its required form). The critics of this lane's rounds are added to the model line if a model not yet named answers.

## Gemini 4 Neon

Blocking:

13. Option B repeated the attack and the before/after result. Accepted, the same change as point 3.
14. "Three arms" and "nine failure cases". Accepted: neither phrase is in the text; the table names the tested states, and failures are "compared with `main`", with each result in the record.
15. The `Fixes` line was listed twice in the plan. Accepted: it appears once, after the folds, before the model line.

Non-blocking:

16. Split the overloaded third paragraph. Accepted: cause, fix and name in one paragraph; leftovers in a second; cleanup, the 4.3 guard and the untested case in a third.
17. D0 guardrails. Accepted: sentence 1 has no backticks; no sentence has more than two identifiers (the checker reports no W11); no possessive on an identifier; the 90-second hang of an earlier tree is gone, and the guard is stated as a reason.
18. `work` in the visible text. Accepted: the quoted error reads "VM disp-mgmt-<target> already exists"; `work` appears only in the fold summaries and the logs.
19. Calibrate the grounds (private volume, limits). Accepted in part. The text says the attacker chooses the names and the private-volume contents, and states the effect as root in an existing qube that wasn't in the backup, with no claim about dom0. The two limits in FACTS.md (the rules last for one run; no claim on how the attacker learns the name) stay on the proof page. D6 row 5 allows one visible limitation, and the one that changes a merge decision is the next-run refusal after a leftover. "Only for one run" would also understate root in the target without evidence of what root can change there.
20. Two mechanical checks: the paranoid-mode tag in the folds, and the checker on the assembled body. Accepted: the new first fold shows the tag; the checker ran on the full body, folds included (0 failures, 1 warning).

## Gemini 4 Carbon

21. Timed out after 900 s with an empty answer (see the record note). Not counted. Round 2 runs it again.

## Choice

22. Option B with the three-row result table as its one example, the restore log as the first fold, then the code lane's five folds byte for byte, then the trailer. Recorded at the end of PLAN.md.
