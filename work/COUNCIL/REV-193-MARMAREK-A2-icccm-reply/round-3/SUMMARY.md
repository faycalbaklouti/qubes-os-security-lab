# Council REV-193-MARMAREK-A2-icccm-reply, round 3 (reply, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-icccm-r3-input.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 40 s |
| reader reply-icccm-r3-input.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-icccm-r3-input.md

Cut text: `/srv/lanes/council/REV-193-MARMAREK-A2-icccm-reply/round-3/cut-reply-icccm-r3-input.md` (5 cuts applied, 0 not found in the text).

### Cuts

- DELETE " in two commits"
- REPLACE "the `MSG_UNMAP` handling into a new `handle_unmap()`" WITH "`MSG_UNMAP` handling into a new `handle_unmap()`"
- REPLACE "when the qube unmaps it after minimizing it" WITH "when the qube minimizes then unmaps it"
- REPLACE "5 of 5 tries" WITH "5/5"
- REPLACE "The next map by the qube" WITH "The qube's next map"

### Reader

1. The reply addresses a missing ICCCM notification when a qube withdraws a window. The revised code uses `XWithdrawWindow()` so xfwm4 recognizes the withdrawal even if the window was already minimized.

2. When a qube minimizes and then unmaps a window, xfwm4 leaves it minimized in its frame and on the taskbar. This affects users running xfwm4.

3. It moves `MSG_UNMAP` handling into `handle_unmap()` and replaces `XUnmapWindow()` with `XWithdrawWindow()`.

4. `XWithdrawWindow()` also sends the synthetic `UnmapNotify` to the root window required by ICCCM 4.1.4.

5. I'd check how the change handles already unmapped and override-redirect windows, and whether remapping restores normal window management. I'd also ask whether another supported window manager was available for testing.

6. I would have skimmed these sentences:
   - “2931bcdb only moves `MSG_UNMAP` handling into a new `handle_unmap()`.”
   - “All normal-use checks with the qube's own GUI agent passed.”
   - “Written with AI assistance (patches, tests and this reply by Claude Fable 5.1, edits by Claude Opus 5.5, reviews by GPT 6.3 Astra and Gemini 4 Neon).”

7. There is no “Testing and verification” section to open. I'd follow the logs link to see which normal-use cases were tested and how the override-redirect results were measured.
