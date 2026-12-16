# Council RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11356, round 3 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11356/round-3/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A qube's GUI daemon (qubes-guid in dom0) exits and all its windows disappear. This happens when the dom0 root window's `_NET_CURRENT_DESKTOP` points past the end of its `_NET_WORKAREA`." WITH "A qube's GUI daemon (qubes-guid in dom0) exits and all its windows disappear when the dom0 root window's `_NET_CURRENT_DESKTOP` points past its `_NET_WORKAREA`."
- REPLACE "Every running qube's qubes-guid reads these properties when they change, so probably all qubes lose their windows at once." WITH "Every running qube's daemon reads these changes, so all qubes probably lose their windows at once."
- REPLACE "In my test the daemons of the other qubes were paused, so only the test qube's daemon saw the bad values." WITH "In my test, only the test qube's daemon saw the bad values because the others were paused."
- REPLACE "Run these commands in dom0 on a test system only. Every running qube can lose its windows." WITH "Run in dom0 on a test system only. Every running qube can lose its windows."
- REPLACE "Cause: qubes-guid reads `_NET_WORKAREA` from offset `current_desktop * 4`, which is past its end." WITH "Cause: qubes-guid reads past the end of `_NET_WORKAREA` at offset `current_desktop * 4`."
- REPLACE "`update_work_area()` already handles a work area that is too short." WITH "`update_work_area()` already handles short work areas."
- REPLACE "It reads the property from its start, so a short work area reaches the existing "window manager bug?" path." WITH "It reads from the start of the property so short work areas reach that error path."
- REPLACE "Limitation: I set the properties directly with xprop. I know of no window manager that produces this state." WITH "I set the properties directly with xprop. I know of no window manager that produces this state."

### Reader

1. A qube’s GUI daemon exits when the current desktop number refers to a workspace missing from the window manager’s work area list. The proposed fix lets the daemon handle the incomplete list without closing the qube’s windows.

2. Users lose all windows belonging to the affected qube. Every running qube could be affected, but the test demonstrated this for only one qube. No window manager is known to produce this state in normal use.

3. The fix reads `_NET_WORKAREA` from the beginning of the property so the existing validation can detect an incomplete list and retain the previous work area.

4. Reading at the calculated offset can trigger an X server error before the existing validation runs. Reading from the beginning lets the daemon reuse its existing error handling.

5. Can a supported window manager produce this state during workspace creation or removal? Does the fix still select the correct work area for valid nonzero desktop numbers, including when different workspaces have different work areas?

6. “Every running qube can lose its windows.”

   “The xterm disappears.”

   “Written with AI assistance: AI models found the bug, ran the steps on the dom0 screen of Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.”

7. There is no “Testing and verification” section. I would open the linked proof to check whether the patched daemon still handles normal workspace changes correctly. The visible text already establishes the failure and the result for the malformed property.
