# Responses to council round 4 (patch), QubesOS/qubes-mgmt-salt#50

Author of these answers and of the commit-message revision: anthropic/claude-opus-5-5, as the refusal fallback for anthropic/claude-fable-5-2 in this turn. The code is Fable's and did not change. Round 4 was blocking: two blocking points, both the same (the guarded tree had no finished live result yet). All three critics chose G1.

Diff against main f3619c8a before this round: `1 file changed, 15 insertions(+), 12 deletions(-)` (9c7d05b0, tree 2875bb75). After: the same diff and the same tree 2875bb75 (commit a588b31d). Only the commit message changed. The commit on the pull request has 16 insertions and 12 deletions.

The live results on tree 2875bb75 are in `TESTS.md` (it replaces TESTS-SO-FAR.md, which said the lint comparison had run on 2875bb75 when it had run on c4bdb40c; it has now run on 2875bb75 with the same result).

## openai/gpt-6.3-astra

1. BLOCKING: no completed live result for the guard. **Answered with the final pass on tree 2875bb75** (installed package, Qubes OS 4.3.2, qubes-core-dom0 4.3.53). Direct `salt_call()` with qubesctl's handlers and Ctrl-C 0.3 s after the start is logged: `SystemExit: 130` 8.3 s after the call, no other exception (`probe-fix.log`). The CLI with the same timing: exit 130, no qrexec rule left, the DispVM running with `auto_cleanup`; the next run fails with "already exists", and after `qvm-kill` it works (`interrupt-fix-while-the-DispVM-starts.log`). No surviving worker: the process ended with status 130. A failed start for lack of memory from a clean state: the real error is shown, the cleanup removes the DispVM (qubesd logs "Removing volume"), and the next run works (`startfail-fix-no-memory.log`). The restored-qube arms: shipped 4.2.4-1, main and the reverted tree vulnerable; tree 2875bb75 refuses. Normal use, the other failure steps, SIGKILL and the removal of the restored qube are in TESTS.md. No code change, as the critic expected.
2. Keep creation outside the cleanup, the four writes inside it, the unconditional start, the comment. **Kept.**
3. Keep policy revocation first, signal masking, deletion by name on `QubesVMNotStartedError`, the separate no-response handler; catch `QubesVMNotHaltedError` only around the deletion. **Kept**; that is tree 2875bb75.
4. The two comments read as contradictory; reword both. **Not changed.** Both are accurate: the first says why the deletion is needed (auto_cleanup doesn't remove a DispVM that never ran), the second names the case in which the deletion fails. The live proof ran on this exact tree, Gemini asks not to change the tested tree for the comments alone, and the three critics propose three different wordings with none blocking. If a maintainer asks, it is a comment-only change.
5. Paragraph 4: name the mechanism, say which failure is ignored. **Fixed.** "qubesd in Qubes OS 4.3 can't cancel a start. When a signal interrupts qubesctl early in the DispVM's start, kill() reports the DispVM as not started. Its removal then fails once the start completes. Ignore that failure and leave the DispVM running. Raising it would replace the SystemExit, and qubesctl would hang until it is killed."
6. Paragraphs 3 and 4 repeat the leftover consequence; say which command applies. **Fixed.** The consequence is stated once, in paragraph 3, with the command for each state: "The user removes a running one with qvm-kill and a halted one with qvm-remove." The live run used exactly that: `qvm-kill` after SIGKILL and after Ctrl-C during the start, `qvm-remove` after Ctrl-C during the creation. The SIGKILL policy residue is in TESTS.md and goes into the PR's proof, not into the commit message.
7. style-check on the message. **Agreed.** The revised message: 0 failures, 0 warnings (one long-sentence warning on a first draft was fixed by splitting the sentence).

## anthropic/claude-opus-5-5

1. BLOCKING: the new branch has not run on the tree that would ship. **Answered with the final pass**, as in GPT 1: exit 130, no rule left, the DispVM running after Ctrl-C 0.3 s into the start; the direct call raises only `SystemExit`; the clean-state memory failure leaves nothing behind. Paragraph 4 matches those results. The shape round runs on tree 2875bb75 next to round 5.
2. Backport framing is wrong: no release branch, CI builds main for r4.2 and r4.3. **Partly accepted.** The repository has `release4.2` and `release4.3` branches (`git ls-remote`; release4.3 is 1dbe078 "version 4.2.4", an ancestor of main with 6 commits since), so "no release branch" isn't right. The conclusion is: main's `.gitlab-ci.yml` builds for r4.2 and r4.3, and the release branches take main's history, so the guard meets the qubesd of current releases without a backport. FACTS.md says that, and the words "backport" and "dead with qubesd from main" stay out of the PR text. That qubesd from core-admin main cancels a start (9bb1f6d8) stays in FACTS.md as a limit, read from the source. 4.2 is marked inferred.
3. Paragraph 4, sentence 1. **Fixed** with the critic's wording, shortened.
4. "Ignore that failure: ..." **Fixed**: two sentences, "qubesctl would hang until it is killed", which is what c4bdb40c did.
5. The last sentence of paragraph 4 repeats paragraph 3. **Fixed**: deleted from paragraph 4; paragraph 3 carries the consequence and the commands.
6. The comment "here" is ambiguous; proposed wording. **Not changed**, as GPT 4.
7. PR text: after this Ctrl-C the DispVM stays running with no qrexec rules; the next run refuses it, so the fix still holds; the user removes it with `qvm-kill`. **Accepted** into FACTS.md.

## ai-gateway/gemini/gemini-4-neon

1. Duplicate leftover consequence; keep it once, at the end of paragraph 4. **Fixed, but placed in paragraph 3**, where GPT and Opus asked for it: it covers every leftover (SIGKILL, Ctrl-C during creation or start), not only the interrupted start.
2. Paragraph 4 mechanism in short active sentences. **Fixed** (GPT 5).
3. "The call" has no antecedent; one noun for a qubesctl invocation. **Fixed**: "qubesctl then fails for that target"; "run" throughout ("ran", "an earlier run", "the next run").
4. Paragraph 1 repeats "a root shell in a/the target" and "that qube". **Fixed**: "It gave that qube temporary qrexec rules to run commands as root in the target, and a copy of the target's rendered pillar." The rules are `qubes.Filecopy`, `qubes.VMShell` and `qubes.VMRootShell` with `allow user=root` (`qrexec_policy()`).
5. The comment "here", only if the file is edited for another reason. **Not changed**; the file isn't edited for another reason.
6. Hold the push until the run on 2875bb75 finishes; paragraph 4 must match; shape review and signature on the exact tree. **Accepted.** The run is finished (TESTS.md), paragraph 4 matches it, the shape round runs on 2875bb75, and the judge signs at push time (the bundle is unsigned by design).

## Result

No code change. Commit message revised (a588b31d). Round 5 (patch) with TESTS.md and these answers, and the shape round on tree 2875bb75, run next.
