@user4199 @Patrick I couldn't reproduce the freeze. I still don't know the cause or which project should get the report.

I tested on a different bare-metal Qubes OS 4.3.2 machine. It ran your Tor Browser 16.0.4 on the November 2026 Whonix 18 templates, with qube kernel 6.18.64-1 and qubes-gui-agent 4.3.21. The Whonix-Gateway had working Tor, so sdwdate ran as on a real system. I used the app menu's launch method 77 times in preloaded disposables and 39 times in normal ones. None froze. A script in each disposable checked for freezes, not my eyes. So on a machine like this one, the freeze hits fewer than about 4 % of preloaded launches (95 % bound), or it needs something this machine lacks.

In 19 of 34 preloaded launches, sdwdate set the clock back by 15 to 172 seconds shortly after the browser started, and Tor Browser kept running. Manual 120-second clock steps back and forward in 24 normal disposable launches didn't freeze it either. It also ran with software rendering off, with letterboxing off, at 1024x768 and 1920x1200, and with a resize every launch. The same held for pauses from 30 seconds to 75 minutes, a CPU cap, a late GUI start, Firefox ESR and a plain Debian disposable.

Copy tb-freeze-capture.sh from the proof page's capture-kit folder to /home/user in whonix-workstation-18-dvm so every new disposable has it. When Tor Browser is frozen, open a terminal in that disposable and run, as user:

```
bash ~/tb-freeze-capture.sh
```

It takes about 15 seconds and needs neither root nor settings changes. Tor Browser's built-in profiler works even when the main thread is stuck. The raw profile can contain the URLs of your open tabs, so the script deletes it and keeps only a short text report, ~/tb-freeze-report.txt. Please read the report and post it here. Never post the raw profile. When I deliberately made Tor Browser spin, the report identified the looping line.

Your agent's reading of /proc/<pid>/io can't rule out a loop of poll or futex calls, because that file counts only read and write calls. The report's stacks and user and system CPU times show where the thread spends its time.

@Patrick, capture needs no VM changes. For a full debugger, use a copy of the template, not the one in daily use. In that copy, /etc/sysctl.d/99-tbf-debug-ptrace.conf with `kernel.yama.ptrace_scope=1` lifts Whonix's ptrace_scope=3 for root at the next boot. Install gdb and the Tor Project debug symbols. As root, gdb prints the main thread's stack with source lines. I checked this only on a healthy Tor Browser.

Until the cause is known, turning preloading off should avoid the freeze, because you've only seen it in preloaded disposables. Tor Browser will start more slowly. I couldn't verify the workaround because it never froze here. In dom0:

```
qvm-features whonix-workstation-18-dvm preload-dispvm-max 0
```

If that's your default disposable template and you enabled preloading globally, the global value wins. Then also run in dom0:

```
qvm-features dom0 preload-dispvm-max 0
```

All runs, logs, scripts, the capture kit and the debugger steps: PROOF_URL

Written with AI assistance (tests, scripts and this text by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
