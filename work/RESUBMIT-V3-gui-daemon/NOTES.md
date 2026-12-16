# RESUBMIT-V3-gui-daemon: lane notes

Lane host aws2 (hostname qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). Session model: anthropic/claude-opus-5-5 (PI_MODEL; the writer gate in family.note moved this lane from Fable 5.2 to Opus 5.5 at 2026-12-16T00:40:54Z). Claude Opus 5.5 writes the code decisions, commits, FACTS and records in this lane.

skills loaded: qubes-code-quality/SKILL.md debe010d, qubes-description-quality/SKILL.md 05feccfa, clear-human-communication/SKILL.md ce0062ea, qubes-submission-council/SKILL.md cbac893b, qubes-code-quality/references/repos/qubes-gui-daemon.md 91c202f6, qubes-code-quality/references/families/gui.md 9b988374 2026-12-16T00:54:26Z
guide read: qubes-gui-daemon (references/repos/qubes-gui-daemon.md, families/gui.md) 2026-12-16T00:54:26Z
rules read: /srv/lanes/AGENTS.md, /root/.omo/agent/AGENTS.md, JUDGE-QUEUE/README.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md 2026-12-16T00:54:26Z

## State read at the start
- upstream main 4d8c2519ec7037d4cf7199404505418d343e401d (git ls-remote), release4.3 0542143e; PR heads: #198 be749abe, #190 f1487285. qubes-gui-common main f8237f66.
- GitHub snapshot taken_at 2026-12-15T23:51:22Z: #198 open, one comment (DemiMarie 2026-12-14T16:46:39Z, asks for nothing), no review; #190 open, no comment, no review. QubesOS/qubes-issues#11368: 0 comments (anonymous API).
- Duplicate check: GitHub search repo:QubesOS/qubes-gui-daemon BUFFER_SIZE_MAX finds only our #190. JUDGE-QUEUE: RESUBMIT-CODE-gui-daemon-198 held (redo under the 15 Dec standards, never posted); PRIORITY-REJUDGE #198 done ([sec:mid]); nothing for #190. Our own revisions of our own PRs, not duplicates.
- Earlier reworks: #198 in lane RESUBMIT-CODE-gui-daemon (commit a6e4c06b, tree 8d6de2cc, proof published at tracker a1ef3c18); #190 in lane RESUBMIT-CODE-gui-daemon-w2a (decision, plan and lab runs for tree c1befca7; no council, FACTS or bundle; its aws2 checkout is gone).

## Progress (Claude Opus 5.5)

