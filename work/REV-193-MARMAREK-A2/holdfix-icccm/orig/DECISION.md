# REV-193-MARMAREK-A2: why the code was written again (16 Dec)

The pre-judge held REV-193-MARMAREK-A2-revision for authorship only. Tree 1310f3d9 (commit 73b5b928, first 756687c8) was written in lane REV-193-MARMAREK on lanes4, which can't be reached. No backup holds that lane's transcript, and 13 of its 26 added lines match the Gemini 4 Carbon head 63761e0a word for word. Submitted code must be written by a Claude model, shown by a transcript, so this session (Claude Opus 5.5, anthropic/claude-opus-5-5, session 01a27cc4 on aws2, from 02:53Z) wrote every changed line again with its own edits.

How: a new worktree from main 4d8c2519. I read the window map lifecycle on main (handle_map(), handle_configure_from_vm(), moveresize_vm_window(), validate_override_redirect(), process_xevent_reparent(), process_xevent_mapnotify(), the MSG_UNMAP case, the XEmbed path), then wrote the change in five edits of xside.c and one of xside.h. marmarek's review comment and the reviewed branch were the description of what the change must do; no line was copied from them.

What it does (unchanged behaviour):
- validate_override_redirect() keeps override-redirect unchanged while the window is mapped (as on main), framed by the window manager (local_frame_winid), or while a map request of qubes-guid may still be pending (map_request_pending). This is the condition marmarek named.
- map_vm_window() sets map_request_pending and the request serial for every XMapWindow() of a window without override-redirect, at both such call sites: handle_map() and moveresize_vm_window(). The XEmbed path maps only docked windows, which can't get override-redirect.
- process_xevent_mapnotify() clears the flag only for a MapNotify that is not older than that request.

Differences from tree 1310f3d9, none in behaviour:
- The new fields sit next to is_mapped in struct windowdata, and the comments are new.
- The helper sits just before moveresize_vm_window(), its first caller.
- process_xevent_mapnotify() runs the serial check without `map_request_pending &&` in front. Clearing a flag that is already false does nothing.
- Size: 26 added and 4 removed lines in 2 files (30), before 27 and 5 (32). style-check shape: 0 FAIL, 0 WARN.

Result: commit c56d250fd9ccd7c2ae46bdba533788c34dcdacdf, tree acc76afad3e954f63625a59c3c0e0649288f4e60, on main 4d8c2519. The commit message is commit-msg.txt, written by this lane in an earlier Claude session, and still true. Author and committer are faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>. It is unsigned, with no trailers, and still cherry-picks cleanly onto release4.3 0542143e.

Because the tree changed, the build, the shape round and the live test ran again on this tree (SUMMARY.md). The tree 1310f3d9 artefacts are kept in superseded-tree1310f3d9/ and are not part of the item.


## 16 Dec, from 13:05Z: marmarek's ICCCM request (session 01a27ef5, Claude Opus 5.5)

marmarek's second comment (4946180773) named the cause of the interaction and asked for two things: the synthetic UnmapNotify of ICCCM 4.1.4 after the unmap, and a new handle_unmap() for the MSG_UNMAP handling. Choices, each with the council's agreement (plan round, patch rounds 1-2, shape round 1 on tree 04b30a80):

- XWithdrawWindow() rather than an explicit XSendEvent(): it is Xlib's function for exactly this transition (unmap plus the synthetic UnmapNotify with the spec's fields), one line, and the file already uses its counterpart XIconifyWindow() for the minimize request. The comment above the call names ICCCM 4.1.4 and says why the plain unmap isn't enough.
- Two commits on top of the signed PR head e8336df4, not one: the move is a pure move (b3116024, no behaviour change) and the withdraw is a one-line change plus its comment (b128b31c), so a reviewer can see the functional difference directly. Nothing in the first commit changed, so the push extends the remote head (no history rewrite).
- Nothing else: the other two XUnmapWindow() calls are not withdraws, the pending flag and the override-redirect check stay, no test commit because the repository has no C test harness (the proof is the live run).

Written in this session by hand (commit messages reworded after the critics' points; "VM" kept as the repository's commits say). The live run on bare-metal Qubes OS 4.3.2 compared main, the PR head, this tree, the PR head again (reverted) and stock in one session; the must-keep list ran in a second pass with qvm-start-daemon under the name dom0 (that host's local name falls back to its hostname, so qvm-start-daemon skips every qube there). The PR body and the reply were written by Claude Fable 5.1 through prose_writer.py (the writer gate's first choice today), with placement fixes by this session, and cut-only rounds.
