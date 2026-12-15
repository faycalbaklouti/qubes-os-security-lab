# EXP-U51-01-FABLE lane notes

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-14T16:13:59Z
guide read: qubes-mgmt-salt-dom0-virtual-machines 2026-12-14T16:13:59Z
guide read: qubes-doc 2026-12-14T16:13:59Z
rules read: BRIEF, PROOF-RULES, ISSUE-FIX-RULES, CLARITY-RULES, EXP-RULES, REVIEW-RULES, KIT-RULES, families/management 2026-12-14T16:13:59Z

route note 2026-12-14T18:02:47Z: the session moved from anthropic/claude-fable-5-2 to ai-gateway-anthropic/claude-fable-5-2 at about 16:28 UTC (retry engine, same model, other route); everything after that, including the patch, is written on that route.
skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication, qubes-maintainer-review (section 0b) 2026-12-14T18:02:47Z
guide read: qubes-mgmt-salt-dom0-virtual-machines (before the first edit) 2026-12-14T18:02:47Z

## Owner note (qubes-code-quality C1.2)
Owner: the gui_common macro in qvm/template-gui.jinja (lines 63-83 on main e0836d5) is the only code that writes an interface qube's entries in include/admin-global-ro and include/admin-global-rwx; its input is pillar qvm:<name>:admin-global-permissions.
Existing helper or idiom: file.replace as in qvm/usb-keyboard.sls:37-49 (8522468); no fixture or test framework in the repository (guide: none, openQA covers install-time states).
Sibling entry points: qvm/sys-gui.sls, qvm/sys-gui-gpu.sls and qvm/sys-gui-vnc.sls all call gui_common(defaults.name); qvm/sys-audio.sls appends to include/admin-local-ro with no pillar switch (not touched).
Places this patch will change: qvm/template-gui.jinja only, the two admin-global blocks.

## Must keep working (C1.5), written before the patch
1. A new setup with the shipped pillar (rwx): three entries in admin-global-rwx, global write calls from sys-gui succeed.
2. A new setup with ro: three entries in admin-global-ro only, global read calls succeed, write calls refused.
3. ro back to rwx.
4. A second run with an unchanged pillar changes nothing.
5. Entries of another interface qube, a user's own rule, a commented-out line, the header and the !include line stay.
6. Owner, group and mode of the include files; no extra file in include/.
7. The calls every interface qube gets from 50-gui-<name>.policy and admin-local-rwx (admin.vm.List and the local calls on qubes it serves) in every mode.
8. The three states that use the macro render for every pillar value.
9. test=True changes nothing.

## Second run of this lane (the first ended at 18:32 UTC without STATUS)
skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-14T18:51:30Z
guide read: qubes-mgmt-salt-dom0-virtual-machines, families/management 2026-12-14T18:51:30Z
rules read: BRIEF, PROOF-RULES, ISSUE-FIX-RULES, CLARITY-RULES, EXP-RULES, REVIEW-RULES, JUDGE-QUEUE/README 2026-12-14T18:51:30Z
route note 2026-12-14T18:51:30Z: this run started on anthropic/claude-fable-5-2 at 18:34 UTC and moved to ai-gateway-anthropic/claude-fable-5-2 at about 18:45 UTC (retry engine, same model, other route).
state found 2026-12-14T18:51:30Z: private lab on the third KVM host alive (dom0 boot_id 6c352d34-25c6-4b81-9e51-e97b31eee85a), stock 4.3.19 installed, no interface qube, include files clean; stock run log complete (10 checks, 8 fail); draft diff uncommitted in scratch/src/salt-vm on branch gui-global-permissions; council round 1 (plan) answered, no later round run.

