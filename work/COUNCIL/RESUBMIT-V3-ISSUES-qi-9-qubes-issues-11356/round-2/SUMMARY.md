# Council RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11356, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 46 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 30 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 2 | not stated: 2, 3 | 24 s |

RESULT: blocking (2 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11356/round-2/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The GUI daemon of a qube (qubes-guid in dom0) exits and all windows of that qube disappear." WITH "A qube's GUI daemon (qubes-guid in dom0) exits and all its windows disappear."
- DELETE ", for example current desktop 2 with a work area for one desktop only"
- REPLACE "In my test the other qubes' daemons were paused, so only the test qube's daemon saw the bad values." WITH "Only the test qube's daemon saw the bad values; the others were paused."
- REPLACE "Use a test system only. Run these commands in dom0. The windows of every running qube can disappear." WITH "Run these commands in dom0 on a test system only. Every running qube can lose its windows."
- REPLACE "(note the values, to restore them)" WITH "(save both values)"
- REPLACE "Restore both properties to the values from step 2 with the same `xprop -set` commands (write the numbers without spaces)." WITH "Restore both values from step 2 with the same `xprop -set` commands (no spaces between numbers)."
- REPLACE "qubes-guid logs `ErrorHandler: BadValue` for `X_GetProperty` and exits with status 1, and the xterm disappears." WITH "qubes-guid logs `ErrorHandler: BadValue` for `X_GetProperty` and exits with status 1. The xterm disappears."
- REPLACE "In the same run, the daemon built from the PR logged that message and kept the window." WITH "In the same run, the PR build logged that message and kept the window."
- REPLACE "I don't know of a window manager that produces this state." WITH "I know of no window manager that produces this state."

### Reader

1. A mismatch between the current desktop number and the available work areas in dom0 makes qubes-guid exit. The report demonstrates this on one qube by setting the X properties manually. No window manager is known to produce this state.

2. Affected users lose all windows belonging to the qube whose GUI daemon exits. Other running qubes could lose their windows too, but that wasn't tested.

3. The proposed fix reads `_NET_WORKAREA` from the beginning so the existing validation catches a short property and keeps the previous work area.

4. Reading from an invalid offset triggers a fatal X error before the existing validation can run. Reading from the beginning lets the daemon reuse that validation.

5. Can a supported window manager produce this mismatch, even briefly when removing a workspace? I'd also check that the fix still selects the correct work area on each valid desktop and picks up subsequent valid updates.

6. I would have skimmed these sentences:
   - “Every running qube can lose its windows.”
   - “The xterm disappears.”
   - “Workaround: none tested.”
   - “Written with AI assistance: AI models found the bug, ran the steps on the dom0 screen of Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.”

7. There is no “Testing and verification” section in the rendered text. I wouldn't open the stderr fold because the actual behavior already gives the error and exit status. I'd follow the proof link to check whether normal desktop switching was tested with the fix.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11356/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "points past the end of" WITH "points past"

### Reader

1. All windows belonging to one qube disappear when the current desktop index exceeds the available work areas. The title identifies the trigger but doesn't explain why the windows disappear.

2. Users of the affected qube lose sight of all its windows. Whether the applications keep running or the windows can be recovered is not stated.

3. Not stated.

4. Not stated.

5. Can this happen during a normal workspace change? Do the applications keep running? Does the fix handle missing work areas without affecting valid desktop configurations?

6. None. I read the entire title.

7. Yes. I'd want to see how to reproduce the disappearance and whether the windows remain visible after the fix. No such section is visible in the supplied text.
