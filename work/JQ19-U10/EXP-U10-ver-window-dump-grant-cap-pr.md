# HELD: EXP-U10-ver-window-dump-grant-cap-pr (QubesOS/qubes-gui-daemon)

Judge lane: JQ19-U10, 2026-12-12. Decision: hold. Nothing posted. Proof stays published:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1e1282aa45a4a871ecf5efbc12aba4be0330183a/proofs/QubesOS__qubes-gui-daemon__window-dump-grant-cap/README.md

## Why held

1. Queue load. QubesOS/qubes-gui-daemon has 9 open, untriaged PRs from faycalbaklouti (#190, #191, #193,
   #195-#200; no maintainer comment or review on any of them as of 2026-12-12). This is the weaker of the
   two EXP-U10 gui-daemon items, so it goes behind the trayicon item in any future slot.
2. The headline impact is not demonstrated. The body leads with "exhaust dom0's entire Xen grant maptrack table ...
   blocking new grant mappings for other VMs", but the live run only showed 8,192 pages (32 MiB) mapped in Xorg
   and the cap reducing it to 4,096; full maptrack exhaustion was deliberately not triggered. That fails the claim
   bar (publish only what was demonstrated). It also is a DoS, which Qubes does not treat as a security bug, so
   `[sec:mid]` is wrong; `[bug:low]`/`[bug:mid]` pending a demonstrated cross-VM effect.
3. Design question for maintainers, not a fix to push. A new per-VM config knob (`max_grant_pages`, default
   131,072 pages = 262,144 PV maptrack entries) still lets 4 cooperating guests use the whole default table, so
   the right limit (per-VM cap, global cap, or `gnttab_max_maptrack_frames` sizing) is a maintainer decision.
   Per palainp/rule 7e this is better raised as a short issue than sent as issue-shaped code.
4. The ASan harness fold shows injected `ENOSPC` from `IOCTL_GNTDEV_MAP_GRANT_REF`, which the verification
   itself refuted as a real kernel behaviour; it would confuse reviewers. The genuine non-fatal-ioctl case
   (count > `xen_gntdev.limit` -> `EINVAL`, `err(1)`) only kills that guest's own qubes-guid, which is self-harm.

Code notes (main 4d8c251): overflow check `count > max || mapped > max - count` is correct; accounting is
released in `release_mapped_mfns()` and on the attach error path; no unused variables. Applies cleanly.

## Unblock criteria

- Maintainer triage of the existing qubes-gui-daemon batch, and the trayicon item going first.
- A throwaway-lab run (nested lab, never the shared dom0) that shows the cross-VM effect: one guest's windows
  using up maptrack and a second VM failing to map a window or a PV backend failing, with the exact error.
  Without that, file at most a short `Minor bug report` on qubes-issues asking which limit maintainers want,
  title ending `[bug:low]`, and attach the patch only if they ask.
- Drop the injected-ENOSPC harness fold from any future body.
