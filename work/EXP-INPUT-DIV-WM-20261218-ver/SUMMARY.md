# EXP-INPUT-DIV-WM-20261218-ver: adversarial verification of EXP-INPUT-DIV-WM-20261218

Verifier: Claude Opus 5.5 (whole lane). Finder: Gemini 4 Neon, with Gemini 4 Carbon on some turns. Both families are Google, so this is a true cross-family check.

| Finding | Verdict | Evidence tier | Proposed kind:priority | Where it should go | Proof folder |
|---|---|---|---|---|---|
| WM-01: in one qube, windows share one `_NET_WM_USER_TIME_WINDOW`, which breaks xfwm4 focus stealing prevention (FSP) for the 2nd+ window and after any window closes | **Confirmed** (mechanism and numbers) | Live bare metal, 2 hosts: finder on perf3bm, verifier on perf2bm (KSM off) + source on upstream main | `sec:low` (`bug:low` arguable, see VERDICT.md) | No new issue. Fix lane in qubes-gui-daemon, together with WM-02, referencing qubes-issues#9767. Orchestrator decides; nothing queued | `raw-logs/` (results.json, drive.log) |
| WM-02: a qube that hasn't had a click or keypress yet has no `_NET_WM_USER_TIME`, so xfwm4 FSP never checks it | **Confirmed**, downgraded on fix shape (the obvious fix breaks app launches from the menu) | Live bare metal, 2 hosts + source | `sec:low` (same reasoning) | Same fix lane as WM-01; needs a design note for maintainers. Nothing queued | `raw-logs/` |
| WM-03: stock Xfce gives focus to newly mapped qube windows (dom0, vault, behind qrexec prompt); i3/awesome same; `xfwm4.xml` "wrong channel" | **Refuted as new**: intended default, open as #9767, discussed by marmarek/HW42/marmarta in xfwm4 PR #20 and #9822. The **channel-name sub-finding is refuted** (xfconfd loads by file name and ignores `name`) | Live bare metal for the Xfce baseline (2/2 here) + source (xfconf 4.18.3). i3/awesome/KWin claims were not re-read by me | n/a (known design) | Tracker only | `raw-logs/source-excerpts.txt` |
| WM-04: clicking a qube tray icon leaves X focus on the docked icon (Xfce) | **Duplicate** of qubes-issues#10206; the same `xside.c:2000-2005` line was posted there by Atrate on 16 Dec | Source on main (line present); finder's live run not repeated | `bug:low` (non-security, needs a user click) | Tracker only (non-security; issue open) | n/a |
| WM-05: qube override-redirect popups stack above the open App Menu and `qui-devices` menu | **Duplicate** of open qubes-issues#6768, whose subject is exactly the app menu; we already commented there on 17 Dec | Source on main (`handle_map()` raises OR windows unless a screensaver is up); finder's live run not repeated | n/a (existing issue) | Nothing; covered by #6768 | n/a |

Queue items: none. No finding is both new and security-relevant at a level that justifies a public item before a fix lane exists. WM-01 and WM-02 are real but only weaken an opt-in xfwm4 setting that maintainers have called a convenience feature. VERDICT.md has the reasoning, the reproduction commands and the recommended fix-lane brief.

## Live run (perf2bm)

`boot_id e9a577f1-113b-43c8-89f9-a1968ce39ff8`, KSM `run=0`, `qubes-gui-daemon-4.3.20-1.fc41`, `xfwm4-4.18.0-4.fc41`, `xfce4-settings-qubes-4.2.5-1.fc41`. Run from 08:39:55Z to 08:43:52Z under `/root/e2e/LOCK` and `LOCK.display`. Throwaway qubes `e2e-wmver-att` (red, the attacker) and `e2e-wmver-vault` (black), both `fedora-44-xfce` with no netvm. In every trial the target window was active right before the attacker mapped its window (precondition held in 31/31 trials).

| Series (FSP = `prevent_focus_stealing`) | Focus taken by attacker |
|---|---|
| Stock (FSP off), fresh attacker vs dom0 terminal | 2/2 |
| FSP on, fresh attacker (never clicked) vs dom0 terminal | **5/5** (WM-02) |
| FSP on, attacker clicked once earlier, vs dom0 terminal | 0/5 (control) |
| FSP on, vault has V1+V2 open, user typing in V2 | **5/5** (WM-01, shadowing) |
| FSP on, same, user typing in V1 | 0/5 (control) |
| FSP on, same, user typing in dom0 terminal | 0/3 (control) |
| FSP on, vault V2 closed, user typing in V1 | **5/5** (WM-01, after close) |
| FSP on, after close, key typed after the map | 1/1, guest log `KEY 113` (the `q` typed for V1 reached the attacker qube) |

Cleanup: xfwm4 settings restored (`false`/`true`), both qubes removed (`qubes left: 0`), `rpm -V` clean, SWAP.log START/END lines written. No lab VM was started on aws.

## Model record

| Step | Model |
|---|---|
| Intake, source review (qubes-gui-daemon main `cd07ead`, xfwm4 4.18.0, xfconf 4.18.3), duplicate search | Claude Opus 5.5 |
| Live harness (`probe.py`, `drive.py`, test code only, no fix code) and bare-metal run | Claude Opus 5.5 |
| Verdicts, VERDICT.md, SUMMARY.md | Claude Opus 5.5 |
| Refusal fallback | none happened in this lane |

Finder lane (from its own SUMMARY): Gemini 4 Neon (main), Gemini 4 Carbon (some script drafting).

## Gaps

- WM-04 and WM-05 were not re-run live. They are duplicates of open issues, so a re-run wouldn't change where they go.
- The i3, AwesomeWM and KWin parts of WM-03 are the finder's source reading; I did not re-read those trees.
- GitHub data came from a few anonymous API calls (#9767, #8672, #9822, #6768, #10206 and xfwm4 PR #20); none hit the rate limit.
