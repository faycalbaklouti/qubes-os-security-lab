# i-6 qubes-gui-daemon: MapNotify sends 4 uninitialized dom0 stack bytes to the qube

Recommendation: **SUBMIT as a PR only** (no separate issue). Suggested title suffix `[bug:low]` (hardening;
4 bytes; the observed value looks like the low half of an address, but no use was shown).

## Facts (checked 2026-12-12)

- Upstream `QubesOS/qubes-gui-daemon` `main` = `4d8c2519ec7037d4cf7199404505418d343e401d`
  (2026-12-05, after marmarek's border-bypass and clipboard fixes). The bug is still there:
  `gui-daemon/xside.c:2823-2827` declares `struct msg_map_info map_info;`, sets only
  `override_redirect`, and `write_message()` sends all 8 bytes. `release4.3` has the same code; the
  fix cherry-picks cleanly.
- Not a duplicate: no open or closed issue/PR in QubesOS mentions `map_info` or this leak. None of
  the 23 open gui-daemon PRs (ours: #190 #191 #193 #195-#200) changes these lines. Merge check
  (`logs/merge-tree-open-prs.log`): our commit merges cleanly with #193 (which edits the same
  function, other lines) and every other open PR; the 8 PRs that conflict (#90 #115 #124 #136 #137
  #158 #159 #171) already conflict with `main` without our change.
- Reachability: the `else` branch runs when a VM window gets MapNotify while `is_mapped == 0`;
  in practice when a qube docks a tray icon (`MSG_DOCK`, XEmbed `XMapWindow`), which works in the
  default XFCE panel (systray plugin present, per the advisory's live dom0 check).
- Advisory ID note: the prompt calls this H03-02; the advisory body labels the MapNotify leak
  `H03-03` and the stale `_NET_FRAME_EXTENTS` item `H03-02`. Same bug either way.

## Evidence

Live, bare metal (perf3bm, Qubes 4.3.2, qubes-gui-daemon 4.3.20, real Xorg :0, KSM off): a throwaway qube docked a
tray icon 5 times per run; its GUI agent logged the bytes it received (LD_PRELOAD on libvchan_read). `qubes-guid`
built from `main` sent `transient_for` = 0xbcb79b5a in all 5 MSG_MAP (0x29b68b5a in an earlier run); the fix
build sent 0 (10/10); the installed Fedora package sent 0 (10/10) although its machine code has the same
unwritten slot (`stock-4.3.20-fc41-mapnotify-disasm.txt`). Normal windows and the tray icon worked in every run.
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be2b217d16c8034e13092e296e7d5425d28f157d/proofs/QubesOS__qubes-gui-daemon__mapnotify-map-info/README.md
Screenshots were taken but not published (no visible effect; an unrelated dialog from another lane was on screen).

### Harness tier (real source, real compiler)

`tests/build_and_disasm.sh` compiles the real `gui-daemon/xside.c` with the Makefile's own flags
(`-g -O2 -Wall -Wextra -Werror ...`, gcc 13.3.0, Qubes headers from qubes-gui-common `f8237f66`
and the lab's Fedora 41 vchan sysroot) and prints the code for lines 2823-2827, which gcc inlines
into `process_xevent_core`.

- Pre-fix (`logs/xside-o2-pre-fix.log`): `lea 0x28(%rsp),%rcx; mov $0x8,%r8d` passes the 8-byte
  buffer; the only store into it is `mov %eax,0x2c(%rsp)` (`override_redirect`). `0x28(%rsp)`
  (`transient_for`) is never written.
- Post-fix (`logs/xside-o2-post-fix.log`): `movl $0x0,0x28(%rsp)` added; compiles with `-Werror`
  (gcc does not warn on `{ 0 }`).
- Not done: MSan run of the whole daemon; an RPM install in dom0 (binaries were run by hand next to the stock one). The earlier lab MSan harness (extracted function) is in the tracker; not re-run here.

## Threat model

Attacker: a qube (any qube with GUI access). It learns 4 bytes of stack of its own `qubes-guid`
process in dom0 (or the GUI qube) per tray map event. That crosses the qube -> dom0 boundary as an
information leak, but no secret or ASLR value was shown to land there and there is no memory
corruption to chain with. Honest framing: hardening, same class as qubes-core-qubesdb#86, which
upstream merged with a `= { 0 }` initializer (the style used here).

## Separate verdicts for the other two parts of advisory 23 (not in this kit)

- Stale `_NET_FRAME_EXTENTS` (window placed 2 px left/over the panel after a decorated map/unmap,
  then override-redirect remap): still present on `main` (`xside.c:2094-2111` subtracts
  `frame_extents` without checking for a frame). 3 of 4 coloured borders stay visible. DO_NOT_SEND
  now: low impact, and marmarek just reworked this area (border-bypass merge 2026-12-05); if sent,
  it needs its own Xvfb/live screenshot evidence on current `main`.
- AudioVM microphone state (`qubesguidaemon/mic.py` trusts `audiovm.untrusted_qdb`
  `/audio-input-config/<vm>` and copies it to dom0 when `audiovm` switches back to dom0): still
  present on `main` (`mic.py:115`, `218-233`). Needs a non-default sys-audio and an admin switching
  `audiovm` back to dom0. Worth a separate ISSUE_ONLY review by a later lane (its patch is a design
  change: trusted attach state in dom0), not bundled with this one-liner.

## Files

`commit-msg.txt`, `pr.md` (live traces in <details>), `issue.md` (not planned), `patch/0001-gui-daemon-zero-initialize-map_info-sent-on-MapNotif.patch`,
`tests/build_and_disasm.sh`, `logs/xside-o2-pre-fix.log`, `logs/xside-o2-post-fix.log`,
`logs/merge-tree-open-prs.log`.
