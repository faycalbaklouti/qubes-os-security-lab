1. This fixes how the GUI daemon tells the window manager that a qube has withdrawn a minimized window. The reply explains the two commits and reports the results on xfwm4.

2. When a qube unmaps a minimized window, xfwm4 still treats it as minimized. Users see a taskbar entry for a window the application has withdrawn.

3. The first commit extracts `handle_unmap()`. The second replaces `XUnmapWindow()` with `XWithdrawWindow()`.

4. `XWithdrawWindow()` also sends the synthetic `UnmapNotify` to the root window that ICCCM 4.1.4 requires.

5. I'd check whether the synthetic event is appropriate for override-redirect windows and what the normal-use checks covered. The proof link still contains `TRACKER_SHA`, so I can't inspect the evidence from this reply.

6. I would have skimmed these two sentences:
   - “All normal-use checks with the qube's own GUI agent passed.”
   - “Written with AI assistance (patches, tests and this reply by Claude Fable 5.1, edits by Claude Opus 5.5, reviews by GPT 6.3 Astra and Gemini 4 Neon).”

7. There is no “Testing and verification” section in this reply. I'd open the proof link once it works to check the override-redirect and remapping tests.
