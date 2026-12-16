# Council REV-193-MARMAREK-A2-reply-v2, round 1 (reply, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 28 s |
| reader reply.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.md

Cut text: `/srv/lanes/council/REV-193-MARMAREK-A2-reply-v2/round-1/cut-reply.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Yes, that's enough." WITH "Yes."
- REPLACE "I added your condition to `validate_override_redirect()`, next to the `is_mapped` check, so the decision doesn't query the X server." WITH "I added your condition beside `is_mapped` in `validate_override_redirect()`, removing the X server queries from that check."
- REPLACE "I kept the request serial, so that a `MapNotify` from before the last `XMapWindow()` request can't clear the pending flag." WITH "I kept the request serial so a `MapNotify` predating the last `XMapWindow()` can't clear the pending flag."
- REPLACE "As with the reviewed version, an immediate remap with override-redirect stays managed while the window manager still holds the window in a frame." WITH "As before, an immediate remap with override-redirect stays managed while the window manager still holds the frame."
- REPLACE "When the qube then maps it too, qubes-guid sets the pending flag, but the X server sends no `MapNotify` for a window that is already mapped." WITH "When the qube then maps it, qubes-guid sets the pending flag, but the window is already mapped, so X sends no `MapNotify`."
- REPLACE "So the next remap of that window with override-redirect comes up as a managed window, and its `MapNotify` clears the flag." WITH "The next remap with override-redirect stays managed, and its `MapNotify` clears the flag."

### Reader

1. The revision removes X server queries from the override-redirect check and keeps track of outstanding map requests. It also explains a case where restoring a minimized window can leave the next remap under window manager control.

2. An immediate override-redirect remap already stays managed if the window manager still holds the frame. The revision adds another case for xfwm4 users who restore a window from the taskbar after the qube has unmapped it.

3. It adds the suggested condition alongside `is_mapped` in `validate_override_redirect()` and removes the X server queries. It retains the request serial to distinguish old `MapNotify` events from the one the daemon is waiting for.

4. An older `MapNotify` mustn't clear the pending flag for a newer map request. Why removing the queries is worth the additional managed remap isn't stated.

5. I'd check whether the pending flag can remain set beyond that one extra remap, and whether the same behavior occurs with other supported window managers. I'd also want to see the exact condition referenced by “your condition.”

6. “Yes.”

   “Dropping the queries adds one more case.”

   “Written with AI assistance (original patch by Gemini 4 Carbon, revision, live testing and reply by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).”

7. Yes, if available. I'd want to see the taskbar restore sequence reproduced and confirm that override-redirect works again after the window manager releases the frame. There's no “Testing and verification” section in this reply.
