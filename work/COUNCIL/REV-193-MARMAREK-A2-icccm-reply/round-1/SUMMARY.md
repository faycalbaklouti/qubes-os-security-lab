# Council REV-193-MARMAREK-A2-icccm-reply, round 1 (reply, QubesOS/qubes-gui-daemon), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-icccm-r1-input.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 40 s |
| reader reply-icccm-r1-input.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-icccm-r1-input.md

Cut text: `/srv/lanes/council/REV-193-MARMAREK-A2-icccm-reply/round-1/cut-reply-icccm-r1-input.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I moved the MSG_UNMAP handling into a new `handle_unmap()` in its own commit, with no behaviour change, and in a second commit made it call `XWithdrawWindow()` instead of `XUnmapWindow()`." WITH "The first commit moved MSG_UNMAP handling into a new `handle_unmap()` without changing behaviour. The second replaced `XUnmapWindow()` with `XWithdrawWindow()`."
- REPLACE "That is Xlib's function for the ICCCM 4.1.4 transition: it unmaps the window and sends the synthetic UnmapNotify to the root window." WITH "This Xlib function unmaps the window and sends the synthetic UnmapNotify to the root window as ICCCM 4.1.4 requires."
- REPLACE "On Qubes OS 4.3.2 with xfwm4, when the qube unmaps a window it had minimized, xfwm4 now withdraws it" WITH "On Qubes OS 4.3.2, xfwm4 now withdraws a window when the qube unmaps it after minimizing it"
- REPLACE "On the reviewed head and on main the window stayed iconic in its frame, 5 of 5." WITH "On both the reviewed head and main, it stayed iconic in its frame, 5 of 5."
- REPLACE "The qube's next map shows it again as a managed window, the override-redirect reproducer did not end inside a frame in 110 tries, and the normal-use checks with the qube's own GUI agent all passed." WITH "The qube's next map restores it as a managed window. None of 110 override-redirect runs ended inside a frame. All normal-use checks with the qube's own GUI agent passed."
- REPLACE "I didn't test KDE or other window managers." WITH "I tested only xfwm4."

### Reader

1. The GUI daemon now tells the window manager when a qube withdraws a minimized window. The reply explains how the change follows the ICCCM and reports the results with xfwm4.

2. On Qubes OS 4.3.2 with xfwm4, a window that a qube unmaps after minimizing it stays in its frame and remains on the taskbar. This affects users of applications that unmap minimized windows.

3. The first commit extracts `handle_unmap()` without changing behavior. The second replaces `XUnmapWindow()` with `XWithdrawWindow()`, keeping the existing override-redirect check.

4. `XWithdrawWindow()` also sends the synthetic `UnmapNotify` to the root window that ICCCM 4.1.4 requires.

5. I'd check whether the same behavior holds with another window manager, what the normal-use checks covered, and whether the proof link works. It still contains `TRACKER_SHA`.

6. I would have skimmed these sentences:
   - “Both commits sit on top of the reviewed head; the override-redirect check is unchanged.”
   - “All normal-use checks with the qube's own GUI agent passed.”
   - “Written with AI assistance (patches and tests by Claude Opus 5.5, this reply by Claude Fable 5.1, reviews by GPT 6.3 Astra and Gemini 4 Neon).”

7. There is no “Testing and verification” fold in the rendered reply. I'd open the proof link to see how the override-redirect and normal-use checks were performed.
