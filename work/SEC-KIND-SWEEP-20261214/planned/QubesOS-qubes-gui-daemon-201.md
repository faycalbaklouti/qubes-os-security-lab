# Planned retitle and security grounds: QubesOS/qubes-gui-daemon#201

- **Target URL:** https://github.com/QubesOS/qubes-gui-daemon/pull/201
- **Target ref:** `QubesOS/qubes-gui-daemon#201`
- **Old title:** `Keep VM popups below the xfce4-screensaver lock screen [bug:mid]`
- **New title:** `Keep VM popups below the xfce4-screensaver lock screen [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dff2dc43ef22e1e41af797f2f3702dfa9b8ccb81/proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/README.md
- **Root cause category:** `R5-optin-or-narrow-demoted`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("On Qubes OS 4.3, popup windows that a qube maps as override-redirect windows...")

```markdown
Security grounds: any compromised qube can map override-redirect windows over dom0's active xfce4-screensaver lock screen, breaking qubes-guid's lock-screen guard to spoof UI or show content while locked (keyboard input stays with the locker). Affects default Qubes OS 4.3 installs. Shown: on Qubes OS 4.3.2 (4.3.20-1), a popup appeared in 19/2841 blank and 150/2473 animated frames; 0 with this PR.
```

## Judge notes

OVERLAP WARNING: `JUDGE-QUEUE/items/TIGHTEN-POSTS-20261214-r13-QubesOS-qubes-gui-daemon-201.json` is pending as a body-only edit. Apply both cleanly in one combined pass (or apply the retitle + insert Security grounds on top of the tightened body so D6 word/length checks stay satisfied). 0 comments.
