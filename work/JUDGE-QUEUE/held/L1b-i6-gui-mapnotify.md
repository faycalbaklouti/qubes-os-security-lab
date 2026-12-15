# Held: L1b-i6-gui-mapnotify (judge lane JQ6-L1b, 12 Dec 2026)

Verdict: **held, not opened now**. The fix is right; the timing and value are not.

## Live checks (12 Dec 2026)
- `QubesOS/qubes-gui-daemon` main is still `4d8c2519` (2026-12-05). `process_xevent_mapnotify()` still declares
  `struct msg_map_info map_info;`, sets only `override_redirect`, and sends all 8 bytes. Unfixed.
- 23 open PRs; none touches these lines (closed #172 is about event buffering, unrelated). Not a duplicate.
- 9 of the open PRs are ours (#190 #191 #193 #195 #196 #197 #198 #199 #200), none reviewed yet.

## Why held
- Impact is small and only partly shown. A `qubes-guid` built from main sent `transient_for` = 0xbcb79b5a in 5/5
  MSG_MAP messages, but the shipped 4.3.20 package sent 0 in 10/10 runs (its machine code has the same unwritten
  slot). No secret or pointer value was shown to land there for real users. Priority judge view: `[bug:low]`, not
  `sec`.
- Test scope is honest but not the shipped path: L1b did not install a built RPM in dom0. It ran binaries built
  with the project Makefile in a Fedora 41 container, by hand, next to the stock daemon, with the stock
  daemon's arguments (bare-metal perf3bm, KSM off).
- With 9 unreviewed PRs of ours in this repo, a tenth low-impact one adds review load (ben: "Less PRs, but more
  quality"; marmarek on #230 about flooding).

## Proof
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be2b217d16c8034e13092e296e7d5425d28f157d/proofs/QubesOS__qubes-gui-daemon__mapnotify-map-info/README.md
Kit: `L1b-firewall-gui-builder/kits/i-6/` (commit `2afc158`, unsigned; `pr.md` is ready and clear).

## Unblock
Open it (signed, `[bug:low]`, PR body = kit `pr.md`, adding one line that the test binaries were not installed as
an RPM) when most of our open gui-daemon PRs are merged or closed, or when a maintainer asks for fixes in this
area. Before that, re-check main and rebuild against it.

Tracker note: advisory 23 now records this as ready but not opened (tracker commit f8f520d).
