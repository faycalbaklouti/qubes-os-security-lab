# FORUM-TB-FREEZE-20261218 lane notes

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication 2026-12-18T09:00Z
model: anthropic/claude-opus-5-5 (finder lane; Fable unavailable at start, see family.note)

## Environment (perf2bm, bare-metal Qubes OS 4.3.2, KSM off)

- dom0 boot_id e9a577f1-113b-43c8-89f9-a1968ce39ff8, hostname dom0, Xen 4.19.6-9,
  qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36, qubes-gui-daemon 4.3.20.
- dom0 screen: VGA-1, native modes 1024x768 and 1920x1200 only (the VGA chip
  rejects 1920x1080 modelines, normal and reduced blanking).
- Templates installed from signed local RPMs (templates-community key, EdDSA
  b8d0b898): whonix-workstation-18 4.3.0-202611111934, whonix-gateway-18
  4.3.0-202611100908. Logged in /root/e2e/SWAP.log.
- Copies: e2e-tbf-ws (template clone, kernel 6.18.64-1.fc41 like the reporter),
  e2e-tbf-gw (gateway AppVM, no upstream network), e2e-tbf-dvm (disposable
  template, netvm e2e-tbf-gw), e2e-tbf-ws-dbg + e2e-tbf-dbg-dvm (debug copies),
  e2e-tbf-ws1200 + e2e-tbf-dvm1200 (VM X server starts at 1920x1200).
- Tor Browser 16.0.4 (Firefox 153.9.0, BuildID 20261207140000, tag
  tor-browser-153.9.0esr-16.0-1-build2 a2bc39eae8c5) extracted to
  /var/cache/tb-binary/.tb/tor-browser as tb-updater would; signature checked
  against EF6E286DDA85EA2A4BA7DE684E2C6E8793298290. Template versions match the
  reporter: qubes-gui-agent and dummyqbs 4.3.21-1+deb13u1, Xorg 21.1.16.
- tb-updater 48.5-1 needs /var/cache/tb-binary/.cache/tb (created by a real
  tb-updater run); without it tb-updater-dispvm.service fails and preloading
  aborts at qubes.WaitForRunningSystem. Upstream fixed the remount in 11f6c91.
- Debug copy only: kernel.yama.ptrace_scope=1 (/etc/sysctl.d/99-tbf-debug-ptrace.conf),
  gdb 16.3, elfutils, xdotool, python3-xlib, Debian dbgsym for GLib/GTK/X11/XCB,
  Tor Browser debug symbols (gdb-indexed, found by build-id links in
  /usr/lib/debug/.build-id), RandR logger /etc/xdg/autostart/tbf-xprobe.desktop.

## Code facts

- Installed qubesd 4.3.53 pauses a preload as soon as qubes.WaitForRunningSystem
  succeeds (about 7 s after start); upstream main also waits for
  qubes.WaitForSession only with supported-feature.late-gui-daemon, which no
  template here has.
- qvm-start-daemon does not start qubes-guid for a preloaded disposable; it
  starts it when is_preload is reset on use, together with
  qubes.SetMonitorLayout. Until the daemon connects, gui-agent waits in
  libvchan_wait and processes no X events.
- The VM's Xorg starts at W=1920 H=1080 unless W/H are set (qubes-run-xorg).
- /etc/profile.d/qubes-gui.sh sets LIBGL_ALWAYS_SOFTWARE=1 and GDK_DEBUG only
  when the qubes service software-rendering is on (it is, by default).
- sdwdate.service: ConditionPathExists=!/run/qubes-service/no-sdwdate; its
  first success after boot sets the time instantly with date --set.
- Unpause: the guest TSC clock jumps by the pause length (qubes-issues#11264).

## Runs (all logs in logs/*.jsonl on perf2bm, copied to the lane dir)

- A-preload-p60 (1024x768 dom0, no Tor upstream): 9/9 ok.
- A2 mislabeled (screen change failed, really 1024x768): 1/1 ok.
- A3-preload-p60-1200 (1920x1200 dom0): running from 10:08 UTC; stray preload
  boots 10:13:38-10:13:55 (qvm-clone copied preload features).

## Reporter's onion repo

- Unreachable on 18 Dec ~09:55 UTC: HTTP 500 for git clone with and without
  .git (Tor bootstrapped 100 %).
