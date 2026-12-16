# Council REV-193-MARMAREK-A2-icccm-body, round 1 (prose, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-icccm-r1-input.md: openai/gpt-6.3-astra | 18 cuts applied, 0 not found | - | - | 51 s |
| reader body-icccm-r1-input.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 19 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-icccm-r1-input.md

Cut text: `/srv/lanes/council/REV-193-MARMAREK-A2-icccm-body/round-1/cut-body-icccm-r1-input.md` (18 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A malicious qube controls every GUI message its agent sends to qubes-guid, and it can cover the qube name in the title bar of its own window, and most of the colored frame that dom0 draws around it, with its own pixels." WITH "A malicious qube controls every GUI message its agent sends to qubes-guid. It can draw over the qube name in its own title bar and most of the colored frame drawn by dom0."
- REPLACE "I reproduced this on the default xfwm4 desktop of Qubes OS 4.3.2 with a program that replaced the qube's GUI agent, without any user action: it minimizes its window, or times its map and unmap messages" WITH "On the default xfwm4 desktop of Qubes OS 4.3.2, the qube needs no user action: it minimizes its window or times its map and unmap messages"
- REPLACE "It accepts the change for a window the qube has unmapped, but the window manager can still hold that window in a frame: xfwm4 keeps a minimized window in its frame, and if the qube unmaps the window before the window manager handles the MapRequest, XUnmapWindow() has no effect and the window manager frames and maps the window later." WITH "It accepts the change after the qube unmaps the window, even though xfwm4 keeps minimized windows framed. If the qube unmaps before the window manager handles the MapRequest, XUnmapWindow() has no effect and the window manager frames and maps the window later."
- DELETE "The first commit is unchanged since the last revision."
- REPLACE "qubes-guid keeps override-redirect unchanged while the window manager holds the window in a frame, or may still handle a MapRequest from qubes-guid, next to the existing check for mapped windows. It then maps the window as a managed window." WITH "qubes-guid now refuses changes to override-redirect while the window is mapped, framed or has a pending map request. It maps such windows as managed windows."
- REPLACE "After XMapWindow() of a window without override-redirect, the map counts as pending until a MapNotify with the serial of that request or a later one arrives." WITH "A map without override-redirect stays pending until a MapNotify arrives with that request's serial or a later one."
- REPLACE "The second commit moves the MSG_UNMAP handling into handle_unmap(), as requested in review, with no functional change. The third makes handle_unmap() call XWithdrawWindow() instead of XUnmapWindow()." WITH "The new handle_unmap() handles MSG_UNMAP and calls XWithdrawWindow() instead of XUnmapWindow()."
- REPLACE "The window manager keeps a minimized window in its frame because qubes-guid only unmaps it, and that changes nothing for a window the window manager has already unmapped." WITH "Unmapping a minimized window has no effect because the window manager has already unmapped it."
- REPLACE "ICCCM 4.1.4 requires the client to follow the unmap with a synthetic UnmapNotify to the root window for exactly this case." WITH "For this case, ICCCM 4.1.4 requires a synthetic UnmapNotify to the root window after the unmap."
- REPLACE "XWithdrawWindow() does both, as XIconifyWindow() already does the ICCCM request for minimize." WITH "XWithdrawWindow() does both."
- REPLACE "With it xfwm4 withdraws the window: it reparents it to the root window, drops it from the client list and the taskbar, and sets WM_STATE to WithdrawnState." WITH "xfwm4 then reparents the window to the root window, removes it from the client list and taskbar, and sets WM_STATE to WithdrawnState."
- REPLACE "The override-redirect check stays, because a map with override-redirect that arrives before the window manager has processed the withdraw still finds the frame or the pending request." WITH "The check is still needed: a map with override-redirect can arrive before the window manager processes the withdrawal, while the frame or map request still exists."
- REPLACE "One change a user can see: a qube that minimizes a window and then unmaps it used to keep its taskbar entry until the next map. Now the entry goes away on the unmap and comes back when the qube maps the window again, as for any X client that withdraws a window." WITH "When a qube unmaps a minimized window, its taskbar entry used to stay until the next map. It now disappears on unmap and returns on the next map."
- REPLACE "A test program in a throwaway qube took the place of its GUI agent and a script in dom0 read the X state of the window after every step." WITH "A test program replaced a throwaway qube's GUI agent. A dom0 script read the window's X state after each step."
- REPLACE "The reproducer of the earlier rounds on this branch: 0 of 5 minimized tries and 0 of 105 race tries ended with an override-redirect window in a frame, and no try on any build did." WITH "No build produced a framed override-redirect window in this run. On this branch the earlier reproducer gave 0 of 5 minimized tries and 0 of 105 race tries."
- REPLACE "; that is the fail-safe side of the check from the last revision." WITH "."
- REPLACE "Window state after the unmap of the minimized window, first try of each build (logs/run-7.log)" WITH "Minimized window after unmap, first try per build (logs/run-7.log)"
- REPLACE "The build tag in front of each line is the section header above it in the log." WITH "Build tags come from the log's section headers."

### Reader

1. A malicious qube can obscure the trusted window decorations that identify it. The fix prevents the qube from switching to override-redirect while the window manager still controls the window or is about to manage it.

2. On the default Qubes OS 4.3.2 desktop, a malicious qube can cover its own qube name and most of its colored frame without user interaction. This makes it harder for users to tell which qube owns the window.

3. qubes-guid rejects override-redirect changes while a window is mapped, framed or awaiting a map notification. It also uses `XWithdrawWindow()` so xfwm4 learns when a qube withdraws an already minimized window. Its taskbar entry now disappears on withdrawal and returns on remap.

4. The mapped flag alone doesn't tell us whether xfwm4 still owns the frame or has a map request queued. ICCCM withdrawal handles the minimized case, but the additional checks are necessary because the window manager processes withdrawal asynchronously.

5. I'd check whether a pending map can remain stuck if the window manager declines or cancels it, whether a stale `MapNotify` can clear a newer request, and whether legitimate override-redirect windows still work after withdrawal. I'd also check that both ways of covering the frame fail after the fix.

6. I skimmed these sentences:

   > A malicious qube controls every GUI message its agent sends to qubes-guid.

   > The new handle_unmap() handles MSG_UNMAP and calls XWithdrawWindow() instead of XUnmapWindow().

   > XWithdrawWindow() does both.

   > xfwm4 then reparents the window to the root window, removes it from the client list and taskbar, and sets WM_STATE to WithdrawnState.

   > Written with AI assistance: AI models found the bug by reading the code, wrote the patches, the test programs and this text, built the packages and ran the tests on Qubes OS 4.3.2, with nothing checked by hand, and the proof page lists the model used for each step.

7. Yes. The visible description gives the success rates before the fix. I'd want to see the corresponding results after it, especially for the race, and evidence that ordinary minimize, withdrawal and remap still work.

## title.txt

Cut text: `/srv/lanes/council/REV-193-MARMAREK-A2-icccm-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is about preventing changes to the override-redirect flag on a window already managed by the window manager. The title marks it as a high-priority security fix.

2. Not stated.

3. It prevents changes to override-redirect on a managed window.

4. Not stated.

5. Can an untrusted qube change the flag after the window manager takes control? What security guarantee does that break? Does the fix preserve legitimate override-redirect windows such as menus and tooltips?

6. None. Only the title was visible.

7. Yes. I'd want to see the security impact before the fix and whether normal window management still works afterward. No “Testing and verification” section was visible.
