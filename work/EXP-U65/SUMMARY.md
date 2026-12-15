# EXP-U65 summary: KDE Plasma in dom0 with qube windows

On KDE Plasma 6.4.4 in dom0, a qube can still hide the qrexec confirmation prompt behind its own
override-redirect popup and let the user's next Enter approve an `ask ... default_target=` rule
(EXP-U50-01), but only when KWin gives the prompt the keyboard focus. That happens for the first prompt
after the policy agent starts, and for a prompt that comes right after the user answered one, which a qube
can arrange by calling twice. Every other check from the Xfce set held up on KDE: the #193 framing
sequence covers 0% of the title bar, titles keep the real prefix, keep-above and fullscreen requests do
nothing a qube could use, the KDE locker showed no qube popup and took every key, and the clipboard works
as in dom0 with Xfce.

## Findings

| ID | What | Kind | Evidence | Disposition |
|---|---|---|---|---|
| EXP-U65-01 | KDE result for EXP-U50-01: the covered prompt is approved by Enter when KWin focuses it (10/10: first prompt after the agent starts 3/3, the same after the user clicked the qube window 2/2, the qube's second prompt right after the user answered its first 5/5), not when KWin keeps the focus on the qube window (0/5) | security, same as EXP-U50-01 (proposed `[sec:low]`, its verifier proposed `mid`) | live, Qubes OS 4.3.2 as a KVM guest (nested lab on aws3, KSM on at L0), real KDE install and Plasma X11 session, simulated user input; captures and a video | add to the record of EXP-U50-01, which belongs with QubesOS/qubes-issues#6768; not filed again; nothing queued (no fix, no reply owed) |

No other finding. Non-security observations, kept in `covered-clean.md` with no item: the task manager
groups the windows of all qubes under one "qubes-guid" button (related: closed QubesOS/qubes-issues#375,
open #6662); Plasma locks the screen after 5 idle minutes by default; a paste refused by policy gives no
notice; KWin draws an unfocused prompt 0.1-1.2 s late.

Security grounds for EXP-U65-01 (first lines of `finding-01/report.md`): the attacker is any qube with a
window, using an ordinary user process and the stock GUI agent. The boundary is the user's decision in a
qrexec `ask` prompt in dom0. The precondition is an `ask` rule with `default_target=` for a service the
qube may call (opt-in in general, shipped for `anon-vm` qubes in `80-whonix.policy`), the user pressing
Enter while the qube's window is up, and on KDE a prompt that KWin focuses. Shown: 10 of 10 approvals with
the prompt fully covered at the Enter press when KWin focused it, 0 of 5 when it did not.

## Xfce and KDE, check by check

| Check | Xfce (EXP-U50, bare metal) | KDE Plasma 6.4.4 (this lane) |
|---|---|---|
| Popup over the prompt, Enter approves a `default_target=` rule | 10/10 allowed, prompt fully covered | allowed only when KWin focuses the prompt: 10/10; 0/5 otherwise (the prompt is marked "demands attention", Enter goes to the qube window) |
| Guard, no-default rule, click on the covered OK button | hold | hold (f04, f06 and k01, g01) |
| Managed window from the qube instead of the popup | cannot cover, takes the focus | cannot cover, the prompt keeps the focus and stays visible (g02-g04) |
| Workaround `gui-override-redirect disabled` | prompt visible, 3/3 | prompt visible and focused, 2/2 (g05-g06) |
| qubes-gui-daemon#193 sequence | 5/5 override-redirect in the frame, 70.8% of the title bar covered | 5/5 override-redirect in the frame, 0% of the title bar covered |
| Fullscreen request after that sequence | title bar not covered | maximized, title bar kept |
| Fullscreen and keep-above requests from a normal qube window | not listed separately | fullscreen becomes maximize with the title bar; keep-above ignored; stays below an activated dom0 window |
| Long, fake, RLO, Hebrew and isolate titles | real prefix first | real prefix first in the title bar, task manager tooltip and Alt+Tab switcher |
| Window tabs | i3 tabbed and stacked: prefix first | KWin 6.4.4 has no window tabs; task manager groups qube windows under "qubes-guid", tooltip shows real titles |
| Qube colour | coloured frame | Breeze title bar in the label colour |
| Lock screen, qube re-maps a popup once a second | rare glimpses (QubesOS/qubes-issues#10465) | 0 of 160 locked frames; keys go to the password field, none to the qube |
| Qube notification | not run | "Qube: untrusted", summary prefixed, red mark; not shown on the lock screen |
| Clipboard copy, paste, deny rule | works, deny refuses (GUI domain) | works, deny refuses; dom0 X clipboard and Plasma clipboard history stay empty |

Per-check detail with evidence paths and code references: `covered-clean.md`.

## Method

- Private nested lab `u65` on aws3 (capacity check `CAPACITY OK ... private_labs=3/5`; aws4 answered
  `CAPACITY WAIT`, 5/5 labs), 8 vCPU, 16 GiB, overlay on the 12 Dec base image. dom0 was current; the
  security-testing check listed only the 6.18.66-2 kernels, not installed since no check depends on the
  kernel.
- KDE installed exactly as `kde.rst` says (`qubes-dom0-update kde-settings-qubes`): 457 packages added,
  none replaced. Logged in through the lightdm greeter's "Plasma (X11)" entry, the password typed over the
  virtual keyboard. KWin defaults: focus stealing prevention level 1, click to focus, OpenGL compositing
  on llvmpipe.
- The EXP-U50 harness was reused, with changes recorded in NOTES.md: the monitor finds clients inside KWin
  frames, times the user's keys from the prompt's map when no focus comes within 0.5 s, and logs each
  prompt's `_NET_WM_STATE` and `_NET_WM_USER_TIME`; the client got `--no-fallback` and
  `--cover-on-focusout`; the #193 measurement takes the top-level frame and counts only qube pixels in the
  title band; new scripts cover titles with Alt+Tab, keep-above, the lock screen and the clipboard.
- 33 prompt trials in five rounds, the #193 run (5 trials), two title phases, the keep-above run, two lock
  runs, one clipboard run and the notification check.
- Simulated user input: XTEST in the prompt and title runs; the virtual keyboard over QMP for the login,
  Meta+L, keys during the lock, the unlock password, Ctrl+Shift+C/V and Alt+Tab. Captures: root
  XGetImage at about 7 frames/s in the prompt runs, the QMP framebuffer elsewhere.
- Lab-only settings, all in NOTES.md: sys-net scatter-gather off and longer qrexec timeouts; sys-usb and
  sys-whonix off; a known password for `user`; one lightdm restart so the greeter listed Plasma; Plasma
  auto-lock and display power-off turned off, then a screen-saver inhibit after Plasma locked a second
  time.

## Duplicates checked

- `docs/submissions.md` (tracker `d0bc2bd`): nothing about KDE, KWin or Plasma. Our
  QubesOS/qubes-gui-daemon#193 and QubesOS/qubes-issues#11351 are the #193 sequence; KWin is not affected
  by it.
- JUDGE-QUEUE items, claimed, done, held: nothing for EXP-U50, EXP-U65 or #6768. IF9 (#201,
  xfce4-screensaver) and IF10 (#3437) are unrelated to KDE.
- GITHUB-SNAPSHOT (taken 2026-12-15T02:39:48Z): no KDE item of ours.
- Upstream, 3 anonymous API calls: QubesOS/qubes-gui-daemon#194 (open, by besendorf) adds
  `kscreenlocker_greet` to the screensaver list, for QubesOS/qubes-issues#10124. #6768 is where
  EXP-U50-01 belongs. #375 (closed) and #6662 (open) relate to the task manager grouping.

## For the orchestrator

1. Publish `proof-for-publish/QubesOS__qubes-desktop-linux-kde__kde-plasma-dom0-checks/` (README by
   Claude Opus 5.5, style-check clean). The video `media/qrexec-prompt-hidden-after-answered-prompt-kde-plasma.webm`
   (VP9, 1280x856, 10 s, 87 KB) needs `gh_attach.py` if a post uses it. The README links the EXP-U50
   folder `QubesOS__qubes-core-qrexec__prompt-hidden-by-qube-popup` as a sibling, so publish both or
   change that link.
2. When the EXP-U50-01 record or a comment on QubesOS/qubes-issues#6768 is written (writer brief in
   `EXP-U50-ver/writer-brief-EXP-U50-01.md`), add the KDE result: on KDE Plasma 6.4.4, KWin's focus
   stealing prevention stops the Enter approval unless the prompt gets the focus, which it does for the
   first prompt after login and right after the user answered a prompt; a qube reaches the second case by
   calling twice (10/10 and 0/5 above).
3. The #193 proof README lists KWin as not covered. The KWin result (5/5 override-redirect in the frame,
   0% of the title bar covered) can go into that record if it helps.
4. The verifier lane for this result (Gemini 4 Neon per the brief) has not run.
5. aws3's disk was at 97% (466 of 484 GB) after this lane removed its 5.1 GB, from other lanes.

## Hosts, versions and clean-up

- Lab dom0: Qubes OS 4.3.2, Xen 4.19.6, kernel 6.18.64-1, boot_id `f5815b96-e543-4c61-848b-4c97baf0469a`,
  dom0 KSM off, KSM on at L0. aws3 boot_id `b09c74d7-8e85-44e6-8f77-eae7f8c6831a`.
- `qubes-gui-daemon-4.3.20-1.fc41` (qubes-guid sha256 `dbc928611de9af1a...`),
  `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41`,
  `qubes-core-admin-client-4.3.36-1.fc41`, `kde-settings-qubes-6.2.0-3.fc41`,
  `plasma-workspace-x11-6.4.4-1.fc41`, `kwin-x11-6.4.4-1.fc41`, `kscreenlocker-6.4.4-1.fc41`, Qt 6.8.3.
  Qubes: `qubes-gui-agent-4.3.21-1.fc44`, `qubes-core-agent-4.3.48-1.fc44` (fedora-44-xfce).
- Removed: the whole private lab (`dom0-mux@u65` stopped, QEMU killed, `/srv/e2e/u65` deleted,
  `lab-capacity.sh` back at 3/5). No shared host or standing lab was used. On aws2, the full frame series
  of the prompt runs (about 160 MB) and the build container image `exp-u65-f44` were removed after the copy
  to this lane dir; the scratch dir keeps 17 MB of small scripts and logs.

## Models

| Step | Model |
|---|---|
| Finding (the KDE runs and their analysis) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Tests and scripts | Claude Opus 5.5; the reused EXP-U50 harness was also written by Claude Opus 5.5 |
| Text (proof README, finding report, covered-clean.md, NOTES.md, this summary) | Claude Opus 5.5 |
| Verification | not done yet (separate lane) |
| Patch | none |

Measured from the session transcript: 197 of 197 assistant messages by `anthropic/claude-opus-5-5`, and
the lane's `out.jsonl` names no other model. No refusal fallback answered any turn.

## Style checks

`style-check --kind issue --repo QubesOS/qubes-desktop-linux-kde` on the proof README,
`finding-01/report.md` and `covered-clean.md`: 0 failures and 0 warnings each, after rewrites. The first
runs had failures for a missing model line and disclosure line, for the words "nested lab", "lane dir"
and KSM outside a timing claim, and for lane IDs in the finding report. The remaining INFO items, which
are low-priority prompts (passives, heavy subjects), were read and left where the sentence is clear. No
repository was edited and no branch exists, so there was no `--kind shape` run. NOTES.md and this summary
are internal and were not run through the public-text checker.

## Files

- `SUMMARY.md`, `findings.json`, `covered-clean.md`, `NOTES.md`, `STATUS`
- `finding-01/`: `report.md`, `poc/` (client source, runner, trial lists, analysis scripts)
- `evidence/`: dom0 lane files (install log, package lists, KWin support information, setup logs, batch
  logs, #193 log and captures), lab-host captures and lock-frame counts, text logs of all 33 prompt trials
  with `analysis.txt` per round, selected frame series, the two lock-run records
- `media/`: the video, the four #193 captures and their crop sheet
- `proof-for-publish/QubesOS__qubes-desktop-linux-kde__kde-plasma-dom0-checks/`: README, scripts, logs,
  30 media files