## Patch written (2026-12-14T19:18:11Z), model claude-fable-5-2 on the ai-gateway-anthropic route
Commit 3a2e74eb83aa1ccc5703930513bd137cf35ce5b3 on main e0836d5, tree af8ca7f581a7fdd41994033969cd7b267706592d, +15 -15 in qvm/template-gui.jinja (30 changed lines, C3.1 limit not exceeded).
Owner (C1.2), corrected: the name gui_common receives is not always a literal; load() applies pillar qvm:<state>:name to defaults in place, so the pattern escapes the name.
Hunk reasons (C0.1): the loop with if/else puts grant and removal for one include file under one state ID; file.replace removes the entries pillar doesn't set; regex_escape because the name can come from pillar and may contain a dot; backup: False because a .bak file in include/ would show up in policy tools.
Duplication counts (C3.7): pillar lookup of admin-global-permissions: 2 places on base, 1 on head. Grant block (three allow lines): 2 on base, 1 on head. file.append states for the global includes: 2 on base, 1 on head. file.replace: 0 on base, 1 on head (new behaviour, one place).
Must keep working, added: 10. ro back to rwx directly (the ro entries go). 11. the three callers render the same states. 12. a qube named sys.gui next to sys-gui loses only its own entries.
Commit message check: style-check --kind commit-msg: 0 failures, 0 warnings (INFO only: S2 and S3 prompts, re-read: the passive sentences have the topic as subject).

## Lab run 1 discarded (2026-12-14T19:29:04Z)
The first start of the five arms (19:16 UTC) gave "14 checks, 10 failed" for the fix arm too. Cause, checked in dom0: the installed macro file was the fixed one (sha256 64bebbc2...), but Salt rendered its cached copy of the previous arm (/var/cache/salt/minion/files/base/qvm/template-gui.jinja, sha256 8043389f... = main). Salt's local fileserver keeps "hash:mtime" per file (roots/hash/base/qvm/template-gui.jinja.hash.md5 = ea98e150...:1797206400.0) and reuses the hash while the mtime is unchanged. My four test RPMs share one changelog date, and rpmbuild clamps file mtimes to it (2026-12-14 00:00:00 UTC = 1797206400), so main and fix installed the file with the same mtime. The main arm itself was valid (stock to main changed the mtime); the fix arm was not, and the run was stopped before the other arms.
Second start (19:28 UTC): run-arms.sh now runs "qubesctl saltutil.clear_cache; qubesctl saltutil.sync_all refresh=true" after each install, the two commands the post-install scripts of the Salt base packages run; the transcript says why. All five arms are run again with the same script.
Follow-up for our tracker (non-security, no user report, not sent): this package's %post doesn't clear Salt's cache, so a package update that keeps a formula file's mtime would leave Salt rendering the old cached file. Whether two official builds can carry the same mtime was not checked.

