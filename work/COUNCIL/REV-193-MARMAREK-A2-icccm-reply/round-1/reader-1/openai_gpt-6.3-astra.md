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
