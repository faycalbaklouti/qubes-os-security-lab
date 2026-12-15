# REV-193-MARMAREK-A2: fact list for the PR text and the reply (D1.1), internal

Placement: V visible, T bold Testing and verification spoiler, F plain trace folds, P proof folder, X drop.

- V Symptom: a malicious qube can cover the title bar with the qube name, and the colored frame, of its own window, so it can draw a title bar naming another qube in their place.
- V Security grounds (D4.1): attacker: a malicious qube; controls: the GUI messages its agent sends to qubes-guid; boundary: the window decoration that dom0 draws to show which qube a window belongs to; precondition: default desktop with xfwm4, no user action (the qube can minimize its own window, or time map and unmap); shown on Qubes OS 4.3.2 (its window covered its own title bar).
- V Cause: qubes-guid accepts an override-redirect change of a window that the qube has unmapped, although the window manager can still hold it in a frame (xfwm4 keeps a minimized window framed) or frame it later (a MapRequest still pending).
- V Change: keep override-redirect unchanged also while the window is in a frame or a MapRequest from qubes-guid may still be pending, in `validate_override_redirect()` next to the mapped-window rule; such a window is mapped as a managed window. The pending request is tracked by its serial, so an older MapNotify can't clear it.
- V Behaviour changes (both measured): (1) a window withdrawn and mapped again with override-redirect at once, while the window manager still holds it, is mapped as a managed window; (2) after the user restores a window that the qube unmapped while it was minimized, the next remap of that window with override-redirect is managed. In both cases the remap after that is a popup again.
- T Where: built as shipped (RPMs of main and of the commit from the package spec, Fedora 41 container, make all with -Werror clean, black clean), installed in dom0 over the stock 4.3.20 packages, stock restored after each run with rpm -V clean. Bare-metal Qubes OS 4.3.2 for the xfwm4 counts (run A2-1); a Qubes OS 4.3.2 dom0 in a KVM virtual machine for the screenshots, the quick case, the must-keep list, main again and i3 (run A2-3).
- T Results table (3 rows): xfwm4 minimized 5/5 stock, 5/5 main, 0/5 commit; xfwm4 race 87/105, 88/105, 0/105; i3 race (A2-3) main ?/105, commit ?/105.
- T Behaviour changes with numbers: redundant map (A2-1): main popup 5/5 then popup 5/5; commit managed 5/5 then popup 5/5. Quick (A2-3): main: the window stayed unmapped on the root window 5/5, then popup 5/5; commit: ?.
- T Must-keep list with the qube's own agent (A2-3) on main and the commit: list and result.
- T Untested: KDE and other window managers, a GUI domain other than dom0. The commit cherry-picks cleanly onto release4.3 (0542143e).
- T Screenshot pair (A2-3): main and the commit, the minimized case after MSG_CONFIGURE to 0,0.
- T Proof link: <PROOF_URL>.
- F One fold per run: A2-1 summary lines (stock, main, commit, stock again); A2-3 (quick, main again, must-keep, i3); build and lint.
- P Full logs, qubes-guid -v -v logs, kit, screenshots, the earlier runs on another bare-metal host (runs 1-3) with their scope, the aborted run A2-2.
- X Lab host names, lane IDs, KSM, council rounds, earlier heads.
- V Trailers: `Fixes QubesOS/qubes-issues#11351`, `Models used: ...`, `Written with AI assistance.`

## Models (from the records)

- finding: Gemini 4 Carbon (RESUBMIT-ATTRIB/attribution.json, items QubesOS/qubes-gui-daemon#193 and qubes-issues#11351, session "Deep audit h03 gui-daemon C & X11", 1 Dec).
- verification: Claude Opus 5.5 (the first proof folder, lane L2-e2e-gui; the runs of REV-193-MARMAREK and of this lane); Claude Fable 5.2 and Gemini 4 Carbon reviewed the advisory placement (attribution.json).
- patch: Claude Opus 5.5 (REV-193-MARMAREK: all kept turns claude-opus-5-5 per its FACTS.md; this lane: the commit message rewording). The first version, 63761e0a, was by Gemini 4 Carbon (attribution.json, patch step); the revision keeps its pending-map idea and field name, written again.
- review: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (councils REV-193-MARMAREK rounds 1-5 and REV-193-MARMAREK-A2).
- text: Claude Opus 5.5 (this lane).
- not kept: one turn of REV-193-MARMAREK (15 Dec 14:34 UTC) ran on GPT 6.3 Astra as a refusal fallback and wrote nothing that is kept (its FACTS.md); its transcript is on a host that is unreachable since 19:59 UTC.
