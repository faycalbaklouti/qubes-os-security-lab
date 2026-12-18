Fact sheet for a reply on the Whonix forum topic "Tor Browser frozen in preloaded disposable" (forums.whonix.org/t/23768). It answers user4199, who reported the freeze there and asked burazicu for help on the Qubes forum (44428/189), and Patrick (Whonix developer), who asked in the topic to debug to the root cause and asked which VM settings would simplify debugging. burazicu posts it from their own account, in the first person ("I").

Result (put first)
- I couldn't reproduce the freeze. The cause is still unknown, and I don't know yet which project should get the report.
- Where: a bare-metal Qubes OS 4.3.2 machine, with the reporter's Tor Browser 16.0.4 (build ID 20261207140000), qube kernel 6.18.64-1 and qubes-gui-agent 4.3.21, on the Whonix 18 templates of November 2026. Not the same system as the reporter's.
- 69 starts of Tor Browser from preloaded Whonix disposables, started the way the app menu starts it (qvm-run --dispvm with qubes.StartApp). None froze. In 30 of them the Whonix-Gateway had working Tor, so sdwdate ran as on a real system; the other batches had a gateway without Tor on purpose.
- 39 starts of Tor Browser in normal Whonix disposables for comparison: each disposable was booted first, then given the same qubes.StartApp call, so that a clock step or a GUI restart could come at a set time. None froze. None of these had Tor.
- Also 4 preloaded starts of Tor Browser in a plain Debian 13 disposable and 4 of Firefox ESR 153 in a preloaded Whonix disposable (with Tor). None froze.
- If the freeze hit more than about 4.3 % of preloaded Tor Browser starts in Whonix on a machine like this one, these runs would very likely have caught it (95 % bound: 3 in 69). For the 30 starts with working Tor the bound is 10 %. It may be rarer, or need something this machine doesn't have.
- A script in each disposable decided "frozen", not my eyes: the window doesn't answer a ping from the window manager side while the browser's main thread uses 30 % CPU or more with at most 2 voluntary context switches in 5 s.

What was tested (no freeze in any of these)
- sdwdate moving the clock back (the reporter's second idea): with Tor connected, sdwdate set the clock back by 15 to 172 s, 1 to 49 s after Tor Browser started (1 to 6 s without the CPU cap), in 17 of the 30 preloaded Tor Browser starts with Tor (and in 2 of the 4 Firefox ESR starts). Manual 120-second steps back (1 to 12 s after launch) and forward (0 to 5 s after launch) in normal disposables: 24 starts. I couldn't reproduce the freeze in any of them.
- Rendering and letterboxing (the reporter's third idea): software rendering off, letterboxing off, 1024x768 and 1920x1200 screens, and a window resize in every launch.
- Also without a freeze: preloads paused from 30 seconds to 75 minutes, the disposable capped to 25 % of one CPU, the GUI daemon or the monitor layout arriving late, Firefox ESR 153 instead of Tor Browser, and Tor Browser in a plain Debian 13 disposable. Details are on the proof page.

How to capture the freeze when it happens (needs no root and no setting change; works with Whonix's ptrace restriction in place)
- Put the script tb-freeze-capture.sh from the proof page (https://github.com/faycalbaklouti/qubes-os-security-lab/blob/14cabb9b32d77bacc8e23a5a32e0b2a98495950b/proofs/whonix__tor-browser__preloaded-disposable-freeze/README.md, folder capture-kit) into /home/user of the disposable template (whonix-workstation-18-dvm), so every new disposable has it.
- When Tor Browser is frozen, open a terminal in that disposable and run, as user: bash ~/tb-freeze-capture.sh
- It takes about 40 seconds. It watches the browser's threads for 5 seconds, then asks Tor Browser's built-in profiler to record for 10 seconds and save the result (it uses the profiler's own signals, SIGUSR1 and SIGUSR2; Firefox starts and saves the profiler from a background thread, so this works while the main thread is stuck).
- The raw profile can contain the URLs of open tabs. So the script writes only a small text report, ~/tb-freeze-report.txt, and deletes the raw profile, also when it fails or is stopped. The report has the five most common main-thread stacks, in which only library offsets (for libraries from the system's library folders or the browser's folder), the file names and positions of the browser's own JavaScript (file names checked against the browser's own archives) and a fixed list of static Gecko labels stay; every other frame name becomes <redacted>. Thread names stay only when they are on a list of names seen in Tor Browser 16.0.4. It also has the main thread's state and context switches and the CPU time of the busiest threads in the 5 seconds before the profiler starts, and the versions. Read it, then post it in the topic, then power the disposable off. Never post the raw profile.
- After the report is posted, delete the script from whonix-workstation-18-dvm again.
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
- Proof page with all runs, logs, scripts and the capture kit: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/14cabb9b32d77bacc8e23a5a32e0b2a98495950b/proofs/whonix__tor-browser__preloaded-disposable-freeze/README.md (published; the link appears once in the reply)

Disclosure: end the reply with one line in the comment form "Written with AI assistance (...).", built from these facts:
- Claude Opus 5.5 ran the tests and wrote the scripts and the reply.
- Gemini 4 Neon repeated the tests on a second machine and checked the records and the capture kit in two rounds: the first version of the kit, then the final one. It also reviewed the final kit in the kit's last review round.
- GPT 6.3 Astra reviewed the versions of the kit in between (three review rounds), reviewed the reply's plan, and shortened the reply and read it as a test reader in every later round.
- Nothing was checked by hand.
