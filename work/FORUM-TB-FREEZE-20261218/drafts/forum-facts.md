Fact sheet for a reply on the Whonix forum topic "Tor Browser frozen in preloaded disposable" (forums.whonix.org/t/23768). It answers user4199, who reported the freeze there and asked burazicu for help on the Qubes forum (44428/189), and Patrick (Whonix developer), who asked in the topic to debug to the root cause and asked which VM settings would simplify debugging. burazicu posts it from their own account, in the first person ("I").

Result (put first)
- I couldn't reproduce the freeze. The cause is still unknown, and I don't know yet which project should get the report.
- Where: a bare-metal Qubes OS 4.3.2 machine, with the reporter's Tor Browser 16.0.4 (build ID 20261207140000), qube kernel 6.18.64-1 and qubes-gui-agent 4.3.21, on the Whonix 18 templates of November 2026, and a Whonix-Gateway with working Tor so sdwdate runs as on a real system. Not the same system as the reporter's.
- 77 launches of Tor Browser from preloaded disposables, and 39 from normal disposables for comparison, started the way the app menu starts it (qubes.StartApp). None froze.
- If the freeze hit more than about 3.9 % of preloaded launches on a machine like this one, these runs would very likely have caught it (95 % bound: 3 in 77). It may be rarer, or need something this machine doesn't have.
- A script in each disposable decided "frozen", not my eyes: the browser's main thread runs without ever blocking, and the window doesn't answer a ping from the window manager side.

What was tested (no freeze in any of these)
- sdwdate moving the clock back (the reporter's second idea): with Tor connected, sdwdate set the clock back by 15 to 172 s, 1 to 49 s after the browser started (1 to 6 s without the CPU cap), in 19 of 34 preloaded launches. Manual 120-second steps back (1 to 12 s after launch) and forward (0 to 5 s after launch) in normal disposables: 24 launches. I couldn't reproduce the freeze in any of them.
- Rendering and letterboxing (the reporter's third idea): software rendering off, letterboxing off, 1024x768 and 1920x1200 screens, and a window resize in every launch.
- Also without a freeze: preloads paused from 30 seconds to 75 minutes, the disposable capped to 25 % of one CPU, the GUI daemon or the monitor layout arriving late, Firefox ESR 153 instead of Tor Browser, and Tor Browser in a plain Debian 13 disposable. Details are on the proof page.

How to capture the freeze when it happens (needs no root and no setting change; works with Whonix's ptrace restriction in place)
- Put the script tb-freeze-capture.sh from the proof page (PROOF_URL, folder capture-kit) into /home/user of the disposable template (whonix-workstation-18-dvm), so every new disposable has it.
- When Tor Browser is frozen, open a terminal in that disposable and run, as user: bash ~/tb-freeze-capture.sh
- It takes about 15 seconds. It asks Tor Browser's built-in profiler to record for 10 seconds and save the result (it uses the profiler's own signals, SIGUSR1 and SIGUSR2; Firefox starts and saves the profiler from a background thread, so this works while the main thread is stuck).
- The raw profile can contain the URLs of open tabs, so the script keeps only a small text report, ~/tb-freeze-report.txt, and deletes the raw profile. The report has the five most common main-thread stacks (library offsets and function names, with page, file and extension URLs replaced by <url>), thread states, context-switch counts and versions. Read it, then post it in the topic. Never post the raw profile.
- Tor Project publishes matching debug symbols (tor-browser-debug-symbols-linux-x86_64-16.0.4.tar.xz), so the offsets resolve to function and source names; tbf_symbolize.py on the proof page does that.
- Checked on Tor Browser 16.0.4 in a stock Whonix disposable: with the main thread made to spin on purpose (a JavaScript endless loop in the browser's own code), the report pointed at the looping line.
- About the reporter's own data: /proc/<pid>/io counts only read and write calls, so "almost no syscalls" from that file can't rule out a loop that keeps calling poll or futex. Context-switch counts can't either, since a call that returns at once causes no switch; the stacks and the user and system CPU times in the report show where the time goes.

Debugger route, for Patrick's question about VM settings (only in a copy of the template, never the one in daily use)
- In the template copy: /etc/sysctl.d/99-tbf-debug-ptrace.conf containing kernel.yama.ptrace_scope=1 lifts Whonix's ptrace_scope=3 for root at the next boot; then install gdb and Tor Project's debug symbols. gdb as root then prints the main thread's stack with source lines. I checked this on a healthy Tor Browser 16.0.4 started from the menu (no freeze involved). Steps are on the proof page.

Workaround until the cause is known (not proven here, because the freeze never happened here)
- The reporter has seen the freeze only in preloaded disposables, so turning preloading off should avoid it, at the cost of a slower start.
- In dom0, for that disposable template: qvm-features whonix-workstation-18-dvm preload-dispvm-max 0
- If that template is the default disposable template and preloading was turned on in the global settings, the global value wins, so in dom0: qvm-features dom0 preload-dispvm-max 0

Link
- Proof page with all runs, logs, scripts and the capture kit: PROOF_URL (keep this token as it is; it is filled in when the page is published)

Disclosure: end the reply with this exact line, keeping the token WRITER_LINE as it is (it is filled in afterwards):
Written with AI assistance (WRITER_LINE).
