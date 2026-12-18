# Tor Browser frozen at start in preloaded Whonix disposables: reproduction attempt and capture kit

A Qubes-Whonix user reported that Tor Browser 16.0.4 sometimes starts frozen in a preloaded Whonix Workstation disposable. The window ignores input and never repaints, and its main thread spins ([Whonix forum](https://forums.whonix.org/t/tor-browser-frozen-in-preloaded-disposable/23768), [Qubes forum](https://forum.qubes-os.org/t/44428/189)). I tried to reproduce it on a bare-metal Qubes OS 4.3.2 machine with the reporter's versions. It did not happen: 116 launches from preloaded and normal disposables gave 0 freezes, under every condition the report suggested. So this folder names no root cause and no fix.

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
| Network | a Whonix-Gateway with working Tor, so sdwdate corrects the clock as on a real system; some batches ran without Tor on purpose |

Tor Browser went into the template where tb-updater puts it (`/var/cache/tb-binary/.tb/tor-browser` plus `.cache/tb`). Each launch used the app menu's path:

```
qvm-run --service --dispvm=<disposable template> -- qubes.StartApp+janondisttorbrowser
```

## How a launch is judged

`scripts/tbf_detect.py` runs as root inside the disposable, after the window appears and the start-up settles. It calls a launch frozen only when both of these hold for 5 seconds:

- The main thread of the browser stays runnable at 30 % CPU or more, with no voluntary context switch. A loop that never blocks looks like that.
- The browser doesn't answer a `_NET_WM_PING`. GTK answers it from its main loop.

It also resizes the window and counts the colours in the area the resize added. In all 116 healthy runs the ping came back, and that area had 104 or more colours. In the synthetic freeze below, the main thread never blocked, the ping got no answer, and the new area stayed one flat colour.

## Results

| Suspected trigger | What I tried | Freezes |
|---|---|---|
| sdwdate setting the clock back | With Tor, sdwdate set the clock back by 15 to 172 s, 1 to 49 s after the browser started (1 to 6 s without the CPU cap), in 19 of 34 preloaded launches. Manual 120-second steps back (1 to 12 s after launch) and forward (0 to 5 s) in normal disposables, 24 launches. | 0 |
| Pause length | Preloads paused 30 s, 1 min, 12 to 14 min and 75 min | 0 |
| A slow CPU | Disposable capped to 25 % of one CPU from unpause; the window took up to a minute to appear | 0 |
| A late GUI daemon | GUI daemon restarted 1 to 8 s after launch | 0 |
| A late monitor layout | Layout with physical size sent 0 to 5 s after unpause | 0 |
| Rendering and window | Software rendering off, letterboxing off, 1024x768 and 1920x1200 screens, a resize in every launch | 0 |
| The browser or the base | Firefox ESR 153 instead of Tor Browser, and Tor Browser in a Debian 13 disposable without Whonix | 0 |

In total: 77 launches from preloaded disposables and 39 from normal ones, all in fresh disposables from copies of the stock templates. `rates.md` has one row per batch, and `logs/` has one record per launch.

At unpause the clock of the qube jumps by the pause length. systemd then killed privleapd by its watchdog in 2 of 77 preloaded launches, as in QubesOS/qubes-issues#11264, and Tor Browser started normally in those as well.

## Capturing the freeze where it happens

Run `capture-kit/tb-freeze-capture.sh` as `user` in a terminal of the frozen disposable. It needs no root and no ptrace. Its core is two signals:

```
pid=$(pgrep -u "$(id -u)" -f 'firefox.real --allow-remote' | head -1)
kill -USR1 "$pid"; sleep 10; kill -USR2 "$pid"
```

The first signal starts the built-in profiler of Tor Browser. The second saves the profile of the parent process. Gecko does both from a background thread on purpose, so they work while the main thread is stuck (`tools/profiler/core/platform.cpp`). The profile lands in `~/.tb/tor-browser/Browser/Downloads/profile_0_<pid>.json`.

The script keeps only a small report in `~/tb-freeze-report.txt` and deletes the profile. The report has the five most common main-thread stacks as library offsets and function names, plus thread states, context-switch counts and versions. Page, file and extension URLs in frame names become `<url>`, and only the browser's own `chrome://` and `resource://` paths stay. So no page URLs or page content leave the qube.

`capture-kit/tbf_symbolize.py` turns the report into function names and source lines. It uses the debug files from `tor-browser-debug-symbols-linux-x86_64-16.0.4.tar.xz` on dist.torproject.org (`tor-browser/Browser/.debug`).

I checked the kit on Tor Browser 16.0.4 in a stock Whonix disposable, with the ptrace restriction of Whonix in place. On a healthy browser, 8,650 of 8,790 main-thread samples were idle in `PollWrapper`, under the GTK event loop of Firefox (`capture-kit-validation/healthy-report-symbolized.txt`).

Then I made the main thread spin on purpose: Marionette ran `while (true) {}` in the chrome context of the browser (`scripts/tbf_spin.py`). The detector said frozen. The main thread was runnable in all 21 samples at 97.3 % CPU, with 0 voluntary switches and 0 read or write calls, and the ping and the repaint both failed. The report put 8,531 of 9,455 samples at `[System Principal]:1:10`, under the JavaScript interpreter (`capture-kit-validation/synthetic-spin-report-symbolized.txt`).

One note for reading such data: `/proc/<pid>/io` counts only read and write calls. So "almost no syscalls" from that file doesn't rule out a loop of `poll` or `futex` calls. Context-switch counts don't either, since a call that returns at once causes no switch. The stacks show where the thread loops, and the user and system CPU times in the report show whether that time goes to system calls.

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

On a healthy browser started from the menu, the main thread was idle in `poll` under `nsAppShell::ProcessNextNativeEvent` (`capture-kit-validation/gdb-healthy-main-thread.txt`). The kit above needs none of this, so it is the easier way on a normal system.

## Side observations, not this bug

- An empty monitor layout turns the screen of the qube off. My first "monitor layout" batches sent the layout with `qvm-run` but without `--pass-io`. So `qubes-set-monitor-layout` read no lines and turned off every output, which left a 64x64 screen with no monitor. Tor Browser then opened a 510x130 window with no content area, but it stayed responsive. These runs are in `logs/superseded-empty-layout/` and not in the table. The call Qubes itself makes passes the layout correctly.
- A dom0 with no connected output might cause that. In the installed qvm-start-daemon, `send_monitor_layout_all()` passes its list to `send_monitor_layout()`. The check there for an empty layout runs only when no layout is passed. If dom0 ever reports no connected output, running qubes would get the empty input above. I found this by reading the code and did not trigger it from dom0.
- In tb-updater 48.5-1, `tb-updater-dispvm.service` fails when `/var/cache/tb-binary/.cache/tb` is missing, and preloading then aborts. A normal tb-updater run creates that folder, and tb-updater commit 11f6c91 already guards the remount.

## What was not tested

- The exact 1920x1080 screen. The VGA output of this machine rejects that mode, so I used 1920x1200.
- A monitor that reports its physical size through dom0. A second `qubes.SetMonitorLayout` call stood in for it.
- Other hardware, a laptop with power management, a dom0 with many busy qubes, or several monitors.
- Whonix packages newer than the template build of 11 November, or the reporter's own disposable template state, such as a Tor Browser profile that already exists there.

## Files

- `rates.md` has one row per batch. `logs/*.jsonl` has one record per launch with the detector output, clock events and window size.
- `logs/superseded/` and `logs/superseded-empty-layout/` hold runs left out of the table: a clock-step version that stepped too early, and the empty-layout runs.
- `scripts/` has the runner (`tbf_run.py` with `batch.sh`, `sweep.sh` and `longpause.sh`), the detector, the dom0 screen helper and the table script.
- `scripts/` also has the synthetic-spin client, the gdb and watchdog checks, and `tbf_socks.py`. That last one is a loopback-only SOCKS proxy that gave the throwaway gateway Tor access in this lab, and it allows public IPv4 targets only.
- `scripts/setup/` has the scripts that built the templates and copies.
- `capture-kit/` and `capture-kit-validation/` hold the kit and its checks.
- `dup-check.log` is the search for existing reports, done twice on 18 December. It found none besides the reporter's.

The logs use role names for the throwaway qubes of this lab (`ws-dvm`, `ws-dvm-tor`, `gw-tor` and so on).

Written with AI assistance: Claude Opus 5.5 ran the tests, wrote the scripts and this page, and no person has re-run them yet.
