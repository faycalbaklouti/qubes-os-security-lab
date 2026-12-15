# REV-193-MARMAREK-A2: lane notes

Lane host qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636. Model: anthropic/claude-opus-5-5 (PI_MODEL claude-opus-5-5, PI_PROVIDER anthropic); Fable 5.2 access is constrained, so this writer lane runs on Opus 5.5.

skills loaded: qubes-code-quality/SKILL.md 89ff5616, qubes-description-quality/SKILL.md 96ef182e (newer than the f4e23140 the old lane read: it adds the bold "Testing and verification" spoiler rule of 15 Dec), clear-human-communication/SKILL.md ce0062ea, qubes-maintainer-review/SKILL.md cac13d2e, qubes-submission-council/SKILL.md c4bf7894 2026-12-15T21:30:46Z
guide read: qubes-gui-daemon (qubes-code-quality/references/repos/qubes-gui-daemon.md 91c202f6, references/families/gui.md 9b988374) 2026-12-15T21:30:46Z

## Move from REV-193-MARMAREK

REV-193-MARMAREK ran on lanes4, unreachable since about 19:59 UTC. Read on aws: its PLAN.md, ANALYSIS.md, NOTES.md (last written 13:56), commit-msg.txt, patch-r2.patch, and COUNCIL/REV-193-MARMAREK rounds 1-5. Its builds and bundles are on aws2 in /srv/rev193m (rev193m-build4.bundle: branch fix/keep-managed-windows-non-or at 756687c8 on main 4d8c2519), its kit and logs on perf2bm in /root/e2e/REV193M. Its STATUS on aws says it moved here; left as it is. It queued nothing: no REV-193-MARMAREK item in JUDGE-QUEUE items/, held/ or done/ (checked 21:28 UTC; JUDGE-QUEUE/held/RESUBMIT-CODE-gui-daemon-193.md still holds the older 40-line revision).

Finished there and not repeated: analysis of the state transitions; plan council round 1; patch rounds 2 and 3; shape round 4 clean on tree 1310f3d9 (`ship` from GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon); RPM builds of main and tree 1310f3d9; live runs 1-3 on perf2bm (runs 2 and 3 with the dom0 session locked during part of the run, so the must-keep list of tree 1310f3d9 was never complete). Its run 4 (t193q.sh) waited two hours for the perf2bm lock and gave up at 18:31 UTC without changing anything.

