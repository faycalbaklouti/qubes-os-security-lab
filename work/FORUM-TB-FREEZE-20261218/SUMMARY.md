# FORUM-TB-FREEZE-20261218: Tor Browser frozen at start in preloaded Whonix disposables (finder lane)

## Result

Not reproduced. 116 browser starts on a bare-metal Qubes OS 4.3.2 machine with the reporter's versions gave 0 freezes, under every condition the brief listed:

| Starts | Browser | Disposable | Base template | Working Tor |
|---|---|---|---|---|
| 69 | Tor Browser 16.0.4 | preloaded | Whonix-Workstation 18 | 30 of them |
| 4 | Tor Browser 16.0.4 | preloaded | Debian 13 | none |
| 4 | Firefox ESR 153 | preloaded | Whonix-Workstation 18 | all 4 |
| 39 | Tor Browser 16.0.4 | normal | Whonix-Workstation 18 | none |

With 0 freezes in 69 preloaded Tor Browser starts in Whonix, a per-start freeze rate above about 4.3 % is unlikely on this machine (95 % upper bound; rule of three 3/69 = 4.35 %, exact 4.25 %). Counting the 4 Debian starts, 73 starts give 4.1 %. Only 30 of the 69 had working Tor, so for anything that needs sdwdate the bound is 10 % (3/30). The reporter's "occasionally" may be rarer than that, or depend on something this machine doesn't have.

So there is no trigger, no backtrace of a real freeze, no root cause, no responsible project, no fix and no upstream report. I did not guess one. The report's hypotheses 2 (sdwdate) and 3 (software GL, letterboxing, resize) were tested without reproducing the freeze; hypothesis 1 (a start-up race in this Tor Browser build) can't be tested without a stack from a frozen browser.

What the lane delivers instead:

