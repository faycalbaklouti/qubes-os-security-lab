# Context for the plan round

Hold reason (pre-judge, verbatim): The code is ready: tree 04b30a80 does what marmarek asked in 4946180773 (a new handle_unmap(), and XWithdrawWindow() sends the ICCCM 4.1.4 synthetic UnmapNotify), and it matches the clean shape round byte for byte. Two things block it. First, the transcript of the session that wrote the commits, the tests and the proof page (/srv/lanes/REV-193-MARMAREK-A2/out.jsonl, 13:05:50Z-14:12:31Z) has all 173 assistant messages on anthropic/claude-fable-5-1, yet the item's models record, DECISION.md and the published proof page (tracker badb581a) credit Claude Opus 5.5. Second, the body round's reader quoted four sentences besides the disclosure, but RESPONSES.md says it quoted none, so 'XWithdrawWindow() does both.' and the xfwm4 reparent sentence stay without a required fact. Lane REV-193-MARMAREK-A2 should correct the models record (code, commit messages, tests and proof page by Claude Fable 5.1), republish the proof page, delete or justify the reader-quoted sentences in RESPONSES.md, and requeue with the same tree.

Orchestrator: fix each point the way the judge asks; PLAN.md and a --kind plan round before changing a text; the title in the prose round; every claim visible on the page it links; the models record complete with one key per step; don't publish model lists or post anything; a point only the orchestrator can decide goes in the item's notes.

Model mix per session file of this lane (assistant messages, provider/model, first..last):
- 01a27b98: anthropic/claude-opus-5-5 183, ai-gateway-anthropic/claude-opus-5-5 48, openai/gpt-6.3-astra 7 (23:59Z, redone after a resume)
- 01a27c26, 01a27c75, 01a27cc4 (code c56d250f), 01a27db7: anthropic/claude-opus-5-5 only
- 01a27ef5 (13:06:01Z-14:12:56Z, the ICCCM commits, run 7, proof r4, texts' placement fixes): anthropic/claude-fable-5-1 173, nothing else
- writer logs: body and reply by prose_writer.py, model=claude-fable-5-1

Body round reader-1 answer 6 quoted: (1) "A malicious qube controls every GUI message its agent sends to qubes-guid." (2) "The new handle_unmap() handles MSG_UNMAP and calls XWithdrawWindow() instead of XUnmapWindow()." (3) "XWithdrawWindow() does both." (4) "xfwm4 then reparents the window to the root window, removes it from the client list and taskbar, and sets WM_STATE to WithdrawnState." (5) the disclosure.

Commit message of b128b31c ends: "ICCCM 4.1.4 requires a client that withdraws a window to follow the unmap with a synthetic UnmapNotify sent to the root window. Use XWithdrawWindow(), which does both."

Current body paragraph 4: "The new handle_unmap() handles MSG_UNMAP and calls XWithdrawWindow() instead of XUnmapWindow(). Unmapping a minimized window has no effect because the window manager has already unmapped it. For this case, ICCCM 4.1.4 requires a synthetic UnmapNotify to the root window after the unmap. XWithdrawWindow() does both. xfwm4 then reparents the window to the root window, removes it from the client list and taskbar, and sets WM_STATE to WithdrawnState. The check is still needed: a map with override-redirect can arrive before the window manager processes the withdrawal, while the frame or map request still exists."
Paragraph 5: "When a qube unmaps a minimized window, its taskbar entry used to stay until the next map. It now disappears on unmap and returns on the next map."
