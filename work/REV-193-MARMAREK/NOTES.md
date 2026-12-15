# REV-193-MARMAREK: lane notes

Lane host <lab-host> boot_id f5499e3c-8777-430a-b19c-e05bdad32330. Model: anthropic/claude-opus-5-5 (PI_MODEL; the writer gate moved this lane off Fable 5.2, family.note 12:00:04Z).

skills loaded: qubes-code-quality/SKILL.md 89ff5616, qubes-description-quality/SKILL.md f4e23140, clear-human-communication/SKILL.md ce0062ea, qubes-maintainer-review/SKILL.md cac13d2e, qubes-submission-council/SKILL.md c4bf7894 2026-12-15T12:15:14Z
guide read: qubes-gui-daemon (qubes-code-quality/references/repos/qubes-gui-daemon.md 91c202f6, qubes-code-quality/references/families/gui.md 9b988374) 2026-12-15T12:15:14Z

## Maintainer comment (C6.3)

marmarek, inline review comment 4928925920, 2026-12-15T11:53:17Z, gui-daemon/xside.c line 3941 of 63761e0a: "This is quite complicated interaction. Wouldn't it be enough to refuse flipping override-redirect if `vm_window->map_request_pending || vm_window->local_frame_winid`?"

In one sentence: replace the attribute query, the root-parent query and the reparent-time clearing with one rule, keep override-redirect unchanged while a map request is pending or the window is in a frame.

Asked for: the simpler rule (refuse the flip on map_request_pending || local_frame_winid), and by implication dropping the complicated interaction around it.
Not asked for: anything else (no new defence in depth, no ICCCM synthetic UnmapNotify, no _NET_FRAME_EXTENTS change).

## Thread state

Read anonymously 2026-12-15 ~12:08 UTC (tmp/gh-*.json): PR open, head 63761e0a, base main 4d8c2519 (unchanged), one review (marmarek, COMMENTED, 11:53:17Z) with the one inline comment above, no issue comments. qubes-issues#11351 open, labels security, P: major, needs diagnosis, pr submitted, affects-4.3, 0 comments.
Held item: JUDGE-QUEUE/held/RESUBMIT-CODE-gui-daemon-193.md (the unpushed 40-line revision of 14 Dec, tree 3988cdb7); its items/ JSON is still present, held by that file.

skills loaded (session 2, model ai-gateway-anthropic/claude-opus-5-5): qubes-code-quality/SKILL.md 89ff5616, qubes-description-quality/SKILL.md f4e23140, clear-human-communication/SKILL.md ce0062ea, qubes-maintainer-review/SKILL.md cac13d2e, qubes-submission-council/SKILL.md c4bf7894 2026-12-15T13:17:41Z
guide read (session 2): qubes-gui-daemon (references/repos/qubes-gui-daemon.md 91c202f6, references/families/gui.md 9b988374) 2026-12-15T13:17:41Z
Resume 2026-12-15T13:17:41Z: attempt 1 ended after 20 errored turns (provider suspended the anthropic/claude-opus-5-5 route); it only read files. No lab lock, package swap, qube or build was started by it. Lab hosts at resume: perf2bm held by EXP-U50-01-FABLE, perf3bm held by RESUBMIT-CODE-gui-daemon-w2b (gui-daemon w2bmain swap).

## Revision (2026-12-15T13:56:57Z)

- Branch fix/keep-managed-windows-non-or on main 4d8c2519: commit 097c7a56, tree 9eab52146f7f9cb34a35722acf53094d46881d2f, 2 files, 26 insertions, 5 deletions (reviewed head 63761e0a: 2 files, 123 insertions, 7 deletions). Author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned (the executor signs), no Co-authored-by.
- Who wrote it: Claude Opus 5.5 (this lane; PI_MODEL claude-opus-5-5 via ai-gateway-anthropic; Fable 5.2 unavailable at lane start, family.note). The attribution record says 63761e0a was written by Gemini 4 Carbon (RESUBMIT-ATTRIB attribution[24], patch step). The prototype at 13:29 had carried its map_vm_window() comment, the MapNotify comment and both field comments over word for word; at 2026-12-15T13:56:57Z I wrote those again in my own words (tree 9255fa52 -> 9eab5214). The field name map_request_pending stays because marmarek's comment names it; the statements are what the design needs.
- C3.1 size: 31 changed non-test lines (style-check shape WARN). Reason: the rule itself is 2 lines in validate_override_redirect(); main has no pending-map tracking, so it needs the 2 fields, the 8-line helper that replaces the 2 XMapWindow() calls, the 4-line clearing in process_xevent_mapnotify() and the updated comment. A plain bool would save 3 lines but lets an older MapNotify clear a newer request (round-1/RESPONSES.md).
- C3.7 counts: "XMapWindow(g->display, vm_window->local_winid)" 2 places on base (handle_map, moveresize_vm_window), 1 on head (map_vm_window); "req_override_redirect = vm_window->override_redirect" 1 on base, 1 on head.
- C3.8: round 1 findings triaged in COUNCIL/REV-193-MARMAREK/round-1/RESPONSES.md; shortstat before and after round 1: 26+/5- (unchanged).
- Builds (aws2, localhost/rcgd-f41b, Fedora 41): main 4d8c2519 -> rmmain; revision 097c7a56 -> rm193. make all BACKEND_VMM=xen: 12 compiler calls with -Werror, 0 warnings on both; black -l80 --check: 4 files unchanged on both.
- style-check commit-msg: 0 failures, 0 warnings (INFO W7 "That" on line 15: the antecedent is the previous sentence's condition; kept). style-check shape: 0 failures, 1 WARN (size, reason above).
- Round 2 (patch) was started at 13:50 on the prototype tree and stopped at 2026-12-15T13:56:57Z because the tree changed; its partial folder had no SUMMARY.md and was removed; round 2 runs again on 097c7a56.
- Live run: kit /root/e2e/REV193M on perf2bm (bare-metal Qubes OS 4.3.2, KSM off), queued at 13:48:48Z behind the shared locks (held by another lane).

