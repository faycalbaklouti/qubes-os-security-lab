# Council EXP-U50-01-FIX-body, round 1 (prose, QubesOS/qubes-core-qrexec), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut pr-body.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 43 s |
| reader pr-body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 42 s |
| cut pr-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 25 s |
| reader pr-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## pr-body.md

Cut text: `/srv/lanes/council/EXP-U50-01-FIX-body/round-1/cut-pr-body.md` (13 cuts applied, 0 not found in the text).

### Cuts

- DELETE ", such as a menu,"
- REPLACE "and get past the decision the user makes in dom0." WITH "and bypass dom0 confirmation."
- REPLACE "I showed this on Qubes OS 4.3.2 with stock packages and a test `ask` rule for `qubes.Filecopy`, where Enter approved the fully covered, focused prompt in 10 of 10 trials." WITH "On stock Qubes OS 4.3.2 with a test `ask` rule for `qubes.Filecopy`, Enter approved the fully covered, focused prompt in all 10 trials."
- REPLACE "The one-second wait starts again only when the prompt's focus changes, so a window over the prompt doesn't count." WITH "Only a focus change restarts the one-second wait."
- REPLACE "The user's next Enter then approves the call to the preselected target of a prompt they can't see." WITH "The user's next Enter approves the call to the preselected target without them seeing the prompt."
- REPLACE "The Enter also has to come at least one second after the prompt took the focus." WITH "Enter must come at least one second after the prompt gains focus."
- REPLACE "With this change, OK and Enter stay disabled" WITH "OK and Enter now stay disabled"
- DELETE ", such as a popup,"
- REPLACE "The wait starts again once that window is gone, also when it came and went between two checks." WITH "The wait restarts when the window is gone, even if it came and went between checks."
- REPLACE "If a qube window stays over the prompt, OK stays disabled until the window goes away or the user moves the prompt." WITH "The user can move the prompt clear of a persistent qube window."
- REPLACE "The prompt code is the same in 4.3.15 and main, so I compared the official qubes-core-qrexec 4.3.15 with a 4.3.15 build that carries the fix commit." WITH "The prompt code matches main, so I compared official qubes-core-qrexec 4.3.15 with the same version built with the fix."
- REPLACE "In the covered trials a qube popup covered the screen centre, and Enter came 1.5 s after the prompt took the focus." WITH "A qube popup covered the screen centre. Enter came 1.5 s after the prompt gained focus."
- REPLACE "The official package approved all 10 covered prompts. The patched build approved none of them, and Escape then refused the call." WITH "The official package approved all 10 covered prompts. The patched build approved none, and Escape then refused the call."

### Reader

1. A compromised qube can hide its own qrexec confirmation prompt while the prompt still receives keystrokes. The change prevents approval while the prompt is covered and gives the user a fresh second to see it once it becomes visible again.

2. Users with an `ask` rule that preselects a target can unknowingly approve a request by pressing Enter while the prompt is hidden. The description identifies affected rules in sys-usb and Whonix installations.

3. The agent tracks the window stack through xcffib. It disables OK and Enter whenever an unframed qube window overlaps the prompt and restarts the delay after the overlap ends. Cancel and Escape retain their existing behavior.

4. An overlapping popup doesn't necessarily change keyboard focus, so the existing focus delay misses it. GTK can't enumerate override-redirect windows, and xcffib is already installed. The description also cites marmarek's preference for this approach.

5. I'd check that approval stays blocked during partial coverage and brief overlaps, that moving the prompt clear restores approval after one second, and that ordinary confirmation and cancellation still work. I'd also check how the agent handles losing its connection to the window server.

6. I would have skimmed these sentences:

   > marmarek preferred this approach on QubesOS/qubes-issues#6768.

   > dom0 and GUI domains already have python3-xcffib.

   > Written with AI assistance: Claude Opus 5.5 found the problem, wrote the change, the tests, the test harness and this text and ran the tests on a bare-metal Qubes OS 4.3.2 system, Gemini 4 Neon and Gemini 4 Carbon verified the finding, GPT 6.3 Astra reviewed the plan, the patch, the final tree and this text, and nothing was checked by hand.

7. Yes. The opening gives a clear result for the original behavior, but the visible text doesn't give the corresponding result after the fix. I'd want to see that comparison and how the tests established that the prompt remained focused and covered.

## pr-title.txt

Cut text: `/srv/lanes/council/EXP-U50-01-FIX-body/round-1/cut-pr-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This changes how the qrexec prompt handles a qube window covering it. The prompt restarts its waiting period when that happens.

2. Not stated. The title doesn't say what can go wrong for the person answering the prompt.

3. It restarts the prompt's waiting period when a qube window covers it.

4. Not stated.

5. Does the prompt require a full, uninterrupted wait after it becomes visible again? What happens if the window covers only part of the prompt? What security impact justifies `[sec:mid]`?

6. None.

7. Yes. I'd want to see the behavior before and after the change, including what happens when the prompt remains unobstructed. No such section is visible in the supplied text.
