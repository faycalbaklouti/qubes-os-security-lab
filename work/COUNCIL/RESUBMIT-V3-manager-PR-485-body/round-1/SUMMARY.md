# Council RESUBMIT-V3-manager-PR-485-body, round 1 (prose, QubesOS/qubes-manager), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 35 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-manager-PR-485-body/round-1/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The error dialog runs a nested event loop. If another thread finishes while it's open, `clear_threads()` shows the first thread's message again and tries to remove that thread twice." WITH "If another thread finishes during the error dialog's nested event loop, `clear_threads()` shows the first error again and tries to remove the first thread twice."
- REPLACE "With the fix applied to 4.3.25, each error showed once and Qube Manager kept running." WITH "On patched 4.3.25, each error showed once and Qube Manager kept running."
- REPLACE "Before: stock qubes-manager 4.3.25-1, two qubes fail to start, Qube Manager aborts" WITH "Before: Qube Manager aborts after two failed starts"
- REPLACE "After: qubes-manager 4.3.25 with the fix, same steps, each error shown once, no crash" WITH "After: same steps, each error shown once, no crash"
- REPLACE "Regression with the fix: one failing start, normal start and shutdown, rename from Qube Settings" WITH "Regression checks: one failed start, normal start and shutdown, Qube Settings rename"
- REPLACE "Unit tests: the tests commit with the fix commit reverted (fail), then each commit's full suite" WITH "Unit tests: failure without the fix, then each commit's full suite"

### Reader

1. This fixes a crash in Qube Manager when several operations finish close together. An error dialog lets another thread’s completion handler process the same finished thread a second time.

2. Users starting or restarting several qubes at once can see the same error twice and lose Qube Manager if one operation fails.

3. Both Qube Manager and Qube Settings remove the finished thread from the list before displaying its message.

4. The dialog runs a nested event loop. Removing the thread first prevents another call to `clear_threads()` from finding and processing it again.

5. I’d check that each failed operation still produces exactly one dialog, that successful operations still complete normally, and that Qube Settings has the same reentrancy problem.

6. “Written with AI assistance: a user reported the bug, and an AI model wrote the fix, tests and text and tested it in CI and on Qubes OS 4.3.2, without manual checks.”

7. Yes. I’d want to see how the overlapping completions were reproduced on a live system and what the Qube Settings rename check established.
