# Audit notes: Tor Browser frozen at start in preloaded Whonix disposables, 18 December 2026

A Qubes-Whonix user reported that Tor Browser 16.0.4 sometimes starts frozen in a preloaded Whonix-Workstation disposable. In 116 browser starts on a bare-metal Qubes OS 4.3.2 machine with the reporter's versions, and 20 more on a second machine, no browser froze. The cause and the responsible project remain unknown, so nothing went upstream.

Instead, the audit publishes the test record and a capture kit that can get the missing stack on the reporter's machine. Three small side issues stay here as tracker notes. None of this is a security issue: the freeze stays inside one disposable, and the side issues are reliability bugs.

## Findings

| Finding or claim | Verdict | Tag | Where it went | Record |
|---|---|---|---|---|
| Tor Browser sometimes starts frozen in a preloaded Whonix disposable: the window ignores input and never repaints, and its main thread spins | not reproduced: 0 frozen in 116 starts on one machine and in 20 on another | none | this page; no upstream report, since no project is shown responsible | [proof][p], [second machine][amd] |
| Hypothesis 1 of the report: a start-up race in this Tor Browser build | not tested: it needs a stack from a frozen browser | none | the capture kit can get that stack | [kit][p-kit] |
| Hypothesis 2: sdwdate sets the clock back just before the browser starts | tested only with steps after the start, without reproducing: a backward step came after the start in 17 of 30 preloaded Tor Browser starts with Tor, and 24 normal starts got a manual step soon after the launch | none | this page | [results][p-results] |
| Hypothesis 3: software rendering or letterboxing against the resize of the window manager | tested without reproducing: each setting off in 4 starts, two screen sizes, a resize in every start | none | this page | [results][p-results] |
| An empty monitor layout turns every screen output of a qube off | seen in qubes after a test call that sent no layout; the dom0 path that could send one is code reading only | `bug:low` | [tracker note][n-layout] | [proof][p-side] |
| tb-updater 48.5-1 fails in disposables when one cache folder is missing, and preloading aborts | seen while setting up the lab | `bug:low` | [tracker note][n-tbu]; nothing to send, it is fixed upstream | [proof][p-side] |
| systemd kills privleapd by its watchdog at unpause | seen in 2 of 53 preloaded Whonix starts on one machine and 5 of 20 on the other | not ours | [tracker note][n-privleap]; already tracked in [QubesOS/qubes-issues#11264][i11264] | [proof][p-results], [second machine][amd] |

Both `bug:low` tags are proposals. Neither note goes upstream, so neither had a separate priority review.

## What was reported

On 10 December the reporter wrote in the [Whonix forum][wf] that their Tor Browser window "has started frozen occasionally in preloaded disposables", for up to three months. They have to power off the disposable and open another. On 18 December they asked for help in the [Qubes forum thread][qf] of this audit.

The reporter also posted a report by their AI agent. The frozen window ignores all input and doesn't repaint after a resize. The main thread of the browser runs at about 60 % CPU from the start, with almost no system calls counted in `/proc/<pid>/io`. Whonix blocks ptrace, so the agent got no stack. A Whonix developer asked for the root cause and VM settings that simplify debugging.

## What was tested

The first machine ran the reporter's Tor Browser build, qube kernel, GUI agent and Xorg, on the Whonix 18 templates of November 2026 ([test machine][p-machine]). The 77 preloaded starts used the same service call as the app menu. The 39 normal starts booted the disposable first and then called the same service, so that a clock step or a GUI daemon restart could come at a set time.

An automated detector in each disposable [judged every start][p-judged]. It calls a start frozen when two things hold. The window doesn't answer a `_NET_WM_PING` within 5 s, and the main thread uses 30 % CPU or more with at most 2 voluntary context switches in those 5 s. The detector looked once per start: 12 to 60 s after the browser started, in the 96 starts that logged that time.

| Machine | Browser | Disposable | Base | Starts | With working Tor | Frozen |
|---|---|---|---|---|---|---|
| first | Tor Browser 16.0.4 | preloaded | Whonix-Workstation 18 | 69 | 30 | 0 |
| first | Tor Browser 16.0.4 | preloaded | Debian 13 | 4 | 0 | 0 |
| first | Firefox ESR 153 | preloaded | Whonix-Workstation 18 | 4 | 4 | 0 |
| first | Tor Browser 16.0.4 | normal | Whonix-Workstation 18 | 39 | 0 | 0 |
| second, AMD Zen 5 | Tor Browser 16.0.4 | preloaded | Whonix-Workstation 18 | 20 | 0 | 0 |

With no freeze in 69 preloaded Tor Browser starts in Whonix, a freeze rate above about 4.3 % per start is unlikely on the first machine (95 % upper bound, 3 in 69). For the 30 of them with working Tor, the bound is 10 %. The freeze may be rarer than that, or need something these machines don't have.

| Suspected trigger | What was tried | Starts | Frozen |
|---|---|---|---|
| sdwdate setting the clock back | with Tor, sdwdate set the clock back by 15 to 172 s, 1 to 49 s after the browser started, in 17 of 30 Tor Browser starts and 2 of 4 Firefox ESR starts; manual 120 s steps back and forward, 0 to 12 s after the launch, in normal disposables | 34 with Tor, 24 manual | 0 |
| Rendering and the window | software rendering off, letterboxing off, dom0 screens of 1024x768 and 1920x1200, a resize in every start | 8 with a setting off | 0 |
| Pause length | preloads paused 30 s, 1 min, 12 to 14 min and 75 min | 77 | 0 |
| A slow CPU | disposable capped to 25 % of one core from unpause; the cap keeps the CPU test from firing, but all 6 answered the ping | 6 | 0 |
| A late GUI daemon | GUI daemon restarted 1 to 8 s after the launch | 15 | 0 |
| A late monitor layout | layout with physical size sent 0 to 5 s after unpause | 19 | 0 |
| Another browser or base | Firefox ESR 153 in Whonix, Tor Browser in Debian 13 | 8 | 0 |

The table script generates [`rates.md`][rates] from the logs, one row per batch.

The reporter has seen the freeze only in preloaded disposables. Turning preloading off for that disposable template should avoid it, at the cost of slower starts. In dom0, run `qvm-features whonix-workstation-18-dvm preload-dispvm-max 0`. If it is the default disposable template and preloading is on in the global settings, the global value [wins][ca-preload], so run `qvm-features dom0 preload-dispvm-max 0` instead. The workaround remains unverified because no freeze occurred.

## What the second check corrected

A second model family confirmed zero freezes in the 116 logged starts and ran 20 more on the second machine. Its two verdicts, in the [mirror of the working data][work], asked for corrections and then confirmed them in the published records. This page and the proof folders use the corrected counts.

| The first record said | The logs show |
|---|---|
| 116 Tor Browser starts, 77 of them preloaded | 112 Tor Browser starts and 4 Firefox ESR starts; 4 of the 73 preloaded Tor Browser starts ran in Debian 13, so 69 ran in Whonix |
| a freeze rate below about 3.9 % (3 in 77) | below about 4.3 % (3 in 69), and 10 % for the 30 starts with working Tor |
| sdwdate set the clock back in 19 of 34 preloaded starts | in 17 of 30 Tor Browser starts and in 2 of 4 Firefox ESR starts |
| privleapd was killed in 2 of 77 preloaded starts | in 2 of 53: the first 20 preloaded starts ran a detector without that check, and Debian has no privleapd |
| every start used the call of the app menu | the 77 preloaded starts did, and the 39 normal ones booted first |
| frozen means runnable at 30 % CPU or more, with no voluntary context switch | an unanswered ping, 30 % CPU or more and at most 2 voluntary switches; the thread state is recorded but not tested |
| all three setup checks were responsive | two were; in the third the detector failed 0.8 s after the launch, without a verdict |
| the kit turns page URLs into `<url>` | that filter let uppercase URLs, paths, page titles and host names through, and an interrupted run could leave the raw profile; the published kit is the rewrite described below |
| a table script for the published logs | it showed 8 batches as without network, because its test for Debian also matched the debug batches; the fixed script prints `rates.md` exactly |

## The capture kit

[`tb-freeze-capture.sh`][p-kit] can capture the spinning main thread's stack during a real freeze in about 35 seconds without ptrace or root. The script sends SIGUSR1 to start the built-in profiler of Tor Browser and SIGUSR2 ten seconds later to save the profile. Gecko handles both on a background thread, so this works while the main thread is stuck.

`~/tb-freeze-report.txt` lists the versions and the five most common stacks of the main thread. For the 5 seconds before profiling, it records the state and context switches of the main thread and the CPU times of the five busiest threads. The kit replaces all frame names with `<redacted>` except:

- native code, as library name and offset, when the library comes from a system library folder or from the folder of the browser,
- JavaScript, as file name and position only, when the file is in the `omni.ja` archives of Tor Browser or is engine code such as `[System Principal]`,
- 22 static Gecko labels seen in Tor Browser 16.0.4, such as `PollWrapper`.

Thread names stay only if they are on a list of 55 seen in this build. So the report holds no URLs, paths, page titles, host names or addresses. It still names the libraries of the browser and their build IDs, so the reporter should read it before posting it. The script deletes the raw profile even on failure or interruption because it can contain open tabs' URLs. Gecko writes the file a second time if the main thread still runs, so the script deletes new copies for 20 seconds. A browser that recovers later can still write one after that, so the reporter should power the disposable off afterwards.

The kit ran live in fresh Whonix-Workstation 18 disposables, with the ptrace restriction in place ([kit checks][p-kitcheck]). On a healthy browser, the main thread was idle in `PollWrapper` in 9,214 of 9,222 samples. On a main thread made to spin, 8,962 of 9,491 samples pointed at the looping line. All 24 offline checks passed: 23 used a stand-in browser to test cases including private frame names and Ctrl+C, and one checked the symbolizer. For a debug copy of the template, the proof page also has a [gdb route][p-gdb].

## Tracker notes

### An empty monitor layout turns the screen of a qube off

When `qubes.SetMonitorLayout` gets no input, `qubes-set-monitor-layout` in the qube turns every output [off][ga-off]. That leaves a 64x64 screen without a monitor. Tor Browser then opened a 510x130 window without a content area in 26 of 28 starts, though it stayed responsive. An extra test call sent an empty layout. The table leaves those starts out ([side observations][p-side]).

The code suggests dom0 could also send an empty layout. In qvm-start-daemon 4.3.36, `send_monitor_layout()` returns early on an empty layout only when it reads the layout itself ([lines 571 to 574][cac-guard]). `send_monitor_layout_all()` passes its own list ([lines 604 to 618][cac-all]). So if xrandr in dom0 lists no active output, a layout update would probably send the empty input to every running qube. The same code is on `main` as of 17 December. The test didn't trigger this from dom0.

### tb-updater 48.5-1 in disposables

`tb-updater-dispvm.service` fails and preloading aborts when the template lacks `/var/cache/tb-binary/.cache/tb`. The service remounts the matching folder in the disposable even when it isn't a mount point ([lines 114 to 116][tbu-bug]). A normal tb-updater run creates the folder, so this hit only the Tor Browser that the lab put in place by hand. Upstream commit [11f6c91][tbu-fix], first in tb-updater 48.6-1, skips that remount.

### privleapd at unpause

At unpause the clock of the qube jumps by the pause length, and systemd killed privleapd by its 10-second watchdog in some starts. The watchdog killed it in 2 of 53 preloaded Whonix starts on the first machine and 5 of 20 on the second, all five after 30 s pauses. A preload paused 200 s logged no kill ([log][wd200]). So it doesn't happen at every unpause, which points to a race. Tor Browser started normally in all of them. [QubesOS/qubes-issues#11264][i11264] already tracks this kill.

## Checked and found clean

| Check | How | Result | Record |
|---|---|---|---|
| The detector on a frozen main thread | Marionette ran `while (true) {}` in the chrome context of the browser | frozen: runnable in 21 of 21 samples at 99.7 % CPU, 0 voluntary switches, ping unanswered | [proof][p-judged] |
| The capture kit on a real browser | healthy and spinning browsers, live, ptrace restriction in place | both runs exit 0, the raw profile is gone, the spin points at the looping line | [proof][p-kitcheck] |
| What the kit lets into its report | a stand-in browser with every kind of private frame name found in review | none of it reached the report | [proof][p-kitcheck] |
| Existing reports of this freeze | qubes-issues, Whonix on GitHub, Tor Browser on GitLab, Mozilla Bugzilla and both forums, twice on 18 December | none besides the two posts of the reporter | [search log][dup] |

## Not tested

- A backward clock step just before the browser starts, the timing the report names: every backward step in the counted runs came after the launch.
- The reporter's 1920x1080 mode: neither machine supports it. Tests used 1920x1200 and 1024x768.
- A monitor that reports its physical size through dom0. An extra `qubes.SetMonitorLayout` call stood in for it.
- Laptops with power management, a dom0 with many busy qubes, and more than one monitor.
- Whonix packages newer than the template build of 11 November, and the reporter's own disposable template, which may already hold a Tor Browser profile.
- A freeze that begins after the single check of each start.
- The capture kit on a real freeze. Longer runs may show `<redacted>` for thread names absent from freshly started browsers.
- The 3-minute watchdogs of journald, udevd and networkd after long pauses. Only one check looked at them, after a 200 s pause.
- The workaround.

## What was audited, and how

| Component | Version | How |
|---|---|---|
| Tor Browser | 16.0.4, Firefox 153.9.0, build ID 20261207140000 | live on both machines; Gecko profiler source for the kit design |
| Whonix templates | whonix-workstation-18 4.3.0-202611111934, whonix-gateway-18 4.3.0-202611100908 | live on both machines |
| In the workstation | qube kernel 6.18.64-1 (6.18.66-2 on the second machine), qubes-gui-agent 4.3.21, Xorg 21.1.16, tb-updater 48.5-1 | live |
| dom0 | Qubes OS 4.3.2, Xen 4.19.6, qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36 | live; source of qvm-start-daemon and of the preload setting at these versions |
| qubes-gui-agent-linux | 4.3.21 | source of the monitor layout script |
| tb-updater | 48.5-1, and the fix in commit 11f6c91 | live in the lab setup; source |

Both machines ran Qubes OS 4.3.2 on bare metal with KSM off, so memory merging didn't change start-up timing.

[p]: ../../proofs/whonix__tor-browser__preloaded-disposable-freeze/README.md
[p-machine]: ../../proofs/whonix__tor-browser__preloaded-disposable-freeze/README.md#the-test-machine
[p-judged]: ../../proofs/whonix__tor-browser__preloaded-disposable-freeze/README.md#how-a-start-is-judged
[p-results]: ../../proofs/whonix__tor-browser__preloaded-disposable-freeze/README.md#results
[p-kit]: ../../proofs/whonix__tor-browser__preloaded-disposable-freeze/README.md#capturing-the-freeze-where-it-happens
[p-kitcheck]: ../../proofs/whonix__tor-browser__preloaded-disposable-freeze/README.md#how-the-kit-was-checked
[p-gdb]: ../../proofs/whonix__tor-browser__preloaded-disposable-freeze/README.md#the-gdb-route-in-a-debug-copy-only
[p-side]: ../../proofs/whonix__tor-browser__preloaded-disposable-freeze/README.md#side-observations-not-this-bug
[rates]: ../../proofs/whonix__tor-browser__preloaded-disposable-freeze/rates.md
[dup]: ../../proofs/whonix__tor-browser__preloaded-disposable-freeze/dup-check.log
[wd200]: ../../proofs/whonix__tor-browser__preloaded-disposable-freeze/logs/watchdog-after-pause-200s.txt
[amd]: ../../proofs/whonix__tor-browser__preloaded-disposable-freeze-amd-zen5/README.md
[work]: ../../work/README.md
[n-layout]: #an-empty-monitor-layout-turns-the-screen-of-a-qube-off
[n-tbu]: #tb-updater-485-1-in-disposables
[n-privleap]: #privleapd-at-unpause
[wf]: https://forums.whonix.org/t/tor-browser-frozen-in-preloaded-disposable/23768
[qf]: https://forum.qubes-os.org/t/44428/189
[i11264]: https://github.com/QubesOS/qubes-issues/issues/11264
[ca-preload]: https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/mix/dvmtemplate.py#L607-L623
[cac-guard]: https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/qubesadmin/tools/qvm_start_daemon.py#L571-L574
[cac-all]: https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/qubesadmin/tools/qvm_start_daemon.py#L604-L618
[ga-off]: https://github.com/QubesOS/qubes-gui-agent-linux/blob/a7528d157abea4fef71dacf64bb1981e24ef1a1d/appvm-scripts/usrbin/qubes-set-monitor-layout#L39-L41
[tbu-bug]: https://github.com/Kicksecure/tb-updater/blob/386ce0070b19e7e1fd19f415bacdfb41adb6fffc/usr/libexec/tb-updater/dispvm#L114-L116
[tbu-fix]: https://github.com/Kicksecure/tb-updater/commit/11f6c9132e0d034593304b78b5d6d281d9f27cf5

Written with AI assistance: Claude Opus 5.5 ran the tests, wrote the scripts, the capture kit and this page, and recounted its numbers from the logs, Gemini 4 Neon checked the records, repeated the test on the second machine and reviewed the final kit, GPT 6.3 Astra reviewed the earlier kit versions and this page, and no person re-ran the tests.
