# Council REV-193-MARMAREK-A2-icccm-body, round 3 (prose, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-icccm-r3-input.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 62 s |
| reader body-icccm-r3-input.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 67 s |
| cut title-icccm.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 58 s |
| reader title-icccm.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 52 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-icccm-r3-input.md

Cut text: `/srv/lanes/council/REV-193-MARMAREK-A2-icccm-body/round-3/cut-body-icccm-r3-input.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I reproduced this on the default xfwm4 desktop of Qubes OS 4.3.2 without any user action: the qube minimizes its window or times its map and unmap messages (on `main`: 5 of 5 minimized tries, 88 of 105 race tries, 70.8% of the title bar covered)." WITH "On Qubes OS 4.3.2's default xfwm4 desktop, the qube did this without user action by minimizing its window or timing its map and unmap messages."
- REPLACE "qubes-guid refuses a change of override-redirect only while the window is mapped. It accepts the change after the qube unmaps the window, even though xfwm4 keeps minimized windows framed." WITH "qubes-guid blocks override-redirect changes only on mapped windows. After unmap it accepts them even though xfwm4 keeps minimized windows framed."
- REPLACE "Override-redirect lets the qube move its window over its own frame without involving the window manager." WITH "Override-redirect lets the qube bypass the window manager and move its window over its frame."
- REPLACE "qubes-guid now refuses changes to override-redirect while the window is mapped, framed or has a pending map request. It maps them as managed windows." WITH "qubes-guid now rejects override-redirect changes on mapped or framed windows and those with a pending map request. It maps these windows as managed."
- REPLACE "ICCCM 4.1.4 requires a synthetic UnmapNotify to the root window after unmapping to withdraw a window. qubes-guid now sends it with XWithdrawWindow()." WITH "To withdraw a window, qubes-guid now uses XWithdrawWindow() to send the synthetic UnmapNotify to the root window after unmapping, as ICCCM 4.1.4 requires."
- REPLACE "The check is still needed: a map with override-redirect can arrive before the window manager processes the withdrawal, while the frame or map request still exists." WITH "The check remains necessary because an override-redirect map can arrive before withdrawal completes, while the frame or map request still exists."
- REPLACE "A window the qube unmaps before xfwm4 handles the MapRequest and maps again with override-redirect 1.5 s later still comes up managed, because xfwm4 maps it on the MapRequest before it sees the synthetic UnmapNotify, so the request stays pending until the next map." WITH "If the qube unmaps before xfwm4 handles MapRequest, a remap with override-redirect 1.5 s later still yields a managed window. xfwm4 maps it before seeing the synthetic UnmapNotify, so the request stays pending until the next map."
- REPLACE "Full logs, the test kit and the screenshots:" WITH "Full logs, test kit and screenshots:"

### Reader

1. This fixes a way for a malicious qube to obscure the trusted markings on its own windows. The daemon currently treats an unmapped window as safe to switch to override-redirect even when the window manager still owns its frame or is about to create one.

2. On the default Qubes OS 4.3.2 desktop, a malicious qube can hide its name and most of its colored border without user interaction. Users lose the visual cues that identify which qube owns the window.

3. qubes-guid rejects override-redirect changes while a window is mapped, framed or awaiting a map notification. It also uses `XWithdrawWindow()` to withdraw windows properly. Unmapping a minimized window now removes its taskbar entry until the next map.

4. Unmapping alone doesn't establish that the window manager has released the window. Proper ICCCM withdrawal addresses that, but withdrawal is asynchronous, so the daemon still needs to reject override-redirect changes until the outstanding window manager state clears.

5. I'd check whether the pending map state can get stuck if the window manager never maps the window, and whether a delayed notification can clear it prematurely. I'd also check that legitimate override-redirect windows still work after withdrawal and that the taskbar change is intentional.

6. “A malicious qube controls every GUI message its agent sends to qubes-guid.”

   “Written with AI assistance: Gemini 4 Carbon found the bug; Claude Opus 5.5 rewrote the first commit and wrote the earlier tests; Claude Fable 5.1 wrote the other two commits and the final tests and ran them; Claude Fable 5.1 drafted this text and Claude Opus 5.5 revised it; GPT 6.3 Astra reviewed the plan, the patches and this text, and Gemini 4 Neon reviewed the final tree; nothing was checked by hand, and the proof page lists the model for each step.”

7. Yes. I'd want to see both failure cases reproduced before the fix and blocked afterward on xfwm4, along with the normal minimize, restore and withdrawal tests. The visible log summaries single out the minimized case, so I'd particularly want to see the evidence for the pending map race.

## title-icccm.txt

Cut text: `/srv/lanes/council/REV-193-MARMAREK-A2-icccm-body/round-3/cut-title-icccm.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "do not change override-redirect of a managed window" WITH "preserve override-redirect on managed windows"

### Reader

1. This concerns how xside handles the X11 override-redirect attribute on managed windows. The title classifies it as a high-priority security fix.

2. Not stated.

3. It preserves override-redirect on managed windows. The mechanism is not stated.

4. Not stated.

5. When does xside currently lose the attribute? What security impact does that have, and why is it high priority? How does the fix affect normal window management?

6. None. Only the title is visible.

7. Yes. I'd want to see the security impact demonstrated before the fix and normal window behavior verified afterward. No testing section is visible.
