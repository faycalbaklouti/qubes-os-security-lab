# HELD: EXP-U10-ver-trayicon-bounded-pixmap-pr (QubesOS/qubes-gui-daemon)

Judge lane: JQ19-U10, 2026-12-12. Decision: hold. Nothing posted. Proof stays published:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a00bb3ab6b12a71acfd1c2b41c63be275ed00b23/proofs/QubesOS__qubes-gui-daemon__trayicon-bounded-pixmap/README.md

## Why held

1. Queue load. Live check on 2026-12-12: QubesOS/qubes-gui-daemon has 9 open PRs from faycalbaklouti
   (#190, #191, #193, #195, #196, #197, #198, #199, #200, opened 4-11 Dec). None has a maintainer comment or
   review yet. Adding a 10th (and 11th with the grant-cap item) before the existing batch is triaged is exactly
   the flood marmarek warned about on qubes-vmm-xen#230, and against ben's "Less PRs, but more quality".
2. Regression risk not covered end to end (rule 6a). The `handle_shmimage()` change from
   `!is_mapped && !is_docked` to `!is_mapped && is_docked < 2` drops every update while a tray icon waits for
   `XEMBED_EMBEDDED_NOTIFY`. The live run used a scripted tray owner on dom0 `Xorg :0`, not a real XFCE panel
   systray or KDE `xembedsniproxy`. It is unproven that the icon is repainted after embedding (Expose path) and
   that trays which never send EMBEDDED_NOTIFY still show icons. The planned body itself says "Not tested inside a
   full interactive XFCE/KDE login session".
3. Overstated kind. A compromised guest slowing dom0 Xorg is a DoS; Qubes does not treat guest-caused DoS as a
   security bug. Title should be `[bug:low]` (or `[bug:mid]` at most), not `[sec:mid]`. A guest can already make
   Xorg copy ~33 MiB per update through a normal full-screen window, so the extra amplification is real but modest.

The code itself reads correctly against main 4d8c251 (put_shm_image src x/y, w/h clamped before allocation,
`size_t` sizing, early return on empty region), and it applies cleanly.

## Unblock criteria (all needed)

- At least a few of the 9 open qubes-gui-daemon PRs get maintainer triage (merged, closed, or reviewed), or a
  maintainer asks for more GUI-daemon fixes.
- A live run with the patched `qubes-guid` in a real dom0 desktop session (XFCE panel systray at minimum, KDE
  if available): a real VM tray app (e.g. `nm-applet` or `blueman` in a VM) shows its icon right after start,
  after VM restart, and after a panel restart (`xfce4-panel -r`), with full-screen before/after screenshots.
- If submitted then: one PR, title `gui-daemon: size tray icon pixmaps to the update region [bug:low]`, the
  `is_docked < 2` hunk either kept with the real-panel proof above or split out, and at most two folds.
