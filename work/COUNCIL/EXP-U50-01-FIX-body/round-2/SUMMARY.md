# Council EXP-U50-01-FIX-body, round 2 (prose, QubesOS/qubes-core-qrexec), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut pr-body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 43 s |
| reader pr-body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |
| cut pr-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 25 s |
| reader pr-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## pr-body.md

Cut text: `/srv/lanes/council/EXP-U50-01-FIX-body/round-2/cut-pr-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "get past the decision the user makes in dom0" WITH "bypass the user's decision in dom0"
- REPLACE "I showed this on Qubes OS 4.3.2 with stock packages and a test `ask` rule for `qubes.Filecopy`, where Enter approved the fully covered, focused prompt in 10 of 10 trials." WITH "On stock Qubes OS 4.3.2 with a test `ask` rule for `qubes.Filecopy`, Enter approved the fully covered, focused prompt in all 10 trials."
- REPLACE "The user's next Enter approves the call to the preselected target without them seeing the prompt." WITH "The user's next Enter approves the call to the preselected target while the prompt is hidden."
- REPLACE "GTK can't list override-redirect windows, so the agent now follows the stack of top-level windows with xcffib." WITH "GTK can't list override-redirect windows, so the agent uses xcffib to track the top-level window stack."
- REPLACE "The prompt code matches main, so I compared official qubes-core-qrexec 4.3.15 with the same version built with the fix." WITH "The prompt code matches main, so I compared official qubes-core-qrexec 4.3.15 with a patched build of 4.3.15."
- REPLACE "In the covered trials a qube popup covered the screen centre, and Enter came 1.5 s after the prompt gained focus." WITH "In the covered trials, a qube popup hid the screen centre. Enter came 1.5 s after the prompt gained focus."

### Reader

1. A compromised qube can hide a dom0 qrexec confirmation prompt while it still accepts keyboard input. The change prevents approval until the prompt is visible again and the user has had a second to see it.

2. Users with an `ask` rule that preselects a target can approve a request without seeing it. This includes users with the described sys-usb and Whonix policies. Pressing Enter while the hidden prompt has focus and its initial delay has expired approves the request.

3. The agent disables OK and Enter whenever an unframed qube window overlaps the prompt. It restarts the one-second delay when the overlap ends, even for brief overlaps between checks. Cancel and Escape retain their existing behavior.

4. Focus alone doesn't tell the agent whether the user can see the prompt. GTK can't enumerate override-redirect windows, so the agent tracks the window stack through xcffib, which is already installed in dom0 and GUI domains.

5. I'd check how the agent detects overlaps that begin and end between checks, whether it handles moving the prompt clear of a persistent popup, and whether ordinary desktop windows can block approval unnecessarily. I'd also want to know what happens if window tracking fails.

6. I would have skimmed these sentences:

   > The user's next Enter approves the call to the preselected target while the prompt is hidden.

   > Enter must come at least one second after the prompt gains focus.

   > Written with AI assistance: Claude Opus 5.5 found the problem, wrote the change, the tests, the test harness and this text and ran the tests on a bare-metal Qubes OS 4.3.2 system, Gemini 4 Neon and Gemini 4 Carbon verified the finding, GPT 6.3 Astra reviewed the plan, the patch, the final tree and this text, and nothing was checked by hand.

7. Yes. I'd want to see whether the patched agent rejected every covered approval attempt and still accepted ordinary requests. The opening reports ten trials, but the trace summaries mention one trial of each kind, so I'd also check how much testing the traces represent.

## pr-title.txt

Cut text: `/srv/lanes/council/EXP-U50-01-FIX-body/round-2/cut-pr-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This changes how the qrexec prompt handles a qube window covering it. The prompt restarts its waiting period when that happens.

2. The title implies the waiting period currently continues while the prompt is covered. The consequence for the user is not stated.

3. It restarts the prompt's waiting period when a qube window covers it.

4. Not stated.

5. Does the user get the full waiting period after the prompt becomes visible again? Does partial coverage count? Can repeated coverage prevent the user from answering indefinitely?

6. None.

7. Yes. I'd want to see that the prompt won't accept an immediate click when uncovered and that an unobstructed prompt still behaves normally.
