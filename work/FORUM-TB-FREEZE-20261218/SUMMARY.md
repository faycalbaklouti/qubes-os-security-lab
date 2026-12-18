# FORUM-TB-FREEZE-20261218: Tor Browser frozen at start in preloaded Whonix disposables (finder lane)

## Result

Not reproduced. 116 launches of Tor Browser 16.0.4 on a bare-metal Qubes OS 4.3.2 machine with the reporter's versions (77 from preloaded disposables, 39 from normal ones) gave 0 freezes, under every condition the brief listed. With 0 freezes in 77 preloaded launches, a per-launch freeze rate above about 3.9 % is unlikely on this machine (95 % upper bound, rule of three: 3/77). The reporter's "occasionally" may be rarer than that, or depend on something this machine doesn't have.

So there is no trigger, no backtrace of a real freeze, no root cause, no responsible project, no fix and no upstream report. I did not guess one. The report's hypotheses 2 (sdwdate) and 3 (software GL, letterboxing, resize) were tested and produced no freeze; hypothesis 1 (a start-up race in this Tor Browser build) can't be tested without a stack from a frozen browser.

What the lane delivers instead:

1. Measurements with no freeze, on this machine and at these rates, under the reporter's hypothesis 2 (sdwdate's backward clock step around browser start) and the parts of hypothesis 3 I could vary (software GL, letterboxing, screen size, resize), plus pause length, CPU starvation, a late GUI daemon and a late monitor layout. Negative runs don't exclude a rarer interaction.
2. A capture kit that gets the spinning main thread's stacks on the reporter's machine without ptrace (Tor Browser's own profiler, started and saved with SIGUSR1/SIGUSR2 from the normal user), with a privacy filter and a symbolizer for Tor Project's published debug symbols. Validated on a synthetic main-thread spin, where it pointed at the looping line.
3. The gdb route for a debug copy (ptrace allowed at boot, gdb, Tor Project's debug symbols), checked on a healthy browser started from the menu path.
4. A forum reply draft that says what was ruled out and asks the reporter for the capture.

## Environment

| Item | Version |
|---|---|
| Machine | bare-metal Qubes OS 4.3.2, Xen 4.19.6, KSM off, dom0 boot_id e9a577f1-113b-43c8-89f9-a1968ce39ff8 |
| dom0 | qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36, qubes-gui-daemon 4.3.20 |
| Templates | whonix-workstation-18 4.3.0-202611111934, whonix-gateway-18 4.3.0-202611100908, installed for this lane from the community repository (signatures checked, logged in the host's SWAP.log); all work in copies |
| Qube kernel | 6.18.64-1.fc41 (the reporter's) |
| Workstation | qubes-gui-agent and dummyqbs 4.3.21-1+deb13u1, Xorg 21.1.16 (the reporter's) |
| Tor Browser | 16.0.4, Firefox 153.9.0, build ID 20261207140000 (the reporter's), signature checked, placed as tb-updater places it |
| Screen | dom0 1920x1200 (the VGA output has no 1920x1080 mode), 1024x768 for the first batches |
| Network | throwaway Whonix-Gateway; "Tor" batches had a working Tor connection (sdwdate corrects the clock as on a real system), "gateway without Tor" batches had none (sdwdate fails, no step) |

Launch path as the menu: `qvm-run --service --dispvm=<dvm> -- qubes.StartApp+janondisttorbrowser`, with the disposable template's `preload-dispvm-max` set for preloaded batches.

## Detection (mechanical)

`tbf_detect.py` runs as root in each disposable after the window appears and start-up settles (after sdwdate's first step in Tor batches). Frozen means both: the browser's main thread runnable at 30 % CPU or more with no voluntary context switch over 5 s, and no answer to a `_NET_WM_PING` within 5 s. It also resizes the window and counts the colours in the added area. In all 116 healthy runs the ping was answered and the added area had 104 or more colours. Synthetic freeze (Marionette `while (true) {}` in chrome JS): runnable in 21 of 21 samples, 97.3 % CPU, 0 voluntary switches, 0 read or write calls, ping unanswered, added area one flat colour, verdict frozen.

## Rates

| Batch | Condition | Disposable | Network | Pause (s) | Launches | Frozen | sdwdate set the clock back after the browser started |
|---|---|---|---|---|---|---|---|
| A-preload-p60 | baseline, dom0 screen 1024x768 | preloaded | gateway without Tor | 60 | 9 | 0 | - |
| A2-mislabeled-actually-1024x768 | baseline, dom0 screen 1024x768 | preloaded | gateway without Tor | 60 | 1 | 0 | - |
| A3-preload-p60-1200 | baseline, dom0 screen 1920x1200 | preloaded | gateway without Tor | 60 | 10 | 0 | - |
| N1-net-preload-p60-1200 | baseline with Tor | preloaded | Tor | 60 | 4 | 0 | none |
| E2back-1 | clock set back 120 s, 1 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E2back-2 | clock set back 120 s, 2 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E2back-3 | clock set back 120 s, 3 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E2back-5 | clock set back 120 s, 5 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E2back-8 | clock set back 120 s, 8 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E2back-12 | clock set back 120 s, 12 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| L1dbg-net-p720 | long pause (12-14 min), debug template | preloaded | Tor | 728-828 | 4 | 0 | 4 of 4 (15.4-171.6 s back, 1.2-2.1 s after start) |
| M2-net-nomm | monitor layout without physical size (Qubes default here) | preloaded | Tor | 30 | 4 | 0 | 4 of 4 (61.7-138.3 s back, 1.1-6.4 s after start) |
| M7b-onecall-mm | monitor layout with physical size, 0.5 s after unpause | preloaded | gateway without Tor | 30 | 4 | 0 | - |
| E3-cap25-net | CPU capped to 25 % of one core from unpause | preloaded | Tor | 30-112 | 6 | 0 | 3 of 6 (19-170.3 s back, 4.1-49 s after start) |
| E1guid-1 | GUI daemon restarted 1 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E1guid-2 | GUI daemon restarted 2 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E1guid-3 | GUI daemon restarted 3 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E1guid-5 | GUI daemon restarted 5 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E1guid-8 | GUI daemon restarted 8 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| M9b-onecall-0.0 | monitor layout with physical size, 0.0 s after unpause | preloaded | gateway without Tor | 30 | 3 | 0 | - |
| M9b-onecall-1.0 | monitor layout with physical size, 1.0 s after unpause | preloaded | gateway without Tor | 30 | 3 | 0 | - |
| M9b-onecall-2.0 | monitor layout with physical size, 2.0 s after unpause | preloaded | gateway without Tor | 30 | 3 | 0 | - |
| M9b-onecall-3.0 | monitor layout with physical size, 3.0 s after unpause | preloaded | gateway without Tor | 30 | 3 | 0 | - |
| M9b-onecall-5.0 | monitor layout with physical size, 5.0 s after unpause | preloaded | gateway without Tor | 30 | 3 | 0 | - |
| C1-firefox-esr | Firefox ESR 153 instead of Tor Browser | preloaded | Tor | 30-33 | 4 | 0 | 2 of 4 (29.8-61.6 s back, 2-5 s after start) |
| C2-debian-tb | Tor Browser in a Debian 13 disposable (no Whonix) | preloaded | none | 30 | 4 | 0 | - |
| C3-noletterbox | letterboxing off | preloaded | Tor | 30 | 4 | 0 | 3 of 4 (17.3-167.6 s back, 2-3.9 s after start) |
| C4-no-swrender | software rendering off | preloaded | Tor | 30 | 4 | 0 | 1 of 4 (45.6 s back, 3.8 s after start) |
| L2dbg-net-p4500 | long pause (75 min), debug template | preloaded | Tor | 4510-4611 | 4 | 0 | 2 of 4 (45.4-75.8 s back, 1.5-3.6 s after start) |
| E2fwd-0 | clock set forward 120 s, 0 s after launch | normal | gateway without Tor | - | 2 | 0 | - |
| E2fwd-2 | clock set forward 120 s, 2 s after launch | normal | gateway without Tor | - | 2 | 0 | - |
| E2fwd-5 | clock set forward 120 s, 5 s after launch | normal | gateway without Tor | - | 2 | 0 | - |

Totals: 77 preloaded launches, 0 frozen; 39 normal launches, 0 frozen. Not counted: 3 setup-check launches with an early detector, 3 launches of a first clock-step version that stepped before the browser started (`logs/superseded/`), and 28 launches of the superseded monitor-layout batches described under side findings (`logs/superseded-empty-layout/`). All of these were responsive too.

## Trigger search

- **Pause length:** 30 s, 60 s, 12 to 14 min, 75 min. No freeze. The clock jump at unpause made systemd kill privleapd by its watchdog in 2 of 77 preloaded launches (QubesOS/qubes-issues#11264); the browser started normally in those too.
- **sdwdate:** in preloaded Tor batches, sdwdate stepped the clock back after the browser had started in 19 of 34 launches (15 to 172 s back, 1 to 49 s after start). Manual 120 s steps back (1 to 12 s after launch) and forward (0 to 5 s) in normal disposables: 24 launches. No freeze. sdwdate off (gateway without Tor, so no step): all the other batches, no freeze.
- **Rendering and window:** software rendering off, letterboxing off, 1024x768 and 1920x1200 screens, resize checks on every launch. No freeze.
- **Other browser and base:** Firefox ESR 153 in the Whonix disposable; Tor Browser in a Debian 13 disposable without Whonix. No freeze.
- **Extra conditions:** CPU capped to 25 % of one core from unpause (window took up to a minute but worked); GUI daemon restarted 1 to 8 s after launch; a monitor layout with physical size sent 0 to 5 s after unpause. No freeze.

## Backtrace

No real freeze happened, so there is no spinning loop to sample. Both capture routes were made ready and checked:

- Debug template copy only: `kernel.yama.ptrace_scope=1` from `/etc/sysctl.d/99-tbf-debug-ptrace.conf` (Whonix's security-misc sets 3 at boot; a later sysctl.d file overrides it), gdb 16.3, Debian dbgsym packages for GLib, GTK and the X libraries, and Tor Project's `tor-browser-debug-symbols-linux-x86_64-16.0.4.tar.xz` (build IDs match). gdb attached as root to Tor Browser started from the menu path in a disposable of that copy and printed a symbolized main-thread stack: idle in `poll` via `PollWrapper` (`widget/gtk/nsAppShell.cpp:89`) under `g_main_context_iteration` and `nsAppShell::ProcessNextNativeEvent` (`capture-kit-validation/gdb-healthy-main-thread.txt`). A first attempt picked the wrong disposable (my lookup matched a preload of another test) and was stopped; the logged run is the second one.
- No ptrace: the capture kit above. On the synthetic spin, 8,531 of 9,455 main-thread samples were at `[System Principal]:1:10` under `js::Interpret`; on a healthy browser, 8,650 of 8,790 samples were idle in `PollWrapper` under `nsAppShell::ProcessNextNativeEvent`.

One note for whoever analyses the reporter's data: `/proc/<pid>/io` counts only read- and write-type system calls, so "almost no syscalls" from that file does not rule out a loop of `poll`, `futex` or `sched_yield` calls. The kit's stacks, and the user and system CPU times of each thread, settle that. Context-switch counts alone don't, since a call that returns at once causes no switch (the round-2 council reader pointed this out).

## Root cause and responsible project

Unknown. The evidence here does not point at any project. The freeze is not caused, on this machine, by any single factor the report suggested.

## Fix

None, since there is nothing proven to fix. The obvious workaround, turning preloading off for that disposable template (`qvm-features whonix-workstation-18-dvm preload-dispvm-max 0`, or `qvm-features dom0 preload-dispvm-max 0` when it is the default disposable template and preloading was set globally, because the dom0 value wins in `get_feat_preload_max`), avoids the only case the reporter has seen, but was not proven here: the before rate is 0.

No upstream report was drafted (`drafts/upstream-report.md` does not exist on purpose): without a reproducer or a stack there is no responsible project to report to, and a report without either would not meet the claim bar.

## Side findings (tracker notes only, nothing to submit)

- **Empty monitor layout turns the qube's screen off.** `qubes-set-monitor-layout` (gui-agent) turns every output off when it reads no lines, leaving a 64x64 screen with no monitor; Tor Browser then opens a 510x130 window with no content area (still responsive). I triggered it only with my own call that lacked `--pass-io`. In qvm-start-daemon 4.3.36, `send_monitor_layout_all()` passes its list to `send_monitor_layout()`, whose empty-layout check applies only when no layout is passed, so a dom0 with no connected output would send that empty input to every running qube. Code reading only, not triggered from dom0.
- **tb-updater 48.5-1 in disposables:** `tb-updater-dispvm.service` fails when `/var/cache/tb-binary/.cache/tb` is missing, which aborts preloading at `qubes.WaitForRunningSystem`. A normal tb-updater run creates the folder; upstream tb-updater commit 11f6c91 already guards the remount.
- **Watchdogs at unpause:** privleapd was killed by its 10 s watchdog at unpause in only 2 of 77 preloaded launches here, and a separate check with one preload paused 200 s logged no watchdog kill at all (`logs/watchdog-after-pause-200s.txt`), so the kill in QubesOS/qubes-issues#11264 is a race at unpause, not a certainty. journald, udevd and networkd have 3 min watchdogs; none of them was seen killed.
- **bootclockrandomization** moved the clock forward in 14 of 15 runs where I read it. Not examined further.

## Not tested

- The exact 1920x1080 screen (this machine's VGA output rejects it; 1920x1200 used).
- A monitor with physical size reported through dom0 (emulated with an extra `qubes.SetMonitorLayout` call).
- Other hardware, laptops with power management, a dom0 with many busy qubes, multiple monitors.
- Whonix packages newer than the 11 November template build; the reporter's exact Whonix package set is unknown.
- The reporter's own disposable template state (for example a Tor Browser profile that already existed in the disposable template's home).

## For the verifier lane

- Inputs on the lab host, lane dir `dl/`: both Whonix 18 template RPMs, Tor Browser 16.0.4 and its debug-symbol tarball with signatures (`dbgsym/` has the gdb-indexed copy). They can be deleted once the verifier is done.
- Scripts: `proof-for-publish/.../scripts/` (runner, detector, table) and `scripts/setup/` (template copies, Tor Browser install, debug copy). Paths there use role names; `work/scripts/` has the unsanitized originals.
- Expected result on the same kind of machine: 0 frozen. The most useful differences to try are the ones I couldn't: a 1920x1080 screen (a host whose output offers that mode), other hardware (the AMD host), a dom0 with more qubes running, and newer Whonix packages.
- Trap I hit: never `qvm-run` a preloaded disposable by name. That unpauses it and marks it used, and qubesd refills the preload (my gdbshot first attempt did that to another test's preload).

## Duplicate check

Repeated on 18 Dec: QubesOS/qubes-issues, Whonix's GitHub, Tor Browser's GitLab and the web. Only the reporter's two forum topics match. Details in `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/dup-check.log`.

## Files (lane dir on the lab host)

- `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/`: README.md, all logs, scripts, the capture kit and its validation, dup-check.log. Lab names replaced by role names; no IPs or host names.
- `drafts/forum-reply.md`: reply for the Whonix forum topic (not posted).
- `drafts/PLAN.md` and `drafts/forum-facts.md`: the plan and fact sheet the reply was written from.
- `notes/NOTES.md`: lane notes. `work/scripts/`: the unsanitized scripts.

The reply draft keeps one token, `PROOF_URL`: replace it with the proof page link once the user publishes the proof folder.

Nothing was posted, pushed, mailed or queued. Publishing the proof folder is for the user to decide.

## Style check

- Proof README (`style-check --kind issue`): 0 failures, 4 warnings. The remaining warnings are W11 identifier density on lines that name the files, commands and role names a reader has to type or look up (the kit's privacy filter, the gdb command, the file list, the role-name list); I kept the names because replacing them with words would make the steps unusable.
- Forum reply (`style-check --kind comment`): 0 failures, 0 warnings (two INFO notes on heavy subjects). Council: round 1 on the plan (GPT 6.3 Astra, 3 blocking points, all accepted), rounds 2 and 3 on the text (GPT 6.3 Astra, clean both times; the round-2 reader found the wrong context-switch claim, which I fixed everywhere). The round-3 cut text is the final draft. Records: `COUNCIL/FORUM-TB-FREEZE-20261218-forum-reply/round-{1,2,3}/` on the lab host, with RESPONSES.md in each round.

## Models

All steps ran on Claude Opus 5.5 (`anthropic/claude-opus-5-5`; 2379 transcript lines with assistant messages name it, no other model). That covers the reproduction runs and scripts, the detector and capture kit, the analysis, the proof README and SUMMARY. The forum reply draft was written by `prose_writer.py`, which ran on Claude Opus 5.5 (its MODEL.txt: `claude-opus-5-5`), then edited by me in three places after the style check; GPT 6.3 Astra critiqued the plan (council round 1) and the text (round 2).

| Step | Model |
|---|---|
| Reproduction setup, batches, detection, trigger search | Claude Opus 5.5 |
| Capture kit, synthetic-spin validation, gdb route | Claude Opus 5.5 |
| Code reading (qubes-core-admin, gui-agent, gui-daemon, tb-updater) | Claude Opus 5.5 |
| Proof README, SUMMARY | Claude Opus 5.5 |
| Forum reply draft | Claude Opus 5.5 (prose_writer.py), small edits by Claude Opus 5.5 |
| Critique of the reply plan and text (council) | GPT 6.3 Astra |
| Fix code | none written (no root cause) |

## Cleanup

- Test machine: every lane qube removed (0 left, 0 volumes), both Whonix 18 templates removed with `qvm-template remove`, policy file `/etc/qubes/policy.d/29-e2e-forum-tb-freeze.policy` removed, SOCKS helper stopped, dom0 screen back at 1024x768, `rpm -V qubes-core-dom0 qubes-gui-daemon qubes-core-admin-client qubes-core-admin-addon-whonix` shows only `.M....... /var/run/qubes` as before the lane, run folder removed. START, END and NOTE lines are in the host's SWAP.log. Other lanes' qubes were not touched.
- Lane host scratch (downloads, Debian package mirrors, debug files, synced copies, build folders) deleted at the end; the transcript and lane files stay.
- Lab host lane dir: `dl/` (template RPMs, Tor Browser and symbol tarballs with signatures) and `dbgsym/` (gdb-indexed symbols) are kept for the verifier lane, about 4 GB; delete them when it is done.
