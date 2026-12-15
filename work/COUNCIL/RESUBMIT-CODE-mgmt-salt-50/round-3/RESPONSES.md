# Responses to council round 3 (patch), QubesOS/qubes-mgmt-salt#50

Author: anthropic/claude-fable-5-2, 2026-12-14. Round 3 was clean: three valid critiques, no blocking point. Every non-blocking point is answered below: fixed (in the text or in the code that owns the state, no new branch), fixed with a new branch (none), out of scope as its own tracker item, or rejected with the reason.

Diff against main f3619c8a before this round: `1 file changed, 11 insertions(+), 12 deletions(-)` (09f20de6, tree c4bdb40c, two hunks). After the critics' points: the same diff and the same tree (83c67aa1); only the commit message changed. The live run finished between the start of the round and these answers, so the answers can use its results. One of them led to a code change after the round, which the last section explains: `1 file changed, 15 insertions(+), 12 deletions(-)` (9c7d05b0, tree 2875bb75, two hunks). The commit on the PR has 16 insertions and 12 deletions. Round 4 judges that change.

## openai/gpt-6.3-astra

1. Creation in `salt_call()`, outside `try`, same name limit, template and label, unconditional start, the comment. **Kept.**
2. The two hunks, deletion by name only on `QubesVMNotStartedError`, the existing no-response handler, #10243 and a guard around the deletion left out, `return_data` unchanged. **Kept, except the guard.** The live run reproduced a failure of the deletion on the installed package, so a guard for that one exception came back (last section).
3. Keep the stable name; record the collision behaviour in the proof. **Accepted.** The shared-prefix step ran on main and on the patch: at once, one target fails with "VM disp-mgmt-... already exists" and the other completes; one after the other, both work; nothing is left. FACTS.md lists it.
4. Subject, impact first, rules and pillar, paranoid-mode precondition, `Fixes` line: keep, one replacement commit. **Kept.**
5. Paragraph 3, first two sentences (S6, T2, T3, S3, W2). **Fixed.** "A DispVM that an earlier call left behind now makes the next call for its target fail. auto_cleanup doesn't remove a DispVM that never started, so remove it in the cleanup when setup or start fails." I kept the first sentence, which the proposed text drops: it is the reason the cleanup changes at all (main picked such a DispVM up again), and Opus asked for it in this round and the last.
6. The killed-qubesctl sentence states the wrong condition (W4, T7). **Fixed**, with the condition the critic names: "If an interrupted run still leaves its DispVM behind, later calls for that target will fail until the user removes it with qvm-kill or qvm-remove." The live run confirmed it three ways with the patch: after SIGKILL while salt ran (`qvm-kill`), after Ctrl-C while the DispVM was being created (`qvm-remove`, the leftover is halted) and after Ctrl-C in the first second of its start (`qvm-kill`). Each time the next call printed "VM disp-mgmt-... already exists" and the call after the removal worked.
7. Finish the main, patched and reverted runs; name the scratch pair as such; traces in the PR folds. **Accepted.** FACTS.md calls the pair a scratch template and an AppVM based on it and says the Whonix qubes were not run.

## ai-gateway/gemini/gemini-4-neon

1. Paragraph 1 and 2 both in the present tense read as a contradiction (T2, T3, S4, W4). **Fixed.** Paragraph 1 is now in the past tense ("could get", "used", "gave", "copied"), which Opus asked for too with a maintainer example. Paragraph 2 keeps the present for what the code does now; "will" is used for the one consequence a user meets later ("later calls for that target will fail").
2. Paragraph 3 (W2, W4, W7, S3, S4, S6, T3). **Fixed.** One proposition per sentence, "when setup or start fails" instead of the nominal and passive clauses, no "also when", no "such a DispVM", "now" once, "will fail" for the later consequence.
3. Paragraph 1, "qube" three times and two different "it" (W7, T3). **Fixed.** Sentence 1 names "a target qube" and "that target"; sentence 3 ends "to that qube".
4. Move `return_data = "NO RESULT"` above the creation comment. **Rejected.** The statement can't raise and takes no time, so its position doesn't change what a signal can interrupt: the window is the wait inside `add_new_vm()`. The line stays directly above `try:`, where main has had it since 0e35693. The other two critics of this round read it the same way (GPT: "needs no separate cleanup in this revision"; Opus: "moving it would only be unrelated churn"). The tree therefore stays the one the live run tested.
5. Hold the push until every arm is done; a handler around the deletion only if a failure arm reproduces the race; the killed-run sentence must match the run; shape review, signature, new PR body. **Accepted.** The missing-domain race at the deletion did not occur in any step, so there is no handler for it. The last section covers the one case where the deletion did fail, with another exception.