## Lab run 2 stopped, run 3 started (2026-12-14T19:43:22Z)
Run 2 gave main 10 of 14 failed and the fix 0 of 14 failed (valid for the patch), but step 5 of my test called qubes-policy-lint without --include-service, so every build printed "wrong number of fields" for the three-field lines of an include file. With --include-service the linter exits 0 on both files (checked in dom0). The test now calls it that way and counts its exit code in check 5, and check 4 also compares the policy decisions for no key (lost: 48 admin-global-ro, 66 admin-global-rwx; the 6 global read decisions that stay come from 50-gui-sys-gui.policy). Run 2 was stopped during the reverted arm; all five arms run again with the final script (sha256 in the transcripts' folder).

## Lab run 3 complete, council rounds 2 to 4 queued (2026-12-14T20:18:20Z)
Run 3 (final script, sha256 e32fdc81...): stock 4.3.19-1 11 of 15 fail, main e0836d5 11 of 15 fail, the fix 3a2e74eb 0 fail, the fix reverted 0df0adc 11 of 15 fail, the fix on release4.3 12331ef 0 fail. The report's steps on the stock package create a qube from sys-gui after the change to ro; the control (ro before the first setup) is refused. Lab VM powered off (qemu gone by 20:19 UTC, the host shows 0 of 1 private labs), its disk kept until the council settles the patch.
Council: the shared critic queue is long (57 council runs waiting for 16 slots at 20:13 UTC), so round 2 (patch, started 19:45), round 3 (shape on tree af8ca7f5, started 20:10) and round 4 (prose: PR text and ticket, started now) wait side by side. Rule kept: any change of the commit repeats the shape round on the new tree and the prose round on texts written again from the final diff.
skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-14T20:18:20Z (no compaction since 18:51 UTC; re-read D0 to D6 before writing the texts)

## Kernel restart (2026-12-14T20:41:26Z)
Both eval kernels of this session restarted at about 20:30 UTC (the conversation itself is intact, no compaction). The helpers now live on disk (scratch/helpers.py, scratch/delivery.py); the planned PR text regenerates byte for byte from work/planned/pr-visible.md and the run-3 transcripts. The two council runs (rounds 2 and 4) and their watches survived.
skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-14T20:41:26Z (still in context from 18:51 UTC; D0 to D6 and C8 re-read for the texts)
Tracker note corrected: the revert excerpt in tracker-notes/gui-domain-revert-leaves-policy.md was not verbatim (it left out the three admin-global-ro lines the same command printed); replaced by the lines of run-stock-4.3.19.log step 9, with the reason the ro lines are there. Added a "Not tested" paragraph for the unconfirmed lead (a qube restored from a backup under the name sys-gui).

## Model switch (2026-12-14T21:09:16Z)
The retry engine moved this session from ai-gateway-anthropic/claude-fable-5-2 to anthropic/claude-opus-5-5 at about 21:09 UTC (Fable's route failed). Written by Fable 5.2 before the switch: the patch, every commit message wording including the final one (work/commit-msg.txt, written and style-checked just before the switch), PLAN.md, the PR text and ticket as queued for the prose round, the proof README, the tracker notes. From here on, anything written is by Claude Opus 5.5 until the session returns to Fable: the commit amend that applies Fable's message (mechanical), the round-2 RESPONSES.md, any later text change, SUMMARY.md and the queue item. No code is written after the switch; the tree stays af8ca7f5.

## Context compaction (2026-12-14T21:18:01Z)
skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-14T21:18:01Z (re-read after the compaction; repository guide qubes-mgmt-salt-dom0-virtual-machines read before the first edit at 18:5x UTC, no code edit since). The session transcript shows anthropic/claude-opus-5-5 answering since 21:08:11 UTC, so the round-2 RESPONSES.md and any later text change are Opus 5.5's.

## Lab removed (2026-12-14T21:38:32Z)
On e2e1 (boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590): no qemu process used /srv/e2e/u51f (the VM had been off since 20:19 UTC; the second boot at 20:58 UTC got NO_CAPACITY and never started). The run-3 logs there matched the local copies byte for byte; the driver logs were copied to scratch/lablogs/e2e1-final/. Then /srv/e2e/u51f (scripts, logs, the 896 MB qcow2 overlay, a stale vnc socket) was removed. No throwaway qube remains: every run ended with the cleanup step, and the VM itself is gone.

## Model route switch and council end (2026-12-14T22:11:31Z)
At about 22:05 UTC the retry engine moved the session from anthropic/claude-opus-5-5 to ai-gateway-anthropic/claude-opus-5-5 (same model, other route). Round 6 (confirmation round on the texts as posted) was clean; its answers, SUMMARY.md and the queue item are by Claude Opus 5.5. The posted texts are byte-identical to round-6/inputs.

## Resume 2026-12-15

skills loaded: qubes-submission-council, qubes-description-quality, qubes-code-quality (guide read: qubes-mgmt-salt-dom0-virtual-machines), clear-human-communication 2026-12-15T09:39:37Z

skills loaded: qubes-description-quality (D0-D6, templates.md), clear-human-communication, qubes-submission-council 2026-12-15T10:33:39Z (this run: anthropic/claude-opus-5-5, the writer gate's choice since 10:19 UTC; repository guide qubes-mgmt-salt-dom0-virtual-machines read on 14 Dec before the only code edit, no code edit in this run)
state found 2026-12-15T10:33:39Z: no VM, lab disk or council run of this lane on e2e1, aws3 or aws4; round 7 (plan, shape) ran 09:45-09:53 UTC on Fable 5.1 as author, RESULT blocking with 5 points, no RESPONSES.md; PLAN.md already records decision (b); upstream main still e0836d5, release4.3 at 823040c3.
dup search repeated 2026-12-15T10:33:39Z: our submissions list, queue dirs, GitHub snapshot (09:56Z) and four anonymous searches (work/plan-checks/dup-search-20261215.json): no report of stale admin-global entries.

## Resume 2026-12-15, second run of the day

skills loaded: qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-15T11:01:47Z (this session: anthropic/claude-opus-5-5, the writer gate's choice at 10:53 UTC; no code edit in this run; repository guide qubes-mgmt-salt-dom0-virtual-machines read on 14 Dec before the only code edit)
state found 2026-12-15T11:01:47Z: attempts 7 and 8 ended on provider errors; council round 8 (prose, the ticket) was killed with attempt 7: only GPT 6.3 Astra answered (BLOCKING: none, 7 non-blocking points), the Gemini 4 Neon and Fable 5.2 critics left only work dirs; no council process of this lane running; no VM or lab disk of this lane anywhere (removed 14 Dec 21:38 UTC).
council round 8 (second start, prose, the ticket) 11:05-11:15 UTC: clean (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 in the Fable 5.2 slot), every point answered in round-8/RESPONSES.md; four points accepted (title, variants, #11323 attribution, admin-global-ro cleanup after removing the key, from run-stock-4.3.19.log step 4, lines 451-458); step 3's template checked: qvm/sys-gui.sls installs fedora-44-xfce on release4.3 and main.
council round 9 (prose, confirmation) 11:25-11:36 UTC: clean, every verdict "ready", no text change; ticket body sha256 67b29796..., title "sys-gui keeps global write access after its permissions are lowered to ro [sec:low]".
2026-12-15T11:38:06Z: queue item JUDGE-QUEUE/items/EXP-U51-01-FABLE-issue.json written (new-issue, Bug report template, body = round-9 input). Item B (new-pr) waits for the issue number: STATUS blocked: waiting for the issue number. No code edit in this run; tree af8ca7f581a7fdd41994033969cd7b267706592d unchanged.

## Resume 2026-12-15, after the issue was posted

skills loaded: qubes-submission-council, qubes-description-quality, qubes-code-quality (guide read: qubes-mgmt-salt-dom0-virtual-machines), clear-human-communication 2026-12-15T13:34:08Z (this session: anthropic/claude-opus-5-5 from 12:54 UTC, with 5 messages on ai-gateway-anthropic/claude-opus-5-5 at about 12:57 UTC; the writer gate found Fable unavailable)
state found before the first edit: no VM, lab disk or council run of this lane on e2e1, aws3 or aws4; QubesOS/qubes-issues#11416 open, labels P: default and needs diagnosis, no comment or linked item (snapshot 13:08:50Z); upstream main e0836d5 and release4.3 823040c3 unchanged (git ls-remote); our fork has no branch gui-global-permissions; checkout at 465165c9, tree af8ca7f5, clean, no hooks, commit.gpgsign false.
no new council round for the PR item: the pre-judge's verdict of 14 Dec 22:23Z says "placeholder substitution only, so no new council round is needed". checks/pr-body-vs-round-6.diff (12 changed lines: five proof links and the Fixes line) and checks/commit-msg-vs-round-6.diff (the Fixes line) show the substitution and nothing else.
2026-12-15T13:34:49Z: commit re-made with git commit-tree from patch/commit-msg-final.txt (Fixes QubesOS/qubes-issues#11416): 1b75990bbdc767e9c7b9eed73998c64f8f1c2bd5, tree af8ca7f5, parent e0836d5, author date kept, unsigned, no trailer; patch record regenerated, its diff part identical to the shape-reviewed patch.
style-check: pr-body 0 FAIL 1 WARN (S6 on the model line), commit-msg 0 FAIL 0 WARN, shape on 1b75990b 0 FAIL 0 WARN (tree af8ca7f5).
bundle rebuilt (sha256 6ff33937...), checked like post_apply.py's rebuild in a fresh depth-50 clone of upstream main (verify ok, one commit, base on main, tree af8ca7f5, our author); cherry-pick onto release4.3 823040c3 gives tree f5e23870, the tested arm 12331ef. Scratch clone and worktree removed.
2026-12-15T13:43:31Z: queue item JUDGE-QUEUE/items/EXP-U51-01-FABLE-pr.json written (new-pr, sha256 f9a2566e...). No code edit in this run; tree af8ca7f581a7fdd41994033969cd7b267706592d unchanged.
