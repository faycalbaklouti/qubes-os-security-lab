@user4199 @Patrick I couldn't reproduce the freeze. I don't yet know the cause or where to report it.

I tested on a different bare-metal Qubes OS 4.3.2 machine. It ran your Tor Browser 16.0.4 on the November 2026 Whonix 18 templates, with qube kernel 6.18.64-1 and qubes-gui-agent 4.3.21. None of 69 Tor Browser starts in preloaded Whonix disposables using the app menu's launch method froze. In 30 of those starts the Whonix-Gateway had working Tor, so sdwdate ran as on a real system. All 39 starts in normal disposables also worked with the same command after boot. A script in each disposable checked for freezes. So on a machine like this one, the freeze hits fewer than about 4 % of preloaded starts, or 10 % if it needs working Tor (95 % bounds), or it needs something this machine lacks.

In 17 of those 30 starts, sdwdate moved the clock back 15 to 172 seconds shortly after launch without freezing Tor Browser. Manual 120-second clock steps back and forward in 24 normal disposable starts didn't freeze it either. It also ran with software rendering off, letterboxing off, at 1024x768 and 1920x1200, and with a resize every start. The same held for pauses from 30 seconds to 75 minutes, a CPU cap, a late GUI start, Firefox ESR and a plain Debian disposable.

Copy tb-freeze-capture.sh from the proof page's capture-kit folder to /home/user in whonix-workstation-18-dvm so every new disposable has it. When Tor Browser freezes, run this as user in that disposable's terminal:

```
bash ~/tb-freeze-capture.sh
```

It takes about 40 seconds and needs neither root nor settings changes. Tor Browser's built-in profiler works even when the main thread is stuck. The raw profile can contain open tab URLs, so the script saves only a short report, ~/tb-freeze-report.txt. Frame names outside the browser's own code become <redacted>. The script deletes the raw profile even if it fails or you stop it. Please read the report and post it here, then power the disposable off. Never post the raw profile. When I deliberately made Tor Browser spin, the report identified the looping line. Afterward, delete the script from whonix-workstation-18-dvm.

Your agent can't rule out a poll or futex loop from /proc/<pid>/io, which counts only reads and writes. The stacks and per-thread user and system CPU times show where the time goes.

@Patrick, capture needs no VM changes. For full debugging, use only a copy of your daily template. In that copy, /etc/sysctl.d/99-tbf-debug-ptrace.conf with `kernel.yama.ptrace_scope=1` lifts Whonix's ptrace_scope=3 for root at the next boot. Install gdb and the Tor Project debug symbols. As root, gdb prints the main thread's stack with source lines. I checked this only on a healthy Tor Browser.

Since you've seen the freeze only in preloaded disposables, disabling preloading should avoid it for now but will slow Tor Browser startup. I couldn't verify the workaround because it never froze here. In dom0:

```
qvm-features whonix-workstation-18-dvm preload-dispvm-max 0
```

If that's your default disposable template and you enabled preloading globally, the global value wins. Then also run in dom0:

```
qvm-features dom0 preload-dispvm-max 0
```

All runs, logs, scripts, the capture kit and the debugger steps: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/14cabb9b32d77bacc8e23a5a32e0b2a98495950b/proofs/whonix__tor-browser__preloaded-disposable-freeze/README.md

Written with AI assistance (Claude Opus 5.5 ran the tests and wrote the scripts and this text, Gemini 4 Neon repeated the tests on a second machine and reviewed the records and the first and final versions of the capture kit, GPT 6.3 Astra reviewed the versions in between and shortened and reviewed this text, and nothing was checked by hand).
