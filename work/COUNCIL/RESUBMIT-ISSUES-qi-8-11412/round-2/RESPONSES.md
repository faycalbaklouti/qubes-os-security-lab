# RESUBMIT-ISSUES-qi-8-11412, round 2 (prose): responses

Claude Opus 5.5 drafted these replies and an intermediate text. GPT 6.3 Astra checked them, wrote the final decisions below and revised ISSUE-qubes-issues-11412/body.md for round 3 on 14 Dec 2026. The author is openai/gpt-6.3-astra. The log files in the ticket match the Git objects for logs/restore.log and logs/arm-stock.log at cb6b764d. The full folded block matches the latter after the two disclosed name substitutions. The test's operating system, tools and results are those of the recorded run. There was no new live test.

Round result: blocking (3 valid critiques, 5 blocking points). Claude Fable 5.2's critique was a refusal (state "failed or refused"), so it doesn't count as a review.

## openai/gpt-6.3-astra

- B1, risk to a real target and the inline script: accepted. The summary names two throwaway app qubes. The steps verify the two existing logs without restoring a backup, running an untrusted service or selecting a real target. No script or instructions for adding a service remain. The fix reference points to the open PR.
- B2, Fable 5.2 under `review by`: accepted. Fable is removed from `review by` and stays under `text by`. `review by` now lists the earlier reviewer from attribution.json (Claude Opus 5.5) and the critics with state `ok` in a finished round: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.
- NB D1/D4, scope: accepted. The affected version, observed result and link to PR 50 remain. No claim about other versions or the current PR head.
- NB D2/D3, split the control and restore claims: accepted. The author's control of the name and private volume is one sentence. The separate test paragraph identifies paranoid mode and its use for untrusted backups.
- NB D3, competing pronouns and the repeated consequence: accepted. The subject is qubesctl and the object is the restored qube. The name match and distinct target are explicit. Root access is the lead, then the observed file write.
- NB D3, the redundant later-run clause: accepted, deleted.
- NB D7, narrow Expected: accepted. It asks only for the temporary management qube described in the linked documentation and no root access for the restored one.
- NB D5/D6, fold summary: accepted. The two visible result lines are excerpts, identified as file contents and a log entry. The complete sequence is in the fold, which names the log and the two kinds of substitutions.
- NB Additional information wording: accepted in substance. A read-only dom0 check now asks the reader to check the origin of every qube on the list. A prefix alone is not proof of a match.
- NB fixed elements: agreed, unchanged.

## ai-gateway/gemini/gemini-4-neon

- B1, Fable 5.2 under `review by`: accepted (see GPT B2).
- B2, the steps fail when `work` is halted: accepted. Step 2 now points out the running target and the halted restored qube. The folded commands start the target before either file check. Both checks are in the same boot. No claim depends on a file surviving shutdown.
- NB Brief summary subjects and repetition: accepted (see GPT NB D2/D3). The name match is separate from the test conditions and the result.
- NB check paragraph: accepted. The two instructions say where and when to check and what to inspect.
- NB steps paste-ability: accepted in part. Readers can compare the checks directly in the stock log and inspect the restore log. There is no file to install or remove. The linked fix and the raw logs are separate. The event involved a restored app qube acting as the management qube, not an actual disposable.
- NB fold summary: accepted.
- NB kind and title: noted, no change (CONSTRAINTS.md 1).

## ai-gateway/gemini/gemini-4-carbon

- B1, the Models line doesn't match the council record: accepted (see GPT B2). Only valid critiques count. A change to the line requires another review of the changed body.
- NB sentence 2: accepted (see GPT NB D2/D3).
- NB sentences 1, 3 and 4: accepted. The consequence is in the lead, the actual test result in the second paragraph.
- NB steps 1 and 2: accepted (see Neon NB steps). Both are throwaway app qubes, and the target was outside the backup. The log check does not need the reader to create or modify either.
- NB check paragraph: accepted. "when qubesctl isn't running".
- NB backticks on qubesctl: retained plain qubesctl as the program name throughout prose, as in the existing title. Commands to type and literal names use code formatting.

Choice: D1a, D2a, D5b, D6a and a narrow D7. The evidence in the two logs replaces the script and live procedure in D8. A reader can check the boundary without attempting to cross it. The diff against the round 2 body is 14 insertions and 27 deletions (git diff --no-index --shortstat). The style check exited 0. The title prefix stays because the kind did not change. The long Models line stays because the brief requires one line.
