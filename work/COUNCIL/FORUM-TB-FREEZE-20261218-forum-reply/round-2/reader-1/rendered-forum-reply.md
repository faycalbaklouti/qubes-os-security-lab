@user4199 @Patrick I couldn't reproduce the freeze. I still don't know the cause or which project should get the report.

I tested on a different bare-metal Qubes OS 4.3.2 machine. It ran your Tor Browser 16.0.4 on the November 2026 Whonix 18 templates, with qube kernel 6.18.64-1 and qubes-gui-agent 4.3.21. The Whonix-Gateway had working Tor, so sdwdate ran as on a real system. I started Tor Browser the way the app menu does, 77 times from preloaded disposables and 39 times from normal disposables. None froze. A script in each disposable checked for freezes instead of relying on visual inspection. If the freeze hit more than about 3.9 % of preloaded launches on a machine like this, these runs would very likely have caught it. It may be rarer or need something this machine lacks.

In 19 of 34 preloaded launches, sdwdate set the clock back by 15 to 172 seconds shortly after the browser started, and Tor Browser kept running. Manual 120-second clock steps back and forward in 24 normal disposable launches didn't freeze it either. It also kept running with software rendering off, with letterboxing off, at 1024x768 and 1920x1200, and with a window resize in every launch. The proof page lists the other tests.

 Put tb-freeze-capture.sh from the proof page (folder capture-kit) into /home/user of whonix-workstation-18-dvm, so every new disposable has it. When Tor Browser is frozen, open a terminal in that disposable and run, as user:

```
bash ~/tb-freeze-capture.sh
```

It takes about 15 seconds and needs neither root nor settings changes. It uses Tor Browser's built-in profiler, which still works while the main thread is stuck. The raw profile can contain the URLs of your open tabs, so the script deletes it and keeps only a short text report, ~/tb-freeze-report.txt. Please read the report and post it here. Never post the raw profile. When I deliberately made Tor Browser spin, the report identified the looping line.

/proc/<pid>/io counts only read and write calls. It can't rule out a loop that keeps calling poll or futex. The context-switch counts in the report can.

@Patrick, capture needs no VM changes. For a full debugger, use a copy of the template, not the one in daily use. In that copy, /etc/sysctl.d/99-tbf-debug-ptrace.conf with `kernel.yama.ptrace_scope=1` lifts Whonix's ptrace_scope=3 for root at the next boot. With Tor Project's debug symbols installed, gdb as root prints the main thread's stack with source lines. I checked this only on a healthy Tor Browser. The steps are on the proof page.

Until the cause is known, turning preloading off should avoid the freeze, because you've only seen it in preloaded disposables. Tor Browser will start more slowly. I couldn't verify the workaround because it never froze here. In dom0:

```
qvm-features whonix-workstation-18-dvm preload-dispvm-max 0
```

If that's your default disposable template and you enabled preloading globally, the global value wins. Also run in dom0 in that case:

```
qvm-features dom0 preload-dispvm-max 0
```

All runs, logs, scripts and the capture kit: PROOF_URL

Written with AI assistance (tests, scripts and this text by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
