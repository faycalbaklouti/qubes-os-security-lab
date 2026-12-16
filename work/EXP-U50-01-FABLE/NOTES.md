# EXP-U50-01-FABLE lane notes

Earlier run (attempt 1, 2026-12-14 16:24-18:45 UTC): its notes are in earlier-drafts-opus/NOTES-attempt1.md. From its message 31 on it ran on anthropic/claude-opus-5-5 (refusal fallback), so its plan, patch, commit message and fact list are facts to use, not text or code to keep.

## Attempt 2 (this session, configured anthropic/claude-fable-5-2)
skills loaded: qubes-submission-council, qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-maintainer-review 2026-12-14T19:07:37Z
guide read: qubes-gui-daemon (references/repos/qubes-gui-daemon.md, families/gui.md), qubes-core-qrexec (references/repos/qubes-core-qrexec.md) 2026-12-14T19:07:37Z
rules read: /srv/lanes/rules/{BRIEF,EXP-RULES,PROOF-RULES,CLARITY-RULES,ISSUE-FIX-RULES,KIT-RULES,REVIEW-RULES}.md 2026-12-14T19:07:37Z
host check: aws2 (hostname qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636)

### Resume state check (19:00-19:02 UTC)
- Bare-metal test host (boot_id 3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d, KSM off): stock qubes-gui-daemon-4.3.20-1.fc41 installed, rpm -V clean, no lock held. The two throwaway qubes (Halted) and the policy file 29-e2e-popup-check.policy of attempt 1 are still there; they are removed at the end of this run.
- Defect left by attempt 1, fixed: its capture test set xfwm4 use_compositing to false at 18:23 UTC and its restore failed (the saved value was empty because the command substitution ran on the lane host). The value before was true. Set back to true at 19:02 UTC under LOCK.display and noted in the host's SWAP.log.
- Council: round 1 (plan) incomplete, 0 valid critiques; round 2 (plan by Opus, prototype attached) got two critiques (gemini-4-neon, gpt-6.3-astra) and no SUMMARY.md. Both are read as facts; this run writes its own plan and starts at round 3.

### Investigation (19:05-19:45 UTC)
- Duplicates: none. Checked tracker docs/submissions.md (f54a159d), JUDGE-QUEUE items/claimed/done/held, RESUBMIT-20261214/ACTIONS.md, GITHUB-SNAPSHOT INDEX (taken 18:11:55Z) and GitHub search (3 anonymous search calls at 19:47 UTC: qubes-gui-daemon PRs, qubes-core-qrexec PRs, qubes-issues titles). Related, not duplicates: QubesOS/qubes-issues#6768 (target thread), #7085, #4705, #6931, #2311; our QubesOS/qubes-gui-daemon#201 (open, no review, head deb2196a) and #193. The core API was rate-limited (403), so the list of open gui-daemon PRs and the #6768 timeline were not read through the API; #6768's page shows no linked PR.
- Upstream heads by git ls-remote at 19:20 UTC: qubes-gui-daemon main 4d8c2519, refs/pull/201/head deb2196a, refs/pull/193/head 63761e0a.
- Stacked PRs are accepted practice: qubes-core-qrexec#204 on #203 (git merge-base --is-ancestor on the PR heads; merged 006eece and 6fd3696).
- New facts against the earlier plan: (1) handle_message() reads message bodies with a blocking read_data(), so a qube can stop its own qubes-guid from handling X events; (2) a cached window goes stale, so the state is read from the X server at each popup map; (3) xfwm4 4.18 restacks all its frames as one block below its four edge windows (stacking.c clientApplyStackList), so a popup placed below a frame ends up below every managed window at the next raise or lower: popups that were moved must be raised again; (4) the earlier run's screenshots show a stale screen: the display was in DPMS off, and xfwm4 then repaints about once a second or not at all (capdiag.log): captures need the screen saver off and "xset dpms force on".