### #198
- Decision: keep the earlier rework's commit a6e4c06b (tree 8d6de2cc) unchanged; as a PR change it is a revision replacing be749abe. DECISION.md.
- Checks on 16 Dec: make all BACKEND_VMM=xen exit 0, 12 -Werror compiler calls, 0 warnings; black 4 files unchanged; microphone tests 9/9, on main and on a6e4c06 (work/logs/ci-checks.txt, lint-tests.txt).
- C3.7 counts: check_control_socket( 0 on main, 7 on the PR head, 0 on the revision; libvchan_write( 1/3/1; pa_stream_drop( 1/6/1.
- Shape round COUNCIL/RESUBMIT-V3-gui-daemon-PR-198 round 1: GPT 6.3 Astra, ship, 0 blocking; TREE recorded; RESPONSES.md.
- Text: prose_writer.py (claude-opus-5-5, MODEL.txt), then COUNCIL/RESUBMIT-V3-gui-daemon-PR-198-body round 1 (cut and reader GPT 6.3 Astra, clean). body.md = cut text + 2 restored security grounds + 1 reader-skimmed sentence deleted + whitespace.
- style-check: commit-msg 0 FAIL 0 WARN; shape 0 FAIL 1 WARN (size 74, re-indent); pr-body 0 FAIL 1 WARN (semicolon left by the cut round); proof README 0 FAIL 15 WARN (12 from the 14 Dec text).
- Proof folder updated in proof-for-publish (adds logs/build, logs/ci-checks-2026-12-16.txt, per-step Models used line).
- Queued: JUDGE-QUEUE/items/RESUBMIT-V3-gui-daemon-PR-198-revision.json.

### #190
- Decision: rewrite to one #define plus the protocol header include (option C); commit recreated, tree c1befca7 = the tree of the 15 Dec lab runs. DECISION.md, PLAN.md.
- C3.7: #define BUFFER_SIZE_MAX 1 place on main, 1 on the revision.
- Plan round 1 (GPT 6.3 Astra): 3 blocking accuracy points, CHOICE C; all fixed in the text, code unchanged. RESPONSES.md.
- Patch round 2 (GPT 6.3 Astra): 2 blocking evidence points (64 MiB case and the stop-reading limit before and after; a full-screen screenshot pair), CHOICE C; answered by the live run t190v3 on e2e1-lab2; commit message reworded per its non-blocking points (tree unchanged, commit a1ecf0e9).
- Checks: build -Werror 0 warnings, black, microphone tests 9/9 on main and the revision.

### Lab e2e1-lab2 (dom0 boot_id c9003412-a75d-4e74-b4a9-3f31cef0422d, Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, KSM run=0)
- 01:29Z setup-v3.sh: paste-template (clone of fedora-44-xfce with qubes-gui-agent 4.4.2 gamain from L2-e2e-gui), paste-source, paste-target (no netvm, 600/1500 MB). Official 4.3.20 RPMs (L2-e2e-gui/stock) match the installed headers.
- 01:33Z t190v3.sh took LOCK and LOCK.display, SWAP main. The target qube's first two starts produced no console output and hit the 120 s qrexec timeout; I raised qrexec_timeout of both throwaway qubes to 600 s (logged in SWAP.log); the third start booted in about a minute.
- aws3 and aws4 did not answer ssh (timeout) at 00:45Z; perf3bm and perf2bm had LOCK held by other lanes.

- 01:42-01:52Z t190v3.sh, case main-2560x1600: the qubes needed about 5 minutes after boot before their windows reached dom0's screen, longer than the script's 90 s waits; Ctrl+Shift+C went out while the source window was still mapping, so no copy happened (the dom0 clipboard metadata stayed at a 15 Dec entry). Result discarded.
- 01:52:34Z I stopped t190v3.sh with SIGTERM to its process group. That also killed its tee, so its exit handler did not restore the packages: from 01:52 to 01:56:55Z lab2's dom0 had the main test build installed with both locks released. restore.sh (under LOCK) put the official 4.3.20 set back at 01:56:55Z: header hashes OK, rpm -V clean on all five packages, SELinux module count 0 (was 0), qubes-guid sha256 dbc928611de9af1a as at the start; SWAP END logged by hand. Lesson: stop a run by signalling only the script's PID; t190v3b.sh writes its exit handler's output straight to its log and traps TERM, INT and HUP.
- 01:57:39Z t190v3b.sh: the two qubes booted once, only qubes-guid restarted per build, windows waited for up to 300 s, the active window checked before every key press.
- 01:59Z the test program l2e_clip.py quit by itself after 300 s (its own timer), which also ended the source window in the first run; raised to 1800 s in the harness on lab2 and copied into paste-source by hand (paste-target gets it from the script after its X server is up).
- 02:19Z case main-2560x1600 of t190v3b.sh: the call that starts the test program in paste-target had hit a qrexec timeout at 02:09 (lab host load 9.3 from another lane's rpmbuild); I started the program by hand with the same command while the script waited for its window. Logged in SWAP.log; the proof page says so.

## Resume (second session, Claude Opus 5.5, from 2026-12-16T02:40Z)

skills loaded: qubes-code-quality/SKILL.md, qubes-description-quality/SKILL.md, clear-human-communication/SKILL.md, qubes-submission-council/SKILL.md, qubes-code-quality/references/repos/qubes-gui-daemon.md, qubes-code-quality/references/families/gui.md 2026-12-16T02:43Z
guide read: qubes-gui-daemon 2026-12-16T02:43Z

- State found: #198 queued (JUDGE-QUEUE/items/RESUBMIT-V3-gui-daemon-PR-198-revision.json); GitHub snapshot of 01:58:57Z shows no new comment or review on #198 or #190 since the start of this lane. #190: t190v3b.sh still running on e2e1-lab2 (pid 1653405, both locks held), rev190 installed at 02:34:08Z; the test qubes paste-source and paste-target running, paste-template halted.
- Case main-stopread of t190v3b.sh did not run: the target qube's GUI agent had exited at 02:19:39 ("qubes-gui: Error while vchan send hdr, terminating") when its dom0 qubes-guid ended in case main-2560x1600, and its unit has Restart=no, so the restarted qubes-guid had nothing to connect to (no L2E-DST window, no qubes-guid pid). The same hang stopped the revision phase: qvm-start-daemon paste-target waited on qubes.SetMonitorLayout from 02:34.
- 02:47Z I restarted qubes-gui-agent in paste-target by hand (systemctl reset-failed and restart, as root in that qube); it connected at 02:48:08 and the revision phase went on. Logged in SWAP.log; the proof page says so. The main stop-reading case gets its own short run after t190v3b.sh (t190v3c.sh).
- 02:50:25Z the revision case of t190v3b.sh failed like `main` (`double_buffer_append: req_size=16384000`). The installed rev190 binary has the new limit (objdump: `$0x4989680`, 77,108,864, twice; built from b26eb40c, tree c1befca7), so that message came from a qubes-guid with the old limit. qubes-guid re-executes itself as `qubes-guid -f -N <vm> ...` on an agent disconnect (xside.c restart_guid), and the script's `pgrep -f "qubes-guid -N <vm> "` missed that form (empty pids in the log), so a qubes-guid from before the swap most likely handled the paste. Revision phase of t190v3b.sh not valid; its main 2560x1600 case is (pid found, started after the swap).
- 03:01:39Z stopped t190v3b.sh with TERM to its pid only; its exit handler restored the official 4.3.20 RPMs at 03:06:51Z (header hashes OK, rpm -V clean on all five, SELinux module count 0 as at the start), qubes shut down. t190v3c.sh dropped before use.
- 03:07:25Z t190v3d.sh (both pgrep forms, kill all guids of a qube, restart its GUI agent, binary check before each case). 03:13Z both qubes-guid starts failed with `Failed to connect to gui-agent`: qubes-guid calls libvchan_client_init() once, with no wait, and the restarted agent took about a minute to get its X server up. 03:17Z stopped it the same way (TERM to its pid); its exit handler restores the RPMs.
- t190v3e.sh: as t190v3d.sh, plus agent_restart waits for the agent's "somebody connected" journal line after the restart, and each qubes-guid start is checked to stay up for 3 s and retried up to six times.
