# Council REV-193-MARMAREK-A2, round 4 (prose, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/REV-193-MARMAREK-A2/round-4/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A malicious qube, which controls every GUI message its agent sends to qubes-guid, can draw over the frame and the title bar that dom0 draws around its own window." WITH "A malicious qube controls every GUI message its agent sends to qubes-guid and can draw over its own window's frame and title bar drawn by dom0."
- REPLACE "I reproduced this on Qubes OS 4.3.2 with xfwm4: a test program that replaced the GUI agent covered the qube name and most of the frame, with no user action." WITH "On Qubes OS 4.3.2 with xfwm4, the qube covered its name and most of the frame without user action."
- REPLACE "qubes-guid allows changing override-redirect of a window that the qube has unmapped, but the window manager can still hold that window in a frame. For example, xfwm4 keeps a minimized window in its frame." WITH "qubes-guid allows changing override-redirect after the qube unmaps a window, even if it remains framed, as minimized windows do under xfwm4."
- REPLACE "If the qube unmaps the window before the window manager handles the MapRequest, XUnmapWindow() has no effect. The window manager can still frame and map the window later." WITH "If the qube unmaps the window before the window manager handles the MapRequest, XUnmapWindow() has no effect and the manager can still frame and map it later."
- REPLACE "As you suggested, qubes-guid now keeps override-redirect unchanged while the window is in a frame (`local_frame_winid`), or while the window manager may still handle a MapRequest from qubes-guid (`map_request_pending`). That is in addition to the existing check for mapped windows." WITH "qubes-guid now keeps override-redirect unchanged while a window is mapped, framed or awaiting a possible response to its MapRequest."
- REPLACE "The map counts as pending until a MapNotify arrives with the serial of that request or a later one. An older MapNotify may still be queued, so it compares request serials." WITH "Since an older MapNotify may still be queued, the map stays pending until a MapNotify carries that request's serial or a later one."
- DELETE "A window that gets too big still loses override-redirect."
- REPLACE "One behaviour change: suppose the qube withdraws a window and maps it again with override-redirect at once, while the window manager still holds it in its frame. The window now comes up as a managed window instead of a popup. The remap after that gives a popup again." WITH "If the qube withdraws a window and immediately remaps it with override-redirect while it is still framed, it now opens as a managed window instead of a popup. The following remap gives a popup again."
- REPLACE "Please check one case of the pending flag. The user may restore from the taskbar a window that the qube unmapped while it was minimized. If the qube then maps that window, the map has no effect, so no MapNotify arrives. The flag then stays set until the next map, so the next override-redirect remap is managed too." WITH "Please check what happens when the user restores from the taskbar a window the qube unmapped while minimized. If the qube then maps it, the map has no effect and sends no MapNotify. The pending flag stays set until the next map, so the next override-redirect remap is managed too."
- REPLACE "On `main`, the window ended up override-redirect inside a frame in 5 of 5 minimized tries. With xfwm4 it did so in 88 of 105 race tries, and with i3 in 101 of 105. With this commit it did so in none of them." WITH "On `main`, an override-redirect window remained inside a frame in 5/5 minimized tries and 88/105 races with xfwm4, and 101/105 races with i3. With this commit, none did."

### Reader

1. A malicious qube can obscure the trusted decorations on its own windows by switching to override-redirect while the window manager still controls them. The patch restricts when qubes-guid accepts that switch, including while a map request is outstanding.

2. A qube can hide its name and most of its colored frame without user interaction, making it harder for the user to identify which qube owns the window. This was demonstrated on Qubes OS 4.3.2 with xfwm4. A thin strip of the frame remained visible.

3. qubes-guid keeps override-redirect unchanged while the window is mapped, framed or awaiting a map response. It uses the request serial to distinguish a matching MapNotify from an older queued notification. An immediate remap can consequently produce a managed window instead of a popup.

4. Unmapping a window doesn't guarantee that the window manager has removed its frame or finished handling an earlier MapRequest. Checking only whether the qube considers the window mapped therefore misses both cases.

5. I'd check the taskbar restore case specifically. Can the pending flag remain set indefinitely if no MapNotify arrives? Is losing another popup on the next remap acceptable, or can we clear the flag sooner without reopening the race? I'd also check how the serial comparison handles wraparound.

6. “qubes-guid then maps the window as a managed window.”

   “Written with AI assistance: AI models found the bug by reading the code, wrote the patch, the test programs and this text, built the packages and ran the tests, with nothing checked by hand.”

7. Yes. I'd want to see the before and after screenshots, whether both ways of retaining a frame were tested, and what happened in the taskbar restore case the author explicitly asks me to check.