1. Measurements with no freeze, on this machine and at these rates, under the reporter's hypothesis 2 (sdwdate's backward clock step around browser start) and the parts of hypothesis 3 I could vary (software GL, letterboxing, screen size, resize), plus pause length, CPU starvation, a late GUI daemon and a late monitor layout. Negative runs don't exclude a rarer interaction.
2. A capture kit that gets the stacks of the spinning main thread on the reporter's machine without ptrace (Tor Browser's own profiler, started and saved with SIGUSR1 and SIGUSR2 by the normal user). Its report keeps only offsets in system or browser libraries, the file names and positions of JavaScript files that are part of Tor Browser's own `omni.ja` archives, and a fixed list of 22 static Gecko labels. Thread names come only from a list of 55 names seen in this build. Everything else becomes `<redacted>`. It was validated live on a healthy browser and on a synthetic main-thread spin, where it pointed at the looping line, and offline in 24 cases against a stand-in browser. A fourth council round, granted by the orchestrator, found no blocking point, so the kit is ready (see Council).
3. The gdb route for a debug copy (ptrace allowed at boot, gdb, Tor Project's debug symbols), checked on a healthy browser started from the menu path.
4. The final forum reply, for the user to post. It says what was tested without reproducing the freeze, asks the reporter for the capture and links the published proof page.

## Changes after the verifier

The Gemini 4 Neon verifier (FORUM-TB-FREEZE-20261218-ver) confirmed the negative result from the raw logs (116 counted starts, 0 frozen) and with 20 more preloaded starts on the AMD host (0 frozen). Its verdict was "changes": 5 blocking and 6 non-blocking items. Each one, with what changed:

| Item | Change | Evidence |
|---|---|---|
| 1. Counts mixed Tor Browser, Firefox ESR and Debian | Every total now splits browser and base (table above; SUMMARY, proof README, fact sheet, reply). The 95 % bound uses the 69 preloaded Tor Browser starts in Whonix (4.3 %), with 73 (4.1 %) and 30 with Tor (10 %) beside it. sdwdate set the clock back after start in 17 of 30 preloaded Tor Browser starts with Tor and in 2 of 4 Firefox ESR starts. Tor worked only in the preloaded Tor batches (30 Tor Browser, 4 Firefox ESR starts), never in a normal start. | Recounted from the published logs: 77 preloaded = 69 + 4 + 4; 34 with Tor = 30 + 4; ranges 15.4 to 171.6 s back, 1.1 to 49.0 s after start (1.1 to 6.4 s without the CPU cap). |
| 2. Capture kit leaks and cleanup | Rewritten across three council rounds plus the fixes for round 3. Allow-lists: library offsets only for libraries loaded from the system's library folders or the browser's folder; JavaScript as file name and position only, and only for files inside Tor Browser's own `omni.ja` archives or `self-hosted` and `[System Principal]` code (no function names or folders, no position when the name holds `?` or `#`); 22 static labels seen in real profiles of this build; thread names from a list of 55 collected live from this build; hex-only build IDs. The kit defers signals while it signals the browser and reads the clock without a subshell. A cleanup trap keeps a 20 s window, timed from `/proc/uptime`, for Gecko's second write. Deletions and status writes are checked, the profile must be complete, and the report is staged in `$HOME` and moved with `mv -fT` only on success. On any failure the kit exits non-zero without "written:". Vanished threads are skipped, `comm` and zombie state are checked before every signal, and CPU times and context switches come from about 5 s before the profiler. The symbolizer has one name check and one `addr2line` path. The README says exactly what the filter keeps. | Offline harness: 24 of 24 cases pass on the final kit (SHA-256 `1a0f95502d513789e8eda8b46a9d5d347be526e54355945cd108bd59e1e5bcdc`), before round 4 and again after it, with the same results and exit codes; the three cases added for round 3 fail on the round-3 version, as they should. Live on perf2bm in fresh Whonix-Workstation 18 disposables: healthy and synthetic-spin runs of the final kit, details under Backtrace. Council on the kit code: rounds 1 to 3 by GPT 6.3 Astra, all their points fixed; round 4 by Gemini 4 Neon, clean, with 4 non-blocking points kept as follow-ups (see Council). |
| 3. privleapd denominator | 2 of the 53 preloaded Whonix starts whose journal the detector read; the first 20 preloads ran without that check and the 4 Debian ones have no privleapd. | 57 preloaded records have a clock context, 4 of them Debian. |
| 4. `tbf_table.py` on sanitized logs | `"deb" in dvm` matched `ws-dvm-debug-*`; now an explicit `DEBIAN_DVMS` set like `TOR_DVMS`. Totals split by kind, browser and base. | On the published logs the old script printed `Network = none` for L1dbg, E3, M9b-onecall-0.0 and L2dbg; the fixed one reproduces the published table line for line, and `rates.md` is now its full output. |
| 5. Statements | Launch paths, detector predicate, the CPU-capped batch, N1 and the setup checks are described as they are (sections below). | Runner: 77 preloaded records without `t_tb_launch_s`, 39 normal ones with it (qrexec answered after 6.6 to 8.3 s); C1 used `qubes.StartApp+firefox-esr`, C2 `qubes.StartApp+tbf-torbrowser`; detector line `spin = cpu_pct >= 30 and vol_cs_delta <= 2`; `sanity.jsonl` verdict `detect-failed` at 0.8 s. |
| 6. bootclockrandomization | 58 forward and 34 back of the 92 counted starts that recorded it. | Counted from the published logs. |
| 7. Council records | RESPONSES.md of rounds 1 to 3 copied to the lab host (hashes match); round 3 (the cut pass) and round 4 named in the models table; final transcript counts. | `COUNCIL/FORUM-TB-FREEZE-20261218-forum-reply/round-{1,2,3,4}/` |
| 8. "ruled out" | Now "tested without reproducing". | Result section. |
| 9. 3-minute watchdogs | Said to be checked only in the single 200 s pause test. | Side findings. |
| 10. Kit ergonomics | Covered by item 2; the reply asks to delete the script from the disposable template afterwards and to power the disposable off. | Reply draft. |
| 11. NOTES.md and setup scripts | NOTES.md: E2back 18/18, privleapd 2 of 53. The published `kit-test.sh` and `spin-validate.sh` are the scripts of the new live runs and use `capture-kit/tb-freeze-capture.sh`. | notes/NOTES.md, scripts/setup/. |

Two things the live reruns showed, both now handled:

- In a responsive browser Gecko writes the profile twice: the parent process from a background thread, then all processes from the main thread (`profiler_dump_and_stop` in `tools/profiler/core/platform.cpp`). In the final healthy run the file held 17.9 MB and then 45.7 MB within a second of appearing (a raw lab profile of that size held 9 processes). The kit deletes every copy for 20 s after the save signal; the watch logs show the file gone about 3 s (healthy) and 2.5 s (spin) after it appeared and never back.
- While the profiler samples an awake thread, each sample costs that thread a voluntary context switch (+9,481 in 10 s on the spinning thread of the first rerun). So the kit now measures switches and CPU times in 5 s before it starts the profiler. In the final spin run those 5 s show the reporter's pattern: state R, +0 voluntary switches, 5.04 s of user time.

## Verifier round 2 and the final reply

The verifier's second verdict (`VERDICT-R2.md`) was "confirmed": 0 blocking points and 4 non-blocking ones. After the orchestrator published the proof page, the fourth session finished the forum reply:

| Step | Change | Evidence |
|---|---|---|
| Link | The reply's `PROOF_URL` token is now the published proof page, once. | `drafts/forum-reply.md`: 0 tokens, 1 link; the page answered HTTP 200 at 19:13 UTC. |
| Disclosure (VERDICT-R2 point 1) | Written again from the orchestrator's facts. Claude Opus 5.5 ran the tests and wrote the scripts and the reply. Gemini 4 Neon repeated the tests on a second machine and reviewed the records and the first and final versions of the capture kit. GPT 6.3 Astra reviewed the kit versions in between and shortened and reviewed the reply. Nothing was checked by hand. | The verifier's first verdict (14:08 UTC) checked the first kit. The kit council's rounds 1 to 3 (from 14:50 UTC) were GPT 6.3 Astra, and round 4, on the final kit, was Gemini 4 Neon. |
| qrexec wait (VERDICT-R2 point 2) | 6.6 to 8.3 s, in both places in this file. | `t_tb_launch_s` of the 39 normal starts in the published logs: 6.6 to 8.3 s (the maximum in `E1guid-2`), median 7.3 s. |
| Council round 5 | Granted by the orchestrator (`GRANT-ROUND-5`). GPT 6.3 Astra cut pass and reader: clean, 0 open reader points. All 11 cuts were rejected, because each touched text that earlier rounds had reviewed, outside the two granted changes. Three would have dropped a fact: that the 30 Tor starts are part of the 69, the link between the clock step and the second hypothesis, and "only" in the debugger advice. Two made a pronoun or the agent unclear. | `COUNCIL/FORUM-TB-FREEZE-20261218-forum-reply/round-5/RESPONSES.md`. The reply is byte-identical to `round-5/inputs/forum-reply.md` (SHA-256 fc5fb231...). |
| Fact sheet and plan | `drafts/forum-facts.md` carries the link and the disclosure facts instead of the two tokens; `drafts/PLAN.md` records the round-5 decision. | `drafts/` |

VERDICT-R2 point 3 (`scripts/setup/raw-filter.sh` copies a `capture-kit/report.py` that the proof folder doesn't ship) and point 4 (the kit's four follow-ups from council round 4) are open items below. Neither changes a published result.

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
| Network | throwaway Whonix-Gateway; "Tor" batches had a working Tor connection (sdwdate corrects the clock as on a real system), "gateway without Tor" batches had none (sdwdate fails, no step). Only preloaded batches had Tor: N1, L1dbg, L2dbg, M2, E3, C1, C3 and C4, with 30 Tor Browser and 4 Firefox ESR starts. |
| Kit rerun (18 Dec afternoon) | same machine and boot, a fresh copy of whonix-workstation-18 4.3.0-202611111934 with Tor Browser 16.0.4 (same SHA-256 as before) and a disposable template without network; `kernel.yama.ptrace_scope=3` as shipped |

Launch paths. The 77 preloaded starts used the app menu's call, `qvm-run -a --service --dispvm=<dvm> -- qubes.StartApp+janondisttorbrowser`, with the disposable template's `preload-dispvm-max` set; C1 used the desktop ID `firefox-esr` and C2 `tbf-torbrowser`, a menu entry I made for the Tor Browser wrapper in the Debian template. The 39 normal starts used the runner's `--hold` path instead: boot with `qvm-run --dispvm=<dvm> -- sleep 86400`, wait until qrexec answers (6.6 to 8.3 s), then `qvm-run --service --no-autostart <disposable> -- qubes.StartApp+janondisttorbrowser`, so that a clock step or a GUI daemon restart could come at a set time after the browser started.

## Detection (mechanical)

`tbf_detect.py` runs as root once in each disposable after the window appears and start-up settles. It samples the browser's main thread for 5 s, sends a `_NET_WM_PING`, then resizes the window and counts the colours in the added area. The verdict is frozen when the ping gets no answer within 5 s and the main thread used 30 % CPU or more with at most 2 voluntary context switches in the 5 s (`spin = cpu_pct >= 30 and vol_cs_delta <= 2`). It records the thread's state but doesn't test it, and the repaint count isn't part of the verdict; a start whose ping was answered is responsive.

When the check ran: in A, A2 and A3 (20 starts) 20 s after the window appeared; in N1 (4 starts) 20 s after the window without waiting for sdwdate, which had not stepped in 3 of the 4; in the other Tor batches after sdwdate's first step plus 10 s; elsewhere after a fixed settle. Where the browser's start time is recorded (96 starts), the 5 s sample began 12.0 to 59.6 s after it. A freeze that starts later would be missed.

In the batch capped at 25 % CPU (E3) the CPU test could never fire, so a freeze there would have been labelled `no-ping-no-spin`, which the table leaves out; all 6 of its starts answered the ping and repainted. In all 116 counted starts the ping was answered and the added area had 104 or more colours.

Synthetic freeze (Marionette `while (true) {}` in chrome JS), final rerun: runnable in 21 of 21 samples, 99.7 % CPU, 0 voluntary switches, 0 read or write calls, ping unanswered, added area 2 colours and unchanged after 2 s (healthy starts: 104 or more), verdict frozen.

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

Totals, as printed by `tbf_table.py`: preloaded Tor Browser in Whonix 18, 69 launches; preloaded Tor Browser in Debian 13, 4; preloaded Firefox ESR in Whonix 18, 4; normal Tor Browser in Whonix 18, 39; 0 frozen in each. Not counted: 3 setup-check launches with an early detector, of which 2 were responsive and 1 ended `detect-failed` 0.8 s after launch without a verdict; 3 launches of a first clock-step version that stepped before the browser started (`logs/superseded/`, responsive); and 28 launches of the superseded monitor-layout batches described under side findings (`logs/superseded-empty-layout/`, responsive).

## Trigger search

- **Pause length:** 30 s, 60 s, 12 to 14 min, 75 min. No freeze. The clock jump at unpause made systemd kill privleapd by its watchdog in 2 of the 53 preloaded Whonix launches whose journal the detector read (QubesOS/qubes-issues#11264); the browser started normally in those too.
- **sdwdate:** in the preloaded batches with Tor, sdwdate stepped the clock back after the browser had started in 17 of the 30 Tor Browser launches (15.4 to 171.6 s back, 1.1 to 49.0 s after start; 1.1 to 6.4 s outside the CPU-capped batch) and in 2 of the 4 Firefox ESR launches. Manual 120 s steps back (1 to 12 s after the launch call) and forward (0 to 5 s) in normal disposables: 24 launches. No freeze. Without Tor (an offline gateway, so sdwdate never stepped): all other Whonix batches, all 39 normal launches included. No freeze.
- **Rendering and window:** software rendering off, letterboxing off, 1024x768 and 1920x1200 screens, resize checks on every launch. No freeze.
- **Other browser and base:** Firefox ESR 153 in the Whonix disposable; Tor Browser in a Debian 13 disposable without Whonix. No freeze.
- **Extra conditions:** CPU capped to 25 % of one core from unpause (window took up to a minute but worked); GUI daemon restarted 1 to 8 s after launch; a monitor layout with physical size sent 0 to 5 s after unpause. No freeze.

## Backtrace

No real freeze happened, so there is no spinning loop to sample. Both capture routes were made ready and checked:

- Debug template copy only: `kernel.yama.ptrace_scope=1` from `/etc/sysctl.d/99-tbf-debug-ptrace.conf` (Whonix's security-misc sets 3 at boot; a later sysctl.d file overrides it), gdb 16.3, Debian dbgsym packages for GLib, GTK and the X libraries, and Tor Project's `tor-browser-debug-symbols-linux-x86_64-16.0.4.tar.xz` (build IDs match). gdb attached as root to Tor Browser started from the menu path in a disposable of that copy and printed a symbolized main-thread stack: idle in `poll` via `PollWrapper` (`widget/gtk/nsAppShell.cpp:89`) under `g_main_context_iteration` and `nsAppShell::ProcessNextNativeEvent` (`capture-kit-validation/gdb-healthy-main-thread.txt`).
- No ptrace: the capture kit, final version, live on 18 Dec afternoon in fresh Whonix-Workstation 18 disposables:
  - Healthy browser from the menu path: 35.5 s, exit 0; main thread S with +18 voluntary switches in the 5 s before the profiler; 9,214 of 9,222 main-thread samples idle in `PollWrapper`. The profile held 17.9 MB and then 45.7 MB (all processes) within a second of appearing and was gone about 3 s after it appeared. All five thread names were on the list. One frame was redacted: a profiler label that isn't on the fixed list, between `AutoProfilerTextMarker` and `nsObserverService::NotifyObservers` under a UI timer; the native frames around it still show the call.
  - Synthetic spin: 35.7 s, exit 0; main thread R, +0 voluntary and +593 involuntary switches and 5.04 s of user time in the 5 s before the profiler; 8,962 of 9,491 samples at `js:[System Principal]:1:10` under `js::RunScript`, which symbolizes to the interpreter under `xpc::EvalInSandbox` (`js/xpconnect/src/Sandbox.cpp:2252`). The profile was written once (18.7 MB, the main thread couldn't write it again) and was gone about 2.5 s after it appeared. No frame was redacted.
  - Earlier reruns of intermediate kit versions (kept in the lab, not published) gave the same picture; the first one showed the profiler's own voluntary switches and led to the 5 s window. The three harness cases added for round 3 fail on the round-3 version, as they should (`capture-kit-validation/kit-test-on-previous-version.txt`). There, a private folder in a JavaScript path and a non-hex build ID reached the report, a thread with a broken UTF-8 name crashed it, and an interrupt during the clock read sent the save signal twice.
  - The final report code on the raw profile of a healthy lab browser, run in a fresh disposable with the real archives (`capture-kit-validation/raw-profile-filtered.txt`; the raw profile itself stays in the lab): exit 0, 0 frames redacted in the five stacks, and the JavaScript frames come out as `js:SessionStore.sys.mjs:7073:19`, `js:SessionStoreFunctions.sys.mjs:25:31` and similar.

One note for whoever analyses the reporter's data: `/proc/<pid>/io` counts only read- and write-type system calls, so "almost no syscalls" from that file does not rule out a loop of `poll`, `futex` or `sched_yield` calls. The kit's stacks, and the user and system CPU times of each thread, settle that. Context-switch counts alone don't, since a call that returns at once causes no switch (the round-2 council reader pointed this out).

## Root cause and responsible project

Unknown. The evidence here does not point at any project. On this machine, none of the single factors the report suggested caused a freeze in these runs.

## Fix

None, since there is nothing proven to fix. The obvious workaround, turning preloading off for that disposable template (`qvm-features whonix-workstation-18-dvm preload-dispvm-max 0`, or `qvm-features dom0 preload-dispvm-max 0` when it is the default disposable template and preloading was set globally, because the dom0 value wins in `get_feat_preload_max`), avoids the only case the reporter has seen, but was not proven here: the before rate is 0.

No upstream report was drafted (`drafts/upstream-report.md` does not exist on purpose): without a reproducer or a stack there is no responsible project to report to, and a report without either would not meet the claim bar.

## Side findings (tracker notes only, nothing to submit)

- **Empty monitor layout turns the qube's screen off.** `qubes-set-monitor-layout` (gui-agent) turns every output off when it reads no lines, leaving a 64x64 screen with no monitor; Tor Browser then opens a 510x130 window with no content area (still responsive). I triggered it only with my own call that lacked `--pass-io`. In qvm-start-daemon 4.3.36, `send_monitor_layout_all()` passes its list to `send_monitor_layout()`, whose empty-layout check applies only when no layout is passed, so a dom0 with no connected output would send that empty input to every running qube. Code reading only, not triggered from dom0.
- **tb-updater 48.5-1 in disposables:** `tb-updater-dispvm.service` fails when `/var/cache/tb-binary/.cache/tb` is missing, which aborts preloading at `qubes.WaitForRunningSystem`. A normal tb-updater run creates the folder; upstream tb-updater commit 11f6c91 already guards the remount.
- **Watchdogs at unpause:** privleapd was killed by its 10 s watchdog at unpause in 2 of the 53 preloaded Whonix launches whose journal was read, and a separate check with one preload paused 200 s logged no watchdog kill at all (`logs/watchdog-after-pause-200s.txt`), so the kill in QubesOS/qubes-issues#11264 is a race at unpause, not a certainty (the verifier saw 5 of 20 after 30 s pauses on the AMD host). journald, udevd and networkd have 3 min watchdogs; I checked them only in that 200 s test (no kill), not in the 12 to 14 min or 75 min batches.
- **bootclockrandomization** moved the clock forward in 58 and back in 34 of the 92 counted launches that recorded it. Not examined further.

## Not tested

- The exact 1920x1080 screen (this machine's VGA output rejects it; 1920x1200 used).
- A monitor with physical size reported through dom0 (emulated with an extra `qubes.SetMonitorLayout` call).
- Other hardware, laptops with power management, a dom0 with many busy qubes, multiple monitors. (The verifier added 20 preloaded launches on an AMD Zen 5 machine, 0 frozen.)
- Whonix packages newer than the 11 November template build; the reporter's exact Whonix package set is unknown.
- The reporter's own disposable template state (for example a Tor Browser profile that already existed in the disposable template's home).
- A freeze that starts after the single check of each launch.
- The kit on a real freeze: only on a healthy browser and a synthetic spin.
- Thread names of a browser that has been in use for a while: the kit's list comes from a freshly started one, so threads that appear later (for example for media or network work) are printed as `<redacted>`.

## Duplicate check

Done twice on 18 Dec (QubesOS/qubes-issues, Whonix's GitHub, Tor Browser's GitLab and the web): only the reporter's two forum topics match (`proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/dup-check.log`). The fourth session checked that the reply hasn't gone out yet, at 19:13 UTC: the Whonix topic still has its 3 posts from 10 and 11 Dec, and the newest post in the Qubes forum thread is the reporter's request (post 189), with no answer from burazicu after it.

## Files (lane dir on the lab host)

- `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/`: README.md, all logs, `rates.md`, scripts, the capture kit and its validation, and dup-check.log. The validation holds the live reports as written and symbolized, their run and file-change logs, the thread-name lists, and the filtered raw profile. It also has the stand-in harness `kit_test.py` with `kit-test-output.txt`, and the run of the newest cases on the previous version. Lab names are replaced by role names, and there are no IPs or host names. It was rebuilt from the published folder plus the changed files, through the same `sanitize.py`, after the verifier's changes and again after the kit's round 4, which came back clean. So it is ready for the judge. The last rebuild has 95 files, with no lab names, IP addresses or placeholders, and differs from the copy published before it in two files only: the README's closing sentence and `capture-kit-validation/kit-test-output.txt` (the rerun).
- `drafts/forum-reply.md`: the final reply for the Whonix forum topic, for the user to post; `drafts/forum-facts.md` and `drafts/PLAN.md`: its fact sheet and plan.
- `notes/NOTES.md`: lane notes. `work/scripts/`: the unsanitized scripts.

The orchestrator published the proof folder at tracker commit 14cabb9b3: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/14cabb9b32d77bacc8e23a5a32e0b2a98495950b/proofs/whonix__tor-browser__preloaded-disposable-freeze/README.md (HTTP 200 on 18 Dec at 19:13 UTC). Its README is byte-identical to `proof-for-publish/whonix__tor-browser__preloaded-disposable-freeze/README.md` (SHA-256 8afe7346...), and its `capture-kit/tb-freeze-capture.sh` is the reviewed kit (SHA-256 1a0f9550...). The reply links this page once, where the `PROOF_URL` token was.

This lane posted, pushed, mailed and queued nothing. The user posts the reply.

## Style check

- Proof README (`style-check --kind issue`): 0 failures, 2 warnings, also after the third session changed its closing sentence. W11 on the file list of `scripts/`: the names are what a reader looks for. S6 on the disclosure: it has to stay one sentence.
- Forum reply (`style-check --kind comment --repo Whonix/forum`), final text: 0 failures, 1 warning. The warning is S6 long_sentence on the disclosure line. The comment form needs the disclosure in one parenthetical, and it lists three models with their steps, so it stays one sentence. The round-4 text had no warnings; the longer clause is the only new finding.

## Council

- Forum reply, item FORUM-TB-FREEZE-20261218-forum-reply: round 1 on the plan (GPT 6.3 Astra, 3 blocking points, all accepted), rounds 2 and 3 on the text (GPT 6.3 Astra cut pass and reader, clean; round 3 applied 8 cuts), round 4 on the text with the verifier's facts (GPT 6.3 Astra, 15 cuts, reader clean; granted by the orchestrator's note, GRANT-ROUND-4). Round 5, granted for the link and the new disclosure clause (GRANT-ROUND-5): GPT 6.3 Astra cut pass and reader, clean; all 11 cuts rejected (see "Verifier round 2 and the final reply"). The reply is byte-identical to `round-5/inputs/forum-reply.md`. RESPONSES.md in every round; the whole folder is mirrored on the lab host under `COUNCIL/` (68 files, identical hashes).
- Capture kit, item FORUM-TB-FREEZE-20261218-capture-kit (kind patch, rounds 1 to 3 by GPT 6.3 Astra, round 4 by Gemini 4 Neon): round 1 on the first rewrite, 7 blocking points (labels and function names accepted by spelling, coordinates taken from a query, profiler left running on Ctrl+C, unchecked deletions, publishing through `/tmp`, symbolizer names, harness isolation), all accepted; round 2 on the fixed version, 7 blocking points (a disguised browser location, a crash on a two-line name, signals between `kill` and the phase update, whole-second timing of the 20 s window, deletion failures taken for absence, `.` and `..` in the symbolizer, harness cases that could pass without the behaviour), all accepted. Round 3, the last round allowed without a grant, had 3 blocking points: folders kept in JavaScript paths, a clock subshell that an interrupt could kill before the phase was recorded, and unfiltered thread names. All three were accepted and fixed with tests: 24 of 24 harness cases pass, the three new cases fail on the round-3 version, and the final kit passed live healthy and spin runs. Its 3 non-blocking points on library names, the status write and the gcc case were fixed as well. The orchestrator granted round 4 for these fixes (`GRANT-ROUND-4`), and it ran with the same `council.py` call as round 3. GPT 6.3 Astra returned an empty answer after 101 s, so `council.py` gave the round to the next critic on its list, Gemini 4 Neon: clean, 0 blocking points, verdict "ready". After the round the harness passed 24 of 24 again on the exact reviewed files. The live runs weren't repeated, because the kit is byte-identical to the version they used. Before the round I fixed two errors in my context file, not in the kit: it promised a copy of the round-3 answers that wasn't there, and it gave one input file a wrong name. Round 4's 4 non-blocking points are answered in `round-4/RESPONSES.md` as follow-ups for a later revision, because any change now needs a fifth round and a new grant. None of them puts a path or a folder in a report:
  1. The library rule also accepts files in the browser folder's `Downloads/` and `TorBrowser/Data/`, doesn't normalize `..`, doesn't compare `debugName` with the path, and doesn't handle JSON nulls. But a library is printed only by its plain file name, every library Tor Browser 16.0.4 loads sits directly in `Browser/`, and a null makes the kit fail closed.
  2. The profile is decoded strictly, so a byte that isn't valid UTF-8 makes the capture fail closed after about 60 s, with a misleading message.
  3. The script's header comment puts possessives on a program name (W12) and says "library offsets" without saying which libraries.
  4. The symbolizer opens the report without `with` (style only).

  PLAN.md, CONTEXT files and RESPONSES.md for every round are in `COUNCIL/FORUM-TB-FREEZE-20261218-capture-kit/` on the lab host. With round 4 clean, the proof README's closing sentence now says that Gemini 4 Neon reviewed the final version of the kit and GPT 6.3 Astra the earlier ones.

## Open items

- The kit's 4 non-blocking follow-ups (Council above). If they should go in before the kit goes to the reporter, they need one revision with its own review round, so another grant.
- `scripts/setup/raw-filter.sh` in the published proof folder copies `capture-kit/report.py` into the disposable, but the folder ships only the full kit. That file was the report code embedded in the kit (the verifier found them line for line identical; the copy is in `work/scripts/rerun/capture-kit/` on the lab host), so `capture-kit-validation/raw-profile-filtered.txt` stands. A later revision of the proof folder should extract the code from `capture-kit/tb-freeze-capture.sh` in the script, or say where it came from (VERDICT-R2 point 3).

## Models

All my steps ran on Claude Opus 5.5, no other model (counted from `message_end` events of the four transcripts): 604 assistant turns in the first session and 289 in the second, all through `anthropic/claude-opus-5-5`, and 68 before the last edit of this file in the third, 24 through `anthropic/claude-opus-5-5` and 44 through `ai-gateway-anthropic/claude-opus-5-5` after a model fallback. The fourth session, which finished the reply, had 33 before this paragraph, all through `anthropic/claude-opus-5-5`. The forum reply's first text came from `prose_writer.py` on Claude Opus 5.5.

| Step | Model |
|---|---|
| Reproduction setup, batches, detection, trigger search | Claude Opus 5.5 |
| Capture kit (first version, the rewrite and the fixes for council rounds 1 to 3), stand-in harness, thread-name collection, live kit reruns, gdb route | Claude Opus 5.5 |
| Code reading (qubes-core-admin, gui-agent, gui-daemon, tb-updater, Gecko profiler and SpiderMonkey) | Claude Opus 5.5 |
| Proof README, fact sheet, SUMMARY, notes | Claude Opus 5.5 |
| Forum reply draft and its revision | Claude Opus 5.5 (prose_writer.py, then edits by me) |
| Critique of the reply plan and text (council rounds 1 to 5, cut passes and readers in rounds 2 to 5) | GPT 6.3 Astra |
| Link fill, disclosure clause, fact sheet and plan update, round-5 answers, qrexec range fix | Claude Opus 5.5 |
| Review of the capture kit changes (council rounds 1 to 3) | GPT 6.3 Astra |
| Review of the kit fixes made after round 3 (council round 4) | Gemini 4 Neon; GPT 6.3 Astra, the first critic, returned an empty answer |
| Round-4 answers, harness rerun, proof rebuild, README closing sentence | Claude Opus 5.5 |
| Independent verification of the records and the first kit, 20 preloaded launches on the AMD host, and the second verdict on the changes and the final kit | Gemini 4 Neon (verifier lane) |
| Fix code | none written (no root cause) |

## Cleanup

- perf2bm: the lane's disposables, `e2e-tbf-dvm`, `e2e-tbf-ws` and the `whonix-workstation-18` template this rerun installed are removed: 0 lane qubes and 0 volumes left. The run folder is deleted, the raw lab profile with it. `rpm -V` shows only the usual `/var/run/qubes` line, as before the lane. Every step is in the host's SWAP.log with START and END lines. The first cleanup's template removal failed because this `qvm-template` has no `-y`, so a second logged step removed the template.
- Lab host: the archives extracted for the name check (`work/omni`) and, after round 4, the extracted debug symbols (`dbgsym/`, 2.4 GB) are deleted. `dl/` (1.9 GB) stays: it holds the signed template RPMs and Tor Browser 16.0.4 with its debug-symbols tarball, which a follow-up kit revision or symbolizing a capture from the reporter would need. Delete it when neither is wanted.
- Local scratch on aws2 (`tmp/fix` in the second session, `tmp/r4` in the third, two small files in the fourth) is deleted after the sync, and the lab scripts of the rerun are kept in `work/scripts/rerun/` on the lab host. No repository clones were made in the second, third or fourth session, and the fourth started no qube.
