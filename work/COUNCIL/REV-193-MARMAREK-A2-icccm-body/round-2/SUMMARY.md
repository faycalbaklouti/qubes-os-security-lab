# Council REV-193-MARMAREK-A2-icccm-body, round 2 (prose, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-icccm-r2-input.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 45 s |
| reader body-icccm-r2-input.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |
| cut title-icccm.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 26 s |
| reader title-icccm.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-icccm-r2-input.md

Cut text: `/srv/lanes/council/REV-193-MARMAREK-A2-icccm-body/round-2/cut-body-icccm-r2-input.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "It can draw over the qube name in its own title bar and most of the colored frame drawn by dom0." WITH "It can cover the qube name in its own title bar and most of dom0's colored frame."
- REPLACE "I reproduced this on the default xfwm4 desktop of Qubes OS 4.3.2 without any user action: the qube minimizes its window or times its map and unmap messages (on `main`: 5 of 5 minimized tries, 88 of 105 race tries, 70.8% of the title bar covered)." WITH "On Qubes OS 4.3.2's default xfwm4 desktop, the qube can do this without user action by minimizing its window or timing its map and unmap messages."
- REPLACE "Moves of an override-redirect window bypass the window manager, so the qube can then move its window over its own frame." WITH "Override-redirect lets the qube move its window over its own frame without involving the window manager."
- REPLACE "It maps such windows as managed windows." WITH "It maps them as managed windows."
- REPLACE "Unmapping a minimized window has no effect because the window manager has already unmapped it." WITH "The window manager has already unmapped a minimized window, so another unmap does nothing."
- REPLACE "To withdraw a window, ICCCM 4.1.4 requires the client to send a synthetic UnmapNotify to the root window after unmapping it. The new handle_unmap() sends that event with XWithdrawWindow()." WITH "ICCCM 4.1.4 requires a synthetic UnmapNotify to the root window after unmapping to withdraw a window. qubes-guid now sends it with XWithdrawWindow()."
- REPLACE "When a qube unmaps a minimized window, the window's taskbar entry now disappears and returns on the next map." WITH "When a qube unmaps a minimized window, its taskbar entry now disappears until the next map."
- REPLACE "After the qube minimized a window and then unmapped it, `main` and the PR head kept it in its frame, IconicState, in the client list (5 of 5 each); this branch withdrew it (5 of 5), and the qube's next map gave a managed window (5 of 5). No build produced a framed override-redirect window in this run. On this branch the earlier reproducer gave 0 of 5 minimized tries and 0 of 105 race tries." WITH "After minimize and unmap, `main` and the PR head kept the window framed, in IconicState and in the client list (5/5 each). This branch withdrew it (5/5) and managed it on remap (5/5). No build produced a framed override-redirect window in this run. The earlier reproducer succeeded on `main` in 5/5 minimized and 88/105 race trials (70.8% of the title bar covered), versus 0/5 and 0/105 on this branch."

### Reader

1. A malicious qube can hide its identity by moving its window over the decorations that dom0 draws around it. The fix prevents the qube from taking control of window placement while the window manager still manages the window or is about to map it.

2. On the default Qubes OS 4.3.2 xfwm4 desktop, a malicious qube can obscure its own name and most of its colored frame without user interaction. Users lose the visual cues that identify which qube owns the window.

3. qubes-guid refuses changes to override-redirect while a window is mapped, framed or awaiting a map. It also uses `XWithdrawWindow()` to tell the window manager when a qube withdraws a window. A withdrawn minimized window now disappears from the taskbar until the next map.

4. An unmapped window can still have a frame or an outstanding map request. The ICCCM withdrawal notification addresses the minimized window case, but the window manager processes it asynchronously, so the additional checks are still necessary.

5. I'd check whether a pending map can remain pending indefinitely if the window manager never maps the window, and whether a delayed `MapNotify` can clear the wrong request. I'd also check that legitimate applications can still switch to override-redirect after withdrawal and that ordinary minimize and restore still work.

6. I would have skimmed these sentences:
   - “A malicious qube controls every GUI message its agent sends to qubes-guid.”
   - “The window manager has already unmapped a minimized window, so another unmap does nothing.”
   - “Written with AI assistance: AI models found the bug by reading the code, wrote the patches, the test programs and this text, built the packages and ran the tests on Qubes OS 4.3.2, with nothing checked by hand, and the proof page lists the model used for each step.”

7. Yes. I'd want to see both ways of hiding the decorations reproduced before the fix and prevented afterward, particularly how reliably the timing-dependent case was exercised. I'd also look for evidence that normal window management still works.

## title-icccm.txt

Cut text: `/srv/lanes/council/REV-193-MARMAREK-A2-icccm-body/round-2/cut-title-icccm.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "do not change override-redirect of a managed window" WITH "preserve override-redirect on managed windows"

### Reader

1. This concerns how the GUI daemon handles the X11 override-redirect flag on managed windows. The title classifies it as a high-priority security fix.

2. Not stated.

3. It preserves the override-redirect flag on managed windows.

4. Not stated.

5. When is the flag currently lost? What can an untrusted qube do as a result, and why does that warrant `[sec:high]`? Does preserving the flag interfere with normal window management?

6. None. Only the title was visible.

7. Yes. I'd want to see the security impact demonstrated before the fix and normal window management working afterward. No “Testing and verification” section was visible.
