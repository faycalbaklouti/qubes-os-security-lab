1. The revision removes X server queries from the override-redirect check and keeps track of outstanding map requests. It also explains a case where restoring a minimized window can leave the next remap under window manager control.

2. An immediate override-redirect remap already stays managed if the window manager still holds the frame. The revision adds another case for xfwm4 users who restore a window from the taskbar after the qube has unmapped it.

3. It adds the suggested condition alongside `is_mapped` in `validate_override_redirect()` and removes the X server queries. It retains the request serial to distinguish old `MapNotify` events from the one the daemon is waiting for.

4. An older `MapNotify` mustn't clear the pending flag for a newer map request. Why removing the queries is worth the additional managed remap isn't stated.

5. I'd check whether the pending flag can remain set beyond that one extra remap, and whether the same behavior occurs with other supported window managers. I'd also want to see the exact condition referenced by “your condition.”

6. “Yes.”

   “Dropping the queries adds one more case.”

   “Written with AI assistance (original patch by Gemini 4 Carbon, revision, live testing and reply by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).”

7. Yes, if available. I'd want to see the taskbar restore sequence reproduced and confirm that override-redirect works again after the window manager releases the frame. There's no “Testing and verification” section in this reply.
