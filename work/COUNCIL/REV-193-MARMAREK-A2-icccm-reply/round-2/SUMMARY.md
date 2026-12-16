# Council REV-193-MARMAREK-A2-icccm-reply, round 2 (reply, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-icccm-r2-input.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 38 s |
| reader reply-icccm-r2-input.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-icccm-r2-input.md

Cut text: `/srv/lanes/council/REV-193-MARMAREK-A2-icccm-reply/round-2/cut-reply-icccm-r2-input.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The first commit moved MSG_UNMAP handling into a new `handle_unmap()` without changing behaviour." WITH "The first commit only moved MSG_UNMAP handling into a new `handle_unmap()`."
- REPLACE "This Xlib function unmaps the window and sends the synthetic UnmapNotify to the root window as ICCCM 4.1.4 requires." WITH "It unmaps the window and sends the synthetic UnmapNotify to the root window required by ICCCM 4.1.4."
- DELETE "The override-redirect check is unchanged."
- REPLACE "On both the reviewed head and main, it stayed iconic in its frame, 5 of 5." WITH "On the reviewed head and main, it stayed iconic in its frame, 5/5 each."
- REPLACE "The qube's next map restores it as a managed window." WITH "The next map by the qube restores window management."

### Reader

1. This fixes how the GUI daemon tells the window manager that a qube has withdrawn a minimized window. The reply explains the two commits and reports the results on xfwm4.

2. When a qube unmaps a minimized window, xfwm4 still treats it as minimized. Users see a taskbar entry for a window the application has withdrawn.

3. The first commit extracts `handle_unmap()`. The second replaces `XUnmapWindow()` with `XWithdrawWindow()`.

4. `XWithdrawWindow()` also sends the synthetic `UnmapNotify` to the root window that ICCCM 4.1.4 requires.

5. I'd check whether the synthetic event is appropriate for override-redirect windows and what the normal-use checks covered. The proof link still contains `TRACKER_SHA`, so I can't inspect the evidence from this reply.

6. I would have skimmed these two sentences:
   - “All normal-use checks with the qube's own GUI agent passed.”
   - “Written with AI assistance (patches, tests and this reply by Claude Fable 5.1, edits by Claude Opus 5.5, reviews by GPT 6.3 Astra and Gemini 4 Neon).”

7. There is no “Testing and verification” section in this reply. I'd open the proof link once it works to check the override-redirect and remapping tests.
