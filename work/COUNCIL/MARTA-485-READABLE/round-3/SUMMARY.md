# Council MARTA-485-READABLE, round 3 (prose, QubesOS/qubes-manager), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/MARTA-485-READABLE/round-3/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Qube Manager can show the same error twice and then crash when you start or restart several qubes at once and one of them fails." WITH "When you start or restart several qubes at once and one fails, Qube Manager can show the same error twice and crash."
- REPLACE "The error message box runs a nested event loop." WITH "The error dialog runs a nested event loop."
- REPLACE "Tested on Qubes OS 4.3.2 in a virtual machine with scripted mouse and keyboard input, using two qubes whose memory is set too high to start." WITH "Tested in a Qubes OS 4.3.2 VM with scripted mouse and keyboard input and two qubes configured to request more memory than available."
- REPLACE "With the stock qubes-manager 4.3.25-1, Qube Manager showed the first error twice when both starts failed, and aborted after the second OK." WITH "On stock qubes-manager 4.3.25-1, both starts failed, Qube Manager showed the first error twice and aborted after the second OK."
- REPLACE "Normal use still worked with the fix: a single failed start showed one error, a qube started and shut down, and Qube Settings renamed a qube." WITH "With the fix, a single failed start showed one error, a qube started and shut down, and Qube Settings renamed a qube."
- REPLACE "The libxl error from the report wasn't reproduced, and the nested call in Qube Settings is covered only by its unit test." WITH "The reported libxl error wasn't reproduced. Only the unit test covers the nested call in Qube Settings."

### Reader

1. Qube Manager can crash when several qubes start or restart together and one fails. The fix changes the order of thread cleanup so opening an error dialog can't cause the same thread to be processed twice.

2. Users who start or restart several qubes at once can see the same error twice and then lose Qube Manager if another thread finishes while the dialog is open.

3. Both Qube Manager and Qube Settings remove the finished thread from the list before displaying its message.

4. The dialog runs a nested event loop, so `clear_threads()` can run again before the first call returns. Removing the thread first keeps the second call from finding it.

5. I'd check that a second failure still gets its own dialog, that no finished threads are skipped when the list changes, and that Qube Settings has the same reentrancy problem.

6. I'd skim these two sentences:

   > Models used: patch, verification and text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text review by GPT 6.3 Astra.

   > Written with AI assistance.

7. Yes. The collapsed headings already tell me the outcome. I'd open it to see how the test made the second thread finish while the first dialog was open and whether that case was exercised in Qube Settings too.
