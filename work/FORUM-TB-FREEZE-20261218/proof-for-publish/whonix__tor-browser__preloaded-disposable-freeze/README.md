# Tor Browser frozen at start in preloaded Whonix disposables: reproduction attempt and capture kit

A Qubes-Whonix user reported that Tor Browser 16.0.4 sometimes starts frozen in a preloaded Whonix Workstation disposable. The window ignores input and never repaints, and its main thread spins ([Whonix forum](https://forums.whonix.org/t/tor-browser-frozen-in-preloaded-disposable/23768), [Qubes forum](https://forum.qubes-os.org/t/44428/189)). I tried to reproduce it on a bare-metal Qubes OS 4.3.2 machine with the reporter's versions. It did not happen in 116 browser starts. Of these, 73 started Tor Browser from preloaded disposables, 69 of them Whonix and 4 Debian. Another 4 started Firefox ESR from preloaded Whonix disposables, and 39 started Tor Browser from normal Whonix disposables. So this folder names no root cause and no fix.

It does give a way to get the missing backtrace on the machine where the freeze happens, without ptrace, which Whonix disables. Two signals from the normal user start and save Tor Browser's own profiler. Tor Project publishes matching debug symbols. I checked this on a main thread that I made spin on purpose, and the capture pointed at the looping JavaScript line.

## The test machine

| Item | Version |
|---|---|
| Qubes OS | 4.3.2 on bare metal, Xen 4.19.6, qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36 |
| Timing | KSM off, so page merging didn't change start-up timing or memory |
| Templates | whonix-workstation-18 4.3.0-202611111934, whonix-gateway-18 4.3.0-202611100908 (community repository, signatures checked) |
| Qube kernel | 6.18.64-1.fc41 (the reporter's) |
| In the workstation | qubes-gui-agent and dummyqbs 4.3.21-1+deb13u1, Xorg 21.1.16, GTK 3.24.49, Mesa 25.0.7 |
| Tor Browser | 16.0.4, Firefox 153.9.0, build ID 20261207140000 (signature checked against EF6E 286D DA85 EA2A 4BA7 DE68 4E2C 6E87 9329 8290) |
| dom0 screen | 1920x1200 for most batches and 1024x768 for the first ones (the VGA output offers only these two modes) |
| Network | A Whonix-Gateway with working Tor in the Tor batches, so sdwdate corrected the clock as on a real system. Those batches were all preloaded: 30 Tor Browser and 4 Firefox ESR starts. The other batches, all normal starts included, had a gateway without Tor. |

Tor Browser went into the template where tb-updater puts it (`/var/cache/tb-binary/.tb/tor-browser` plus `.cache/tb`).

The 77 preloaded starts used the call the app menu makes, with the disposable template's `preload-dispvm-max` set:

```
qvm-run -a --service --dispvm=<disposable template> -- qubes.StartApp+janondisttorbrowser
```

The Firefox ESR batch used the desktop ID `firefox-esr` instead. The Debian batch used `tbf-torbrowser`, a menu entry for Tor Browser made in that template. The 39 normal starts first booted the disposable with `qvm-run --dispvm=<disposable template> -- sleep 86400`. When qrexec answered, after about 7 s, they called `qubes.StartApp+janondisttorbrowser` in it. So a clock step or a GUI daemon restart could come at a set time after the browser started.

## How a start is judged

`scripts/tbf_detect.py` runs as root inside the disposable, once per start, after the window appears and start-up settles. It samples the main thread of the browser for 5 s and sends a `_NET_WM_PING`. Then it resizes the window and counts the colours in the area the resize added. It calls a start frozen when two things hold. The ping gets no answer within 5 s, and the main thread used 30 % CPU or more with at most 2 voluntary context switches. It records the thread state but doesn't test it, and the repaint count isn't part of the verdict. A start whose ping was answered counts as responsive.

In all 116 starts the ping came back, and the added area had 104 or more colours. Where the logs record the start time of the browser (96 starts), the check began 12 to 60 s after it. In the first 20 starts it began 20 s after the window appeared. A freeze that starts later would be missed.

In the batch capped at 25 % CPU, the CPU test could never fire. So a freeze there would have shown as `no-ping-no-spin`, which the table leaves out. Its 6 starts answered the ping and repainted. The first Tor batch (N1) didn't wait for sdwdate, and sdwdate had not stepped the clock yet in 3 of its 4 starts. The later Tor batches waited for the first step and then 10 s more.

In the synthetic freeze below, the main thread was runnable in all 21 samples at 99.7 % CPU with 0 voluntary switches. The ping got no answer, and the new area showed 2 colours and didn't change, against 104 or more in healthy starts. The detector said frozen.

## Results

| Suspected trigger | What I tried | Freezes |
|---|---|---|
| sdwdate setting the clock back | With Tor, sdwdate set the clock back by 15 to 172 s, 1 to 49 s after the browser started (1 to 6 s without the CPU cap), in 17 of the 30 preloaded Tor Browser starts and in 2 of the 4 Firefox ESR starts. Manual 120-second steps back (1 to 12 s after launch) and forward (0 to 5 s) in normal disposables, 24 starts. | 0 |
| Pause length | Preloads paused 30 s, 1 min, 12 to 14 min and 75 min | 0 |
| A slow CPU | Disposable capped to 25 % of one CPU from unpause; the window took up to a minute to appear | 0 |
| A late GUI daemon | GUI daemon restarted 1 to 8 s after launch | 0 |
| A late monitor layout | Layout with physical size sent 0 to 5 s after unpause | 0 |
| Rendering and window | Software rendering off, letterboxing off, 1024x768 and 1920x1200 screens, a resize in every start | 0 |
| The browser or the base | Firefox ESR 153 instead of Tor Browser, and Tor Browser in a Debian 13 disposable without Whonix | 0 |

`rates.md` has one row per batch and the totals per browser and template. `logs/` has one record per start, and the table script prints `rates.md` from them:

```
python3 scripts/tbf_table.py logs
```

With 0 freezes in 69 preloaded Tor Browser starts in Whonix, a freeze rate above about 4.3 % per start is unlikely on this machine (95 % bound, 3 in 69). For the 30 of them with working Tor, the bound is 10 %.

At unpause the clock of the qube jumps by the pause length. systemd then killed privleapd by its watchdog, as in QubesOS/qubes-issues#11264. That happened in 2 of the 53 preloaded Whonix starts whose journal the detector read. The first 20 preloaded starts ran an earlier detector without that check, and the Debian disposables have no privleapd. Tor Browser started normally in both.

## Capturing the freeze where it happens

Run `capture-kit/tb-freeze-capture.sh` as `user` in a terminal of the frozen disposable. It needs no root and no ptrace, and takes about 35 seconds. Its core is two signals to the parent process, `firefox.real`:

```
kill -USR1 "$pid"; sleep 10; kill -USR2 "$pid"
```

The first signal starts the built-in profiler of Tor Browser. The second saves the profile to `~/.tb/tor-browser/Browser/Downloads/profile_0_<pid>.json`. Gecko handles both on a background thread, so they work while the main thread is stuck (`tools/profiler/core/platform.cpp`). If the main thread still runs, Gecko then writes the file a second time, with all its processes. In a healthy browser here, that took less than a second. So for 20 s after the second signal the script checks for new copies and deletes them. A frozen browser that recovers later can still write a copy then, which is one more reason to power the disposable off.

Before the profiler starts, the script watches the threads for about 5 seconds. It records the state and context switches of the main thread, and the user and system CPU time of the five busiest threads. The profiler adds one voluntary switch per sample to a thread that runs, so these numbers come from before it starts.

The report in `~/tb-freeze-report.txt` holds those numbers, the versions and the five most common main-thread stacks. In the stacks the script keeps only three kinds of frame names and turns every other one into `<redacted>`:

- Native code stays as library name and offset when the library was loaded from a system library folder or from the folder of the browser. Other libraries become `<redacted>`.
- JavaScript stays only as file name and position, and only when that name is one of the files in the `omni.ja` archives of Tor Browser. Engine code named `self-hosted` or `[System Principal]` stays too. Function names and folders are dropped, and a `?` or `#` anywhere in the frame name drops the position.
- Labels stay when they are on a fixed list of 22 static Gecko labels seen in Tor Browser 16.0.4, such as `PollWrapper` and `js::RunScript`.

So page, file, extension and `about:` URLs, paths, page titles, host names and addresses don't appear in the stacks. Thread names stay only when they are on a list of 55 names seen in Tor Browser 16.0.4, digits aside (`capture-kit-validation/thread-names-*.txt`). Other names become `<redacted>`. The report still names the browser's libraries and their build IDs, so read it before you post it. The script builds the report in a private folder in your home and moves it into place only when the capture worked. Otherwise it exits with an error and leaves an earlier report alone. It deletes the raw profile, also when it fails or you stop it, and if it can't, it says so and writes no report. Power the disposable off afterwards, and never share the raw profile.

`capture-kit/tbf_symbolize.py` turns the report into function names and source lines. It uses the debug files from `tor-browser-debug-symbols-linux-x86_64-16.0.4.tar.xz` on dist.torproject.org (`tor-browser/Browser/.debug`).

## How the kit was checked

I ran it on Tor Browser 16.0.4 in fresh disposables of a stock whonix-workstation-18 copy, with the ptrace restriction of Whonix in place and no network.

- On a healthy browser started from the menu, the script finished in 35.5 s. Within a second of appearing, the profile file held 17.9 MB and then 45.7 MB, the second write with all processes. It was gone about 3 s after it appeared. In the 5 s before the profiler, the main thread slept and made 18 voluntary switches. 9,214 of 9,222 main-thread samples were idle in `PollWrapper` under the GTK event loop (`capture-kit-validation/healthy-report-symbolized.txt`). All five thread names in the report were on the list.
- For the synthetic freeze, Marionette ran `while (true) {}` in the chrome context of the browser (`scripts/tbf_spin.py`). The detector said frozen. In the 5 s before the profiler, the main thread kept running with 0 voluntary switches and used 5.04 s of CPU. The profile was written once, 18.7 MB, since the main thread couldn't write it again, and was gone about 2.5 s after it appeared. The report put 8,962 of 9,491 samples at `[System Principal]:1:10`, under the JavaScript interpreter and the sandbox code of XPConnect. The symbolized stacks are in `capture-kit-validation/synthetic-spin-report-symbolized.txt`.
- The report code of the script also ran on the raw profile of a healthy lab browser, in a fresh disposable with the real archives (`scripts/setup/raw-filter.sh`). No frame was redacted, and the JavaScript frames came out as `js:SessionStore.sys.mjs:7073:19` and similar (`capture-kit-validation/raw-profile-filtered.txt`). The raw profile itself stays in the lab.
- `capture-kit-validation/kit_test.py` runs the script against a stand-in for the browser in 23 cases, and `kit-test-output.txt` has the results. The stand-in's profile contains every kind of private frame name found in review. They range from uppercase schemes and spaces in URLs to page titles, addresses, fake browser files and private folders in browser paths. It also lists libraries from a home folder and from `/tmp`, and a build ID that isn't hex. None of it reached the report. One case gives the stand-in's threads private, multi-line and broken UTF-8 names. The other cases cover a browser that writes the file twice, once more near the end of the 20 s, slowly or with a pause. They also cover a spinning thread, a thread busy in system calls, threads that come and go, and a decoy process with the same command line. Then there are a profile that never completes or never comes, and the browser exiting. A report path that is a folder, a home that can't be written, a Downloads folder it can't read and a profile it can't delete follow. Last come Ctrl+C during the capture or before a late write, and a stop signal that arrives exactly while the script signals the browser. Another case interrupts the whole process group while the script reads the clock. Every case checks the exit code and the exact signals and writes the browser saw. A failed run must leave an earlier report unchanged. One more case runs the symbolizer on valid, broken and path-like library names. On the previous version of the script, three of these cases fail as they should (`kit-test-on-previous-version.txt`).

One note for reading such data: `/proc/<pid>/io` counts only read and write calls. So "almost no syscalls" from that file doesn't rule out a loop of `poll` or `futex` calls. Context-switch counts don't either, since a call that returns at once causes no switch. The stacks show where the thread loops, and the user and system CPU times show whether that time goes to system calls.

## The gdb route, in a debug copy only

Whonix's security-misc sets `kernel.yama.ptrace_scope=3` at boot. In a copy of the template, a later sysctl file lifts that for root:

```
echo 'kernel.yama.ptrace_scope=1' > /etc/sysctl.d/99-tbf-debug-ptrace.conf
apt install gdb
```

Put the debug symbols of Tor Project for the same build in `/usr/lib/debug/.build-id/`, and Debian's dbgsym packages for GLib and GTK. Then gdb, run as root in a disposable of that copy, prints the main-thread stack with source lines:

```
gdb -q -batch -p "$(pgrep -u user -f 'firefox.real --allow-remote' | head -1)" -ex 'thread 1' -ex 'bt 30'
```

On a healthy browser started from the menu, the main thread was idle in poll under `nsAppShell::ProcessNextNativeEvent`. That stack is in `capture-kit-validation/gdb-healthy-main-thread.txt`. The kit above needs none of this, so it is the easier way on a normal system.

## Side observations, not this bug

- An empty monitor layout turns the screen of the qube off. My first "monitor layout" batches sent the layout with `qvm-run` but without `--pass-io`. So `qubes-set-monitor-layout` read no lines and turned off every output, which left a 64x64 screen with no monitor. Tor Browser then opened a 510x130 window with no content area, but it stayed responsive. These runs are in `logs/superseded-empty-layout/` and not in the table. The call Qubes itself makes passes the layout correctly.
- A dom0 with no connected output might cause that. In the installed qvm-start-daemon, `send_monitor_layout_all()` passes its list to `send_monitor_layout()`. The check there for an empty layout runs only when no layout is passed. If dom0 ever reports no connected output, running qubes would get the empty input above. I found this by reading the code and did not trigger it from dom0.
- In tb-updater 48.5-1, `tb-updater-dispvm.service` fails when `/var/cache/tb-binary/.cache/tb` is missing, and preloading then aborts. A normal tb-updater run creates that folder, and tb-updater commit 11f6c91 already guards the remount.

## What was not tested

- The exact 1920x1080 screen. The VGA output of this machine rejects that mode, so I used 1920x1200.
- A monitor that reports its physical size through dom0. A second `qubes.SetMonitorLayout` call stood in for it.
- Other hardware, a laptop with power management, a dom0 with many busy qubes, or several monitors.
- Whonix packages newer than the template build of 11 November, or the reporter's own disposable template state, such as a Tor Browser profile that already exists there.
- A freeze that begins after the check. The detector looked once per start.
- The 3-minute watchdogs of journald, udevd and networkd after long pauses. I checked them only once, with a preload paused 200 s (`logs/watchdog-after-pause-200s.txt`, no kill), not in the batches paused 12 to 14 or 75 minutes.

## Files

- `rates.md` has one row per batch and the totals. `logs/*.jsonl` has one record per start with the detector output, clock events and window size.
- `logs/superseded/` and `logs/superseded-empty-layout/` hold runs left out of the table: a clock-step version that stepped too early, and the empty-layout runs. `logs/sanity*.jsonl` hold the 3 setup checks. Two were responsive, and in the third the early detector failed 0.8 s after launch, so it has no verdict.
- `scripts/` has the runner (`tbf_run.py` with `batch.sh`, `sweep.sh` and `longpause.sh`), the detector, the dom0 screen helper and the table script.
- `scripts/` also has the synthetic-spin client, the gdb and watchdog checks, the profile file watcher and `tbf_socks.py`. That last one is a loopback-only SOCKS proxy that gave the throwaway gateway Tor access in this lab, and it allows public IPv4 targets only.
- `scripts/setup/` has the scripts that built the templates and copies, the two live kit checks, the thread-name collection and the run on the raw profile.
- `capture-kit/` holds the kit. `capture-kit-validation/` holds its checks. They are the reports of both live runs, as written and symbolized, with their run and file-change logs. The detector output of the synthetic freeze, the gdb stack, the thread-name lists and the filtered raw profile are there too. So are the stand-in test with its output and the run of its newest cases on the previous version.
- `dup-check.log` is the search for existing reports, done twice on 18 December. It found none besides the reporter's.

The logs use role names for the throwaway qubes of this lab, such as `ws-dvm` and `gw-tor`.

Written with AI assistance: Claude Opus 5.5 ran the tests and wrote the scripts and this page, Gemini 4 Neon repeated the tests and reviewed the final version of the kit, GPT 6.3 Astra reviewed the earlier versions, and no person re-ran the tests.