### Design decisions before the council answers
- Option G (qubes-gui-daemon, on #201), see PLAN.md. Read state at each popup map, no cache. Per-window flag is_kept_below so that moved popups come back on top.
- Not reused on purpose: qubes_get_all_atom_properties() retries while bytes_after is set, which never ends for a property of another type; fine for properties the window manager writes on our own windows, not for any dom0 client's window. The new lookup reads at most 64 atoms once.
- VM windows are excluded by _QUBES_VMNAME (not only our own by list_lookup), so the change stays within dom0 windows (C3.3).

### Hosts
- Bare-metal runs: boot_id 3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d, KSM off. Exploratory run queued 20:10:26Z, got the locks 20:20:59Z (another lane had qubesd down 20:02:31-20:11:22 UTC; my first start at 20:07 failed for that reason and changed nothing).
- Council round 3 (plan) started 19:49 UTC.

### Recovery and evidence limits, 14 Dec 2026

skills loaded: clear-human-communication, qubes-submission-council, qubes-code-quality, qubes-description-quality, qubes-maintainer-review 2026-12-14T21:44:37Z

The exploration ended at 21:05:45 UTC. Its exit status of 0 records cleanup, not a pass for every trial. Evidence: `logs/explore.log` in the host's lane directory, the individual `runs/*/*/qube.log` files and `/root/e2e/SWAP.log`. Boot ID 3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d, KSM off.

- `x1-change` (fix1): five trials failed to start the test program because Gdk 4 was loaded before the request for Gdk 3. The deployed and local test programs differed. The reason for that import order is unresolved. Do not count missing dialogs as protection.
- The one paused-daemon trial used a dom0 intervention and a temporary Filecopy rule with a preselected target. The dialog retained focus, coverage was 100% at the keypress, and the target received the test file. This shows a limit of the prototype when the daemon is paused. It does not show that a qube caused the pause. The seven normal-use checks ran on fix1 only as a set without a valid comparison on #201.
- `x2-change-rootfirst` (fix1rf): two trials recorded no coverage at the keypress. The second load trial produced no dialog. These data do not establish a benefit from changing event order. The fix2 and fix2rf build log lists the same source commits, not a subsequent revision addressing review.
- `x3-pr201`: discard the whole arm. The guest GUI agent exited on a send error at 20:26:38. The restarted daemon had `-f` before `-N`, so the cleanup match missed it. The stock daemon waited on the boot lock. After the stray process exited, `start_gui.py` still waited for SetMonitorLayout until the guest GUI agent restarted.
- The running stock daemon and installed file matched SHA-256 `dbc928611de9af1ab51e73edc26baab748d7fe9e694e9213d744c93c5fdc2d04`. SWAP END at 21:05:42 recorded `qubes-gui-daemon-4.3.20-1.fc41.x86_64` with empty `rpm -V` output. The monitor was on, the screensaver inactive, both qubes halted and both run locks released. Another lane took the package lock at 21:05:52.

Before using this harness again, check the deployed program against the intended copy. Identify the daemon by its running instance rather than argument order. Check the agent, the running daemon and the expected dialog before scoring a trial. The host log does not prove package dependency compatibility.

The round 3 vote remains blocking. Use the comment route only after an authorized writer and a clean review. Do not queue the prototype. Claude Opus 5.5 recovered the hung run. `openai/gpt-6.3-astra` checked the records, wrote these internal notes and initiated separate teardown under the package lock. See SUMMARY.md for the final teardown result.

### Submission record, 14 Dec 2026

skills loaded: clear-human-communication, qubes-code-quality, qubes-description-quality, qubes-maintainer-review, qubes-submission-council 2026-12-14T22:45:52Z

`openai/gpt-6.3-astra` resumed the internal record. The first cleanup watcher expired with exit 124 before taking the lock. At 22:45:03 UTC its two processes were gone. Both halted UUIDs and the policy digest still matched. The replacement waits under the same lock, with the identity checks repeated inside it. No package swap or test rerun is involved.

## Attempt 8 (15 Dec, session on anthropic/claude-opus-5-5)
skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality, qubes-maintainer-review 2026-12-15T11:43:04.889Z
host check: aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636

## Recovery, 15 Dec 2026 (openai/gpt-6.3-astra)

At 14:09 UTC the perf2bm run from 13:02:39 still held LOCK and LOCK.display.
Its log stopped changing at 13:05:18. The shell was waiting on a qvm-run
child. The cause of the guest-side wait is unknown. The local round 4
RESPONSES.md mentions a repeat with a revised checker. The transcript
shows the edit after launch, not a completed repeat. Do not cite a second run.

I checked the boot ID, script and log descriptors, script and policy hashes,
the two qube UUIDs and the exit trap. I sent TERM only to the waiting
run.sh (2876697). The trap ran under the original locks. It saved the
partial data, returned the active screensaver and monitor-off state,
and removed the temporary policy, both test qubes and the scratch directory.
The script exited 143, despite the outer wrapper reporting 0. SWAP.log
records the end at 14:13:21 UTC. The lane processes and both UUIDs were
absent on readback. Another job acquired both locks. No action on perf3bm.

perf2bm boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da; KSM 0.
The run used stock qubes-gui-daemon-4.3.20-1.fc41.x86_64 and
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64. No package swap.
Before and after, rpm -V on those two packages reported exactly:

    .......T.    /etc/qubes-rpc/policy.RegisterArgument

The file timestamp was 12 Dec. I left it alone. The GUI package alone
verified cleanly. The host logs are in /root/e2e/EXP-U50-01-FABLE/r8/:

    4ac6b7d380dbef160365a35cb8c8611635aaf06b2051d4e2b382ac8cc406b323  run.log
    c19a735fde2efd908904b0c4301f7e1eba2a9f6b6a4e3a76080527ce379d9112  locked.log

aws boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725;
perf3bm boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd.

## Attempt 10 (15 Dec from 22:06 UTC, session on anthropic/claude-opus-5-5, direct route)
skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication, qubes-maintainer-review (sections 3-4), qubes-code-quality (sections 0-2) 2026-12-15T22:21:54.339Z
host check: aws2 boot_id $(cat /proc/sys/kernel/random/boot_id)
- Duplicates re-checked 22:10 UTC: tracker docs/submissions.md (tracker HEAD 16daf53b), JUDGE-QUEUE items/claimed/done/held/prejudge, GITHUB-SNAPSHOT (taken 21:43:29Z), RESUBMIT-20261214/ACTIONS.md: nothing for #6768, U50 or U65.
- perf2bm: both locks leaked since 16:23 UTC by RESUBMIT-CODE-core-admin-client-w2a (e541.sh opened fd 9/8 on LOCK/LOCK.display and restarted qvm-start-daemon --all --watch with those fds open; the daemon keeps the locks). Not touched; reported in SUMMARY.md.
- perf3bm: REV-2071-DEEPLOW holds both locks with a 3 h sleep from 22:10 UTC.
- Run 1 (r8, perf2bm, 13:02 UTC) facts: stock 10/10 approved with the file delivered, 8 with 100% coverage at the key and 2 checker crashes (stale pre-frame id); workaround before-1: 0% covered, prompt focused, Enter approved the visible prompt; workaround after-1 (saved by the trap): 0% covered, prompt lost focus to the qube's now-managed popup, Enter did not close it; the harness then waited forever on qvm-run because qvm-copy waits for the open prompt.
- r9 harness = r8 + revised checker (looks the framed prompt up again once active; empty-sample guard) + outcome recorded before any cleanup + only qubes.Filecopy policy lines + bounded wait for the qube command + TERM trap + 1500 s overall timeout. Queued on e2e1-lab3-dom0 at 22:19:40 UTC (behind REV-193-MARMAREK-A2's lock); e2e1 L0 KSM on (ksm/run=1), lab dom0 ksm=0; CAPACITY OK.
- r9 on e2e1-lab3-dom0 (boot_id 33e4926b-c98c-44f0-89a8-6bf69224af8b): locks 22:30:17 after REV-193-MARMAREK-A2 (which had used a qube named untrusted-test too and removed it at 22:30:17; the collision guard covered it). vault-test never connected its qrexec agent (vchan timeout 22:36:29; lab3 had 655 MiB free Xen memory and two busy qubes). No trial ran. TERM to run.sh 161048 at 22:37:16; the trap tore down at 22:39:14-22:39:29: both qubes, the policy file and /var/tmp/e2e-prompt-check removed; SWAP.log END "left on the host: nothing"; rpm -V unchanged (.......T. policy.RegisterArgument, pre-existing). Discarded, not cited.
- run.sh now sets qrexec_timeout 300 on both test qubes and stops when a qube isn't running after qvm-start (sha256 1178fc81...). Rerun on e2e1-lab2-dom0 (2313 MiB free, load 0.13, xfwm4, stock gui-daemon with empty rpm -V): locks 22:38:53.
- r9 rerun 1 on e2e1-lab2-dom0 (boot_id c9003412-a75d-4e74-b4a9-3f31cef0422d, locks 22:38:53): vault-test (fedora-44-xfce) froze in early boot ("systemd[1]: Failed to fork off sandboxing environment for executing generators: Protocol error", "Freezing execution"); qrexec timeout after 300 s; setup stopped by its own check; teardown 22:44:54-22:45:15, END "left on the host: nothing". The second fedora-44-xfce qube failed on both labs; vault-test now uses debian-13-xfce and the qubes start one by one (run.sh 8d7508c5...).
- r9 rerun 2 (locks 22:46:31): both qubes started. Trial stock/before-1 measured a stale "Operation execution" prompt of another job (source e2e-u54-fw, a qube that no longer runs; no target preselected) that was already on screen, plus a qui-clipboard crash dialog; our cleanup closed the stale prompt with Escape. TERM 22:52:20, teardown 22:52:31-22:52:59, END "left on the host: nothing". Discarded.
- 22:54 UTC: dismissed two stale crash dialogs ("Houston, we have a problem...", asyncio LimitOverrunError in the qubesd event reader) of the dom0 widgets qui-updates (pid 6472) and qui-domains (pid 6567, both since 12 Dec) with Escape, logged in SWAP.log; the widget wrappers restarted them. Two widget wrappers also exited at 22:50:13 and 22:50:16 on lab2 (cause not investigated; outside this item).
- run.sh b336e7b9...: close_leftover_prompts also before each trial. Rerun 3 on lab2: locks 22:55:19.
- r9 rerun 3 (locks 22:55:19): both qubes Running, but every qvm-run to untrusted-test hit "qrexec connection timeout" (22:59:31, 22:59:42, 23:00:19) and untrusted-test had no qubes-guid; it stayed at about 448 MiB while vault-test ballooned to 1797 MiB. popup.py never reached the qube; trial stock/before-1 recorded "no dialog". TERM 23:01:56, teardown done 23:02:59, END "left on the host: nothing". Discarded.
- run.sh f15db70b...: memory 1000/maxmem 2000 for untrusted-test, 400/400 for vault-test; wait_ready (qvm-run true within 30 s, up to 20 tries) after each start and after the restart; stop when untrusted-test has no qubes-guid. Rerun 4 on lab2: locks 23:03:48, screen without leftover windows.
- r9 rerun 4 (locks 23:03:48): both qubes answered qrexec; untrusted-test got no qubes-guid, so the guard stopped setup; teardown 23:05:38-23:05:54, END "left on the host: nothing". Cause: lab2's desktop session has no `qvm-start-daemon --all --watch` (only watch-screen-layout-changes since 12 Dec 11:37; old guids of sys-net and sys-firewall still run), probably stopped by another job. Not restarted (shared session state); reported in SUMMARY.md.
- run.sh 9c1a911a...: ensure_guid starts the GUI daemon for untrusted-test only, with `qvm-start-daemon untrusted-test` as the session user, when none runs, and logs that. Rerun 5 on lab2: locks 23:09:51.
- r9 rerun 5 on lab2 (locks 23:09:51-23:18:19, RUN_EXIT=0): the result cited in the comment. Stock 10/10 covered, focused, approved; workaround 0/10 covered, before-mode 5/5 focused and approved in view, after-mode 0/5 focused, nothing approved, prompt closed by the cleanup. Teardown 23:18:01-23:18:18, END "left on the host: nothing". Captures checked: stock after-3, workaround after-2.
- Council round 5 refused at 23:2x UTC: `council.py` (modified 23:19:46 UTC) has MAX_ROUND = 3 and exits 4 for any later round ("Hold the item for the orchestrator with the open points of the last round in SUMMARY.md and STATUS"). Not worked around. If the orchestrator allows another round, the command was:
  cd /srv/lanes && python3 /srv/lanes/council.py --item EXP-U50-01-FABLE --round 5 --kind reply --repo QubesOS/qubes-issues --author anthropic/claude-opus-5-5 --question "<the arbiter question in SUMMARY.md, Council record>" --context aws:/srv/qubes-lab/runs/completion-20261212/EXP-U50-01-FABLE/PLAN.md --context aws:/srv/qubes-lab/runs/completion-20261212/COUNCIL/EXP-U50-01-FABLE/round-4/RESPONSES.md --context aws:/srv/qubes-lab/runs/completion-20261212/EXP-U50-01-FABLE/proof-for-publish/QubesOS__qubes-issues__6768-prompt-under-qube-popup/README.md --context aws:/srv/qubes-lab/runs/completion-20261212/EXP-U50-01-FABLE/ctx-r5/maintainer-statements-r5.md --context aws:/srv/qubes-lab/runs/completion-20261212/EXP-U50-01-FABLE/ctx-r5/run2-trials.txt aws:/srv/qubes-lab/runs/completion-20261212/EXP-U50-01-FABLE/texts/comment.md

## Attempt 11 (15/16 Dec, session on ai-gateway-anthropic/claude-opus-5-5, writer gate found no Fable model at 23:28:19Z)
skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication, qubes-maintainer-review (sections 0, 0b, 3, 4), qubes-code-quality (sections 0, 1) 2026-12-15T23:35:29.431Z
host check: aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636
- Resume check 2026-12-15T23:35:29.431Z: no test qube, no 29-e2e-*.policy, no /var/tmp/e2e-prompt-check and no process of this lane on e2e1-lab2-dom0 (boot_id c9003412-a75d-4e74-b4a9-3f31cef0422d), e2e1-lab3-dom0 (33e4926b-c98c-44f0-89a8-6bf69224af8b), perf2bm (2b9452b8-8c8e-474c-81a2-e988c10e27da) or perf3bm (7824a2b8-eb42-41a8-83e8-a7c58072aefd); lab2 SWAP.log ends with this lane's END "left on the host: nothing" (23:18:19Z). On aws2 only this lane's runner runs; no council run of this item is in flight.
- The orchestrator granted round 5 (aws2 /srv/lanes/council/EXP-U50-01-FABLE/GRANT-ROUND-5, 23:28Z: "one final round for the fixes of the last round; if it blocks, hold the item with its points"). council.py now runs one critic per round from POOL (GPT 6.3 Astra first; Gemini 4 Neon, then Gemini 4 Carbon only if a critic fails).
- Checked before the round: run-2 run.log line 13 has "qubes.InputMouse * sys-usb dom0 ask default_target=dom0" from /etc/qubes/policy.d/50-config-input.policy of the test system; trials.txt exists; the KDE files hold 18 trial lines (10 approved, 5 none, 3 controls). qubes-gui-daemon 4d8c2519 handle_map(): restack_windows() keeps a newly mapped qube popup below a dom0 screen locker only at popup map time, so the comment now says that check runs only when a popup is mapped (instead of "unlike a screen locker, the prompt comes later").
- Disclosure checked against transcripts: attempt 2 messages 39-103 (claude-fable-5-2) first read the blocking read_data() path, then claude-opus-5-5 (143-152); attempt 5's claude-fable-5-1 calls only read files. So the comment credits design analysis to Claude Fable 5.2 and Claude Opus 5.5, and tests to Claude Opus 5.5 and GPT 6.3 Astra (Astra stopped the hung run 1, whose captures the proof README shows).
- Council round 5 (granted, final): GPT 6.3 Astra, 93 s, RESULT blocking with 3 points (stock packages against stock policy in the opening; workaround scope Xfce only; full package versions not on the linked page), choice C. All 3 and the 9 non-blocking points accepted; fixed in texts/comment.md (sha256 69a16617...; the judged text kept as texts/comment.round5.md, 4d93dc24...) and the proof README (c12fa025...); answers in COUNCIL/EXP-U50-01-FABLE/round-5/RESPONSES.md. No round 6 run (the grant allowed one final round). queue-item.json updated and HELD in the lane dir; round-6 command in harness/council-r6.sh, needs GRANT-ROUND-6 on aws2.
