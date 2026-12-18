# Fact sheet for the two new tracker pages (checked against the raw logs on 18 Dec)

Sources: proofs/whonix__tor-browser__preloaded-disposable-freeze/ (the finder's checked proof folder, published
unchanged), proofs/whonix__tor-browser__preloaded-disposable-freeze-amd-zen5/logs/ (the verifier's AMD batch), the
verifier's two verdicts (work/FORUM-TB-FREEZE-20261218-ver/VERDICT.md and VERDICT-R2.md in the tracker's mirror), and a
recount of all JSONL records with an independent script by the page author.

## The report
- Whonix forum topic 23768 "Tor Browser frozen in preloaded disposable", first post 10 Dec 2026 by the reporter:
  "My Tor Browser window has started frozen occasionally in preloaded disposables. This has been happening for 3~ months
  at most (likely shorter). The only thing I can do is power off the VM then open a new one".
- The reporter's agent report in that post: window ignores input, never repaints after a resize; main thread in state R at
  ~60% CPU; /proc/<pid>/io shows ~20 syscalls in 3 s; ptrace_scope=3 blocked gdb; three hypotheses: (1) regression or
  start-up race in this Tor Browser build, (2) sdwdate backward clock correction just before launch, (3) software GL or
  letterboxing vs the window-manager resize. Versions: Tor Browser 16.0.4, Firefox 153.9.0, build 20261207140000, qube
  kernel 6.18.64-1, qubes-gui-agent 4.3.21-1+deb13u1, Xorg 21.1.16, 1920x1080 screen.
- Patrick (Whonix) replied asking to debug to the root cause and to suggest VM settings that simplify debugging.
- 18 Dec: the reporter asked for help in the Qubes forum audit thread, post 44428/189.

## Counts (recounted from the logs)
- 116 counted starts on the first machine, all verdict ok, 0 frozen: 69 preloaded Tor Browser in Whonix 18, 4 preloaded
  Tor Browser in Debian 13, 4 preloaded Firefox ESR 153 in Whonix 18, 39 normal Tor Browser in Whonix 18.
- Working Tor only in preloaded batches: 30 Tor Browser + 4 Firefox ESR starts.
- sdwdate stepped back after browser start: 17 of 30 Tor Browser (15.4-171.6 s back, 1.1-49.0 s after start; 1.1-6.4 s
  without the CPU-capped batch), 2 of 4 Firefox ESR (29.8-61.6 s back, 2.0-5.0 s after). N1: 3 of 4 had no step.
- Manual clock steps in normal disposables: 18 back + 6 forward = 24.
- privleapd watchdog kill: 2 of 53 preloaded Whonix starts whose journal was read (57 preloaded records have clock
  context, 4 of them Debian; the first 20 preloaded starts predate the check). 200 s pause test: no kill.
- 95 % bounds: 3/69 = 4.35 % (exact 4.25 %), 3/73 = 4.11 %, 3/30 = 10 % (exact 9.5 %).
- Ping answered in 116 of 116; repaint colours 104 to 204. Check began 12.0 to 59.6 s after browser start in the 96 starts
  that logged it. Normal starts: qrexec answered after 6.6 to 8.3 s.
- Conditions: pause 30 s, 60 s, 727.6-828.5 s, 4509.7-4610.6 s (77 preloaded starts); CPU cap 25 % (6 starts, all
  answered ping); GUI daemon restart 1-8 s after launch (15); layout with physical size 0-5 s after unpause (19);
  letterboxing off (4); software rendering off (4).
- Setup checks: 2 ok, 1 detect-failed at 0.8 s. Superseded: 3 (early clock step) + 28 (empty layout; 26 of them had a
  510x130 window, all 28 responsive).
- Second machine (AMD Ryzen 7 9700X, Zen 5, KSM off, Qubes OS 4.3.2, Xen 4.19.6-9, qube kernel 6.18.66-2): 20 preloaded
  Tor Browser starts in Whonix 18, 30 s pauses, offline gateway, 0 frozen, 20 pings answered, 204 colours in each, main
  thread 0.0-0.2 % CPU, check 16.4-16.5 s after start, privleapd killed in runs 10, 11, 15, 18, 19.

## Capture kit (final, SHA-256 1a0f9550... / 631f0ccd..., identical to the reviewed round-4 files)
- SIGUSR1 starts the Gecko profiler, SIGUSR2 10 s later saves it; both handled off the main thread; about 35 s.
- Report keeps library name + offset (system library folders or the browser folder), JavaScript file name + position
  only for files in the omni.ja archives (plus self-hosted and [System Principal]), 22 static labels; thread names from
  a list of 55; everything else <redacted>. Raw profile deleted on every exit; 20 s window for the second write.
- Live: healthy 9,214 of 9,222 samples idle in PollWrapper; synthetic spin 8,962 of 9,491 at the looping line.
- Harness: 24 of 24 (23 against a stand-in browser, 1 symbolizer case); 3 new cases fail on the previous version.

## Side notes (code checked by the page author at the tagged versions)
- qubes-core-admin-client v4.3.36 qvm_start_daemon.py: send_monitor_layout() returns on an empty layout only inside
  `if layout is None` (L571-L574); send_monitor_layout_all() passes get_monitor_layout()'s list (L604-L618), which is
  empty when no xrandr output has a mode; same structure on main (5045a7b, 17 Dec). qubes-gui-agent-linux v4.3.21
  appvm-scripts/usrbin/qubes-set-monitor-layout turns off DUMMY0..max when it reads no lines (L39-L41).
- Kicksecure/tb-updater 48.5-1 usr/libexec/tb-updater/dispvm: errexit; unconditional remount of
  /rw/home/user/.cache/tb (L114-L116); fixed by 11f6c9132e0d (24 Nov 2026), first in tag 48.6-1.
- qubes-core-admin v4.3.53 dvmtemplate.py get_feat_preload_max(): for the default disposable template the global
  (dom0) value is used when set (L607-L623).
- QubesOS/qubes-issues#11264 (open, not ours): "Whonix preloaded disposables: privleapd killed by its watchdog on unpause".

## Not in scope of the pages
- The forum reply draft is for the user to post; it is not published or linked.
