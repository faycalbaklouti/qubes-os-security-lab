# FORUM-TB-FREEZE-20261218 lane notes

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication 2026-12-18T09:00Z
skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-18T14:13Z (session for the verifier's changes)
skills loaded: qubes-submission-council 2026-12-18T16:47Z, qubes-description-quality qubes-code-quality clear-human-communication 2026-12-18T17:09Z (third session, kit council round 4; the round-4 answers, the README disclosure sentence and the two CONTEXT-r4 fixes came before the 17:09Z load and were checked against the skills after it)
skills loaded: clear-human-communication qubes-description-quality qubes-submission-council qubes-code-quality 2026-12-18T19:06Z (fourth session, final forum reply: link fill, disclosure clause, reply council round 5)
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
- A3-preload-p60-1200 (1920x1200 dom0, no Tor): 10/10 ok; stray preload
  boots 10:13:38-10:13:55 (qvm-clone copied preload features).
- N1-net-preload-p60-1200 (Tor upstream via dom0 SOCKS bridge): 4/4 ok, but
  detection ran before sdwdate's first step in most runs (fixed: WAIT_SDWDATE).
- E2back (normal disposables, no Tor, clock stepped back 120 s at 1.2-12.4 s
  after launch): 18/18 ok (6 batches of 3); superseded first version (step at
  start): 3/3 ok.
- Facts from runs: with Tor, a fresh disposable's sdwdate steps the clock
  instantly at ~15 s uptime (undoing bootclockrandomization, +-180 s); in a
  preloaded one the step comes 10-40 s or more after unpause.
- gui-agent 4.3.21 (release4.3, what the reporter runs) starts Xorg only
  after the GUI daemon connects (get_xconf_and_run_x); main's "Delay
  connecting with gui-daemon until after starting Xorg" (61f1606) is not in
  4.3. qubes.StartApp has wait-for-session=1. So Tor Browser starts after X
  and the session in both normal and preloaded disposables.
- L1dbg-net-p720 (debug template, Tor, 4 preloads paused 727-828 s): 4/4 ok,
  normal windows; sdwdate stepped back 15-172 s 1-2 s after browser start.
- SUPERSEDED (artifact): M1, M3, M4, M7, M8 sent their extra layout with
  qvm-run without --pass-io, so qubes-set-monitor-layout read no lines and
  turned every output off (VM screen 64x64, 0 monitors; proven with a probe:
  Qubes' own call leaves 1920x1200, the stdin-less call leaves 64x64). Their
  510x130 windows (chrome only, zero content height, still responsive) show
  what Tor Browser does on a monitor-less screen, not a reporter scenario.
  Logs kept in logs/superseded-empty-layout. With --pass-io the same call
  gives 1920x1200 and WIDTH_MM 508 / HEIGHT_MM 317 as expected.
- Side observation (not investigated further): qubes-set-monitor-layout
  disables all outputs on empty input, and qvm-start-daemon's
  send_monitor_layout_all() passes a list to send_monitor_layout(), whose
  empty-layout guard only applies when layout is None.
- qvm-start-daemon sends physical size only as DPI-bucket values (96/150/
  200/300 dpi), e.g. '1920 1080 0 0 508 285' for any ~96 dpi monitor; a
  monitor without EDID size (this lab's VGA) sends none.
- Units with watchdogs (Whonix base): privleapd 10s, systemd-journald 3min,
  systemd-networkd 3min, systemd-udevd 3min, sdwdate 3h20min. Observed kills:
  privleapd in 2 of the 53 preloaded Whonix launches whose journal the
  detector read (the first 20 preloads ran a detector without that check, and
  the 4 Debian preloads have no privleapd); a 200 s pause check logged none
  (logs/watchdog-after-pause-200s.txt). The earlier line here that pauses over
  3 minutes kill journald/networkd/udevd was an inference and is withdrawn.
- gdb route checked 12:30Z: logs/gdb-healthy-main-thread.txt (symbolized
  main-thread stack, Tor Browser started via qubes.StartApp in a debug
  disposable). First attempt stopped: its lookup took another test's preload.
- Capture kit: URL filter added for non-address frame strings (page and
  extension URLs, data:, blob:, javascript:, file:); same output as before on
  the saved healthy profile. Replaced on 18 Dec afternoon by an allow-list
  (see below), since the verifier showed that this denylist leaked.

## Verifier's changes (second session, from 14:13Z)

- Verdict "changes" from the Gemini 4 Neon verifier: 0 freezes confirmed (116
  counted launches from the raw logs, 20 more preloaded launches on the AMD
  host), 5 blocking and 6 non-blocking record and kit fixes.
- Counts rechecked from the published logs: preloaded 77 = Tor Browser 69 in
  Whonix 18 + 4 in Debian 13 + Firefox ESR 4; normal 39 Tor Browser in
  Whonix 18 (all through --hold: boot, wait for qrexec, then
  qubes.StartApp); Tor only in preloaded batches: 30 Tor Browser + 4 ESR;
  sdwdate back after start: 17/30 Tor Browser, 2/4 ESR; privleapd checked in
  53; bootclockrandomization recorded in 92 (58 forward, 34 back); setup
  checks: 2 ok, 1 detect-failed. 95 % bounds: 69 -> 4.3 %, 73 -> 4.1 %,
  30 -> 10 %.
- Gecko source read for the kit design: SIGUSR2 writes the parent profile in
  place from a background thread, then once more from the main thread after
  gathering child processes (platform.cpp profiler_dump_and_stop); JavaScript
  frame names are "name (file:line:col)[source]" or "file:line:col[source]".
- Kit rewritten (allow-list, cleanup trap with a 20 s window for the second
  write, completeness check, failure exits, report moved into place only on
  success, comm and zombie check, CPU deltas). Offline harness kit_test.py:
  first run 10/11, browser-exits failed (zombie kept comm firefox.real);
  fixed in is_browser, case passes.
- tbf_table.py: "deb" in dvm matched the sanitized ws-dvm-debug-* names;
  now an explicit DEBIAN_DVMS set; totals split by kind, browser and base;
  reproduces rates.md from the published logs.
- Kit council round 1 (GPT 6.3 Astra): 7 blocking points, all accepted
  (labels and function names by spelling, query coordinates, profiler left
  running on Ctrl+C, unchecked deletions, publishing through /tmp, symbolizer
  names, harness isolation). Fixed: function names dropped, 22 static labels
  from real profiles of this build, phase-tracked cleanup that stops an
  interrupted recording, staging under $HOME with mv -fT, basename pattern in
  the symbolizer, harness under an unused UID with a clean environment.
- Live reruns on perf2bm (fresh copy of whonix-workstation-18, no netvm):
  first one showed the profiler's own voluntary switches (+9,481 in 10 s on
  the spinning thread), so the kit measures in 5 s before it starts the
  profiler. Raw lab profile: 9 processes in the final file (the main-thread
  rewrite), 41 distinct frame names on the parent main thread, all
  resource:// JavaScript; it stays in the lab. Final kit
  e161cb7033fcd5e0fc38a9526d13592114da490ec6b57240877e34ae88219a00: healthy
  35.4 s, spin 34.7 s, both exit 0, Downloads empty; the watch logs show the
  file gone about 3 s and 2.5 s after it appeared.
- Last kit change: JS_FILE allowed an empty match only from (.*?); an empty
  frame name would have raised AttributeError.
- Kit council round 2 (GPT 6.3 Astra): 7 blocking points, all accepted and
  fixed (omni.ja provenance for JavaScript, DOTALL patterns, signals deferred
  around kill + phase, /proc/uptime window, checked deletions, one symbolizer
  name check, exact event sequences in the harness). 22 of 22 harness cases;
  three new cases failed on the round-2 version as they should.
- Kit council round 3, the last one allowed: 3 blocking points (folders kept
  in JavaScript paths, a clock subshell an interrupt could kill before the
  phase was recorded, unfiltered thread names). All three are fixed:
  file names only, now_cs without a subshell, thread names from a list of 55
  collected live (thread-names.sh). Library names now need a system or
  browser path, hex build IDs only, and main_status checks its write.
  Harness: 24 cases, including odd-thread-names and
  int-to-group-at-clock-read; all three new cases fail on the round-3
  version (usr1 usr2 usr2 for the clock case). Live on perf2bm: healthy
  35.5 s and spin 35.7 s, exit 0, Downloads empty; the final report code on
  the raw lab profile, in a disposable with the real omni.ja: 0 redacted,
  JavaScript frames as js:SessionStore.sys.mjs:7073:19.
- The fixes after round 3 had no review until the orchestrator wrote
  GRANT-ROUND-4 (16:44Z).

## Kit council round 4 (third session, from 16:45Z)

- Before the round: CONTEXT-r4.md promised the round-3 answers "copied
  below" without them (now appended) and named kit-test-on-previous-version.txt
  for the file round-4-inputs/ calls kit-test-on-round-3-version.txt (fixed
  there and in round-3/RESPONSES.md). The kit files were not touched.
- Round 4, same council.py call as round 3: GPT 6.3 Astra returned an empty
  answer after 101 s, so council.py gave the round to Gemini 4 Neon (actual
  gemini/gemini-4-neon, 496 s): RESULT clean, 0 blocking, verdict ready.
- Its 4 non-blocking points (library path checks, strict UTF-8 decoding of
  the profile, header comment wording, a file opened without `with` in the
  symbolizer) are answered in round-4/RESPONSES.md as follow-ups for a later
  revision: any change now would need a round 5, and none of them puts a path
  or folder in a report (library names are plain file names; bad bytes or JSON
  nulls make the kit fail closed: exit 1, profile deleted, no report).
- Tor Browser 16.0.4 tarball: all 18 `.so` files the browser loads are
  directly in Browser/; the only ones in subfolders are tor's
  (Browser/TorBrowser/Tor/, separate process).
- Ctrl+\ is no gap: bash ignores SIGQUIT in every shell (checked with bash
  5.2.21 and SIGQUIT at its default), so only the foreground child dies and
  the script goes on to its normal cleanup.
- The shipped kit is byte-identical to the round-4 files (1a0f9550...,
  631f0ccd..., d1b31948...), so no new live runs; the harness ran again on
  them and the proof folder was rebuilt from the published copy (tmp/fix was
  deleted after the last sync).

## Final forum reply (fourth session, from 19:02Z)

- Proof page published by the orchestrator at tracker commit 14cabb9b3; its
  README is byte-identical to proof-for-publish (8afe7346...). HTTP 200 at
  19:13:59Z. Both forums checked then: no reply from us yet.
- Reply: PROOF_URL filled with that URL (once), disclosure clause rewritten
  from the orchestrator's facts. The kit order behind it: first kit checked
  by the Gemini verifier (VERDICT.md 14:08Z), kit council rounds 1 to 3 by
  GPT 6.3 Astra (from 14:50Z), final kit by Gemini 4 Neon (round 4).
- qrexec wait of the 39 normal starts: 6.6 to 8.3 s, median 7.3 s (from the
  published logs); SUMMARY fixed in two places.
- style-check --kind comment --repo Whonix/forum: 0 FAIL, 1 WARN (S6 on the
  disclosure line, answered in SUMMARY).
- Reply council round 5 (GRANT-ROUND-5): GPT 6.3 Astra, clean, 11 cuts all
  rejected (outside the two granted changes; 3 dropped a fact). The reply is
  byte-identical to round-5/inputs/forum-reply.md (fc5fb231...). Council
  folder mirrored to the lab host with rsync -a, 68 files, hashes identical.
- qubes-core-admin fb2b66d8, get_feat_preload_max: the dom0 value applies
  only to the default disposable template and wins there.

## Reporter's onion repo

- Unreachable on 18 Dec ~09:55 UTC: HTTP 500 for git clone with and without
  .git (Tor bootstrapped 100 %).