## anthropic/claude-opus-5-5

1. Don't push before the end-to-end arms; the three back-to-back calls and the template and `-dvm` pair decide. **Done, both pass with the patch.** Three `salt_call()` calls for a running target with no delay: qubesd logged create, start and removal three times and all three returned. The scratch template and the AppVM based on it, which map to one 31-character DispVM name, in one qubesctl call: both returned `True`, and qubesd logged create, start and removal twice. The restored-qube arms: 4.2.4-1 and main gave the restored qube root in the target and the target's pillar; the patch refused with "VM disp-mgmt-... already exists" and left the restored qube as it was, halted or running. The reverted arm is in the same run.
2. Past tense for the old behaviour (S4, T2). **Fixed**, with the two proposed sentences, except "to that qube" for the last "into it" (Gemini 3).
3. Sentence 1 (W7, W9). **Fixed** with the proposed sentence.
4. "If qubesctl is killed before its cleanup" (W7). **Fixed**, see GPT 6. Both steps the critic names showed the refusal and the recovery.
5. Optional rewrite of paragraph 3. **Fixed**, see GPT 5.

## One finding of the live run that the rounds didn't have, and the code change it led to

With tree c4bdb40c on Qubes OS 4.3.2 (qubes-core-dom0 4.3.53, the version in the `current` repository), Ctrl-C 0.3 s after qubesd logged the DispVM's start left the DispVM running, as on main, and qubesctl did not exit within 90 s; one worker process was still alive. On main the same step exited with status 130. A direct call of `salt_call()` with qubesctl's signal handlers and the same timing showed why:

    salt_call raised QubesVMNotHaltedError: Domain is not powered off: 'disp-mgmt-<target>', 8.0 s after it was called
      raised while handling QubesVMNotStartedError: Domain is powered off: 'disp-mgmt-<target>'
      raised while handling SystemExit: 130

The qubesd in 4.3 can't cancel a start: `kill()` answers "not started" while the start goes on (core-admin main cancels it since 9bb1f6d8, which release4.3 doesn't have). With c4bdb40c that answer led to the deletion, which waited for the start and then failed because the qube was running. That exception replaced the SystemExit of the signal handler, `run_one()` returned it as an ordinary error, and the worker stayed alive with its exit signals ignored.

Triage (C3.8): **(b), fixed with a new branch.** The failure is this patch's own (main exits in that case), it was reproduced on the built package on real hardware, and the fix is for an issue filed against Qubes OS 4.3, where a backport would meet this qubesd. The deletion now ignores `QubesVMNotHaltedError`: four added lines. The DispVM then stays running, as on main, and the commit message says what the user does about a leftover. I did not choose the three alternatives: leaving the tree as it was and stating the limit (a hang on Ctrl-C in a fix that goes to 4.3), killing the DispVM a second time after the failed deletion (that call can fail too and would need its own handler), and deleting only when `start()` was never called (a failed start on qubes-core-dom0 4.3.53 leaves a halted DispVM, which would then block the next run; the run on main shows such a leftover). Round 4 judges this choice with the traces.

Diff before: `1 file changed, 11 insertions(+), 12 deletions(-)`. After: `1 file changed, 15 insertions(+), 12 deletions(-)`. The growth is this (b) entry. The live run is repeated on the new tree.

qubesctl from main also failed to exit after Ctrl-C in one of three steps without the patch (while salt ran; four defunct workers), and with c4bdb40c once more with that same picture (Ctrl-C during the creation, a path the patch doesn't change). That is main's behaviour and its own tracker note.
