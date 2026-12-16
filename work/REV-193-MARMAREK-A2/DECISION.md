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