Missing council responses completed here: COUNCIL/REV-193-MARMAREK/round-3/RESPONSES.md (copied from round-4/inputs/RESPONSES.md, which is the old lane's round-3 answer), round-4/RESPONSES.md (written here), round-5/RESPONSES.md (written here, answered by the new reply rounds of item REV-193-MARMAREK-A2-reply).

## Maintainer comment (C6.3)

marmarek, inline review comment 4928925920, 2026-12-15T11:53:17Z, gui-daemon/xside.c line 3941 of 63761e0a: "This is quite complicated interaction. Wouldn't it be enough to refuse flipping override-redirect if `vm_window->map_request_pending || vm_window->local_frame_winid`?"
In one sentence: keep override-redirect unchanged while a map request of ours is pending or the window is in a frame, instead of the attribute query, the parent query and the reparent-time clearing.
Asked for: that condition, and dropping the interaction around it. Not asked for: anything else.

## Thread state

Anonymous GitHub API, 2026-12-15 about 21:30 UTC: PR open, head 63761e0a, base main 4d8c2519 (main unchanged since 5 Dec), one review (marmarek, COMMENTED, 11:53:17Z) with the one inline comment above, no issue comments, no newer review comment. qubes-issues#11351 open: C: gui-virtualization, P: major, security, needs diagnosis, pr submitted, affects-4.3.

## Maintainer-view re-read of the window lifecycle (xside.c on tree 1310f3d9)

- `validate_override_redirect()` is the one place that decides whether a window may change override-redirect; `handle_create()` (fresh window: all flags 0), `handle_map()` and `handle_configure_from_vm()` call it. `handle_configure_from_vm()` passes the current flag, so the new condition can't change that path; it can only still be forced off by the size protection.
- `handle_map()` returns early while `is_mapped` is set; MSG_UNMAP clears `is_mapped`. qubes-guid has no UnmapNotify handler, so a minimize by the window manager leaves `is_mapped` set.
- `process_xevent_mapnotify()` never sets `is_mapped`: when the window manager maps a window that the qube unmapped (restore from the taskbar), qubes-guid sends MSG_MAP to the qube and the qube's answering MSG_MAP reaches `handle_map()`, whose `XMapWindow()` then has no effect (the window is already mapped) and generates no MapNotify. That is the only way to a stale pending flag: the qube unmaps a minimized window, the user restores it, the qube maps it. The flag then clears on the next MapNotify generated after the server processed that request, which is the next real map of the window.
- `moveresize_vm_window(..., true)` only ever turns override-redirect off (size protection); it maps through the helper, so that MapRequest is tracked too. `process_xevent_xembed()` maps docked windows directly; docked windows can't be override-redirect (`validate_override_redirect()` returns 0 for them, `handle_dock()` clears the flag).
- Stale values only refuse more: `local_frame_winid` until the ReparentNotify to root; `map_request_pending` until the next MapNotify after our last map. A refused flip maps the window as a managed window.
Result: agrees with ANALYSIS-REV-193-MARMAREK.md; no code change. The round-5 critics were right that the old reply misstated the precondition of the stale flag.

## Size and duplication (C3.1, C3.7)

- `git diff --numstat origin/main`: xside.c 25+/5-, xside.h 2+/0-. style-check shape: 0 failures, 1 WARN (size, 32 changed non-test lines). Reason: the rule itself is two lines; main has no pending-map tracking, so it needs the two fields, the 8-line helper that replaces both `XMapWindow()` calls of non-docked windows, and the 4-line clearing in `process_xevent_mapnotify()`; 11 of the 32 lines are comments.
- `XMapWindow(g->display, vm_window->local_winid)`: 2 places on base (handle_map, moveresize_vm_window), 1 on head (map_vm_window). `req_override_redirect = vm_window->override_redirect`: 1 on base, 1 on head. No second place computes the same thing.
- style-check commit-msg on 756687c8: 0 failures, 0 warnings (INFO only: S2 line 9, S3 lines 15 and 19; kept, they read as the maintainer's commit messages do).
- Author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned (the executor signs), no Co-authored-by or Signed-off-by trailer.

## Build check

/srv/rev193m/logs on aws2 (old lane, Fedora 41 container localhost/rcgd-f41b): main and 756687c8 both `make all BACKEND_VMM=xen` with 12 compiler calls under -Werror, 0 warnings; `black -l80 --check` 4 files unchanged. Checked here: the rmfinal debugsource RPM's xside.c and xside.h are byte-identical to tree 1310f3d9, rmmain's xside.c to main 4d8c2519; the RPMs on aws2 and perf2bm have identical sha256.

## Live run on perf3bm (this lane)

perf2bm's /root/e2e/LOCK and LOCK.display are held since about 16:24 UTC by RESUBMIT-CODE-core-admin-client-w2a: its e541.sh (pid 3089793) started `qvm-start-daemon --all --watch` (pid 3089795), which inherited both lock descriptors and still runs. Not ours; left alone. Follow-up for the orchestrator: that lane's daemon keeps perf2bm's lock until it is stopped.
So the run uses perf3bm: kit /root/e2e/REV193MA2 (copied from /root/e2e/REV193M on perf2bm, with m193a2.py adding the next remap after each reuse try, pkg.sh pointing at this kit, t193a2.sh as the run script); stock RPMs identical to perf2bm's /root/e2e/L2/stock; throwaway qube e2e-r193a2-gui (fedora-44-xfce, no network). Started 2026-12-15T21:42:54Z with both perf3bm locks.
