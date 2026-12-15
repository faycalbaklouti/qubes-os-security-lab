# EXP-U50 summary: the ask prompt, other desktops and a GUI domain on a real X session

A qube can hide the qrexec confirmation prompt behind its own override-redirect popup, and the user's
next Enter then approves any `ask` rule that has `default_target=`. This works in dom0 with Xfce, i3 and
AwesomeWM and in a VNC GUI domain (20 of 20 runs, bare metal). It is the one security finding (EXP-U50-01,
proposed `[sec:low]`). The second finding is a non-security Xfce bug: after xfwm4 restarts while the
screen is locked, the lock screen is no longer drawn (EXP-U50-02, tracker note). Everything else held up
or matched known items; see covered-clean.md.

## Findings

| ID | What | Kind | Evidence | Disposition |
|---|---|---|---|---|
| EXP-U50-01 | A qube's override-redirect popup hides the qrexec prompt; the next Enter approves an `ask default_target=` rule, including the three rules `80-whonix.policy` ships for `anon-vm` qubes | security, proposed `[sec:low]` | live, bare metal: Xfce 10/10 (incl. the shipped Whonix `qubes.OpenURL` rule), i3 3/3, AwesomeWM 3/3, VNC GUI domain 4/4; video and frames | no fix proposed (design choice, #6768); not queued, since only verified fixes and owed replies are queued. If it goes public, the place is a comment on the open QubesOS/qubes-issues#6768, not a new issue |
| EXP-U50-02 | After an xfwm4 restart (a crash repaired by xfce4-session) while locked, the lock screen is not drawn and the display shows the desktop; input stays with the locker | bug, low, not security | live, bare metal, dom0 and GUI domain; root capture and VNC framebuffer identical | tracker note only; known upstream Xfce class (FreeBSD bug 277351, xfwm4 issue 715) |

Security grounds for EXP-U50-01 (first lines of finding-01/report.md): the attacker is any qube with a
window, using an ordinary user process; the boundary is the user's decision in a qrexec `ask` prompt; the
precondition is an `ask` rule with `default_target=` for a service the qube may call (opt-in, except the
shipped Whonix rules for `anon-vm` qubes) and the user pressing Enter while the qube's window is up;
shown: 20/20 approvals with the prompt covered, a file delivered to the target or a disposable started.

## Method 1: the prompt (dom0, Xfce)

Done on perf2bm under `/root/e2e/LOCK.display` (KSM off, boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`).
Windows of every kind were mapped around a `qvm-copy` that triggers the prompt: normal, override-redirect,
fullscreen request, dialog, keep-above, menu and tooltip types, and one 98% of the screen. Only
override-redirect windows can cover the prompt; managed ones stay below it but take the focus. The guard
was measured against keys: OK becomes sensitive 0.97-0.99 s after the prompt takes focus, earlier Enter
presses and clicks are ignored, and keys pressed during the guard do not restart it, so a user pressing
Enter about twice a second approves 1.28 s after the prompt appears (t17, no cover; the situation
#1166 accepted with the 1 s guard). The prompt took no input meant for another window except in that
case and in finding 01. Full tables: finding-01/report.md.

## Method 2: other desktops

i3 4.25.1 (with `i3-settings-qubes` 1.17) and AwesomeWM 4.3 were installed from the Qubes dom0
repository under `/root/e2e/LOCK` (25 new packages, no existing package replaced) and removed afterwards;
`rpm -qa` was identical before and after (logged in `/root/e2e/SWAP.log`). The per-desktop tables
(check, Xfce, this desktop) are in covered-clean.md. In short: finding 01 reproduces on both; the
qubes-gui-daemon#193 sequence leaves the window inside its frame on Xfce (5/5, 70.8% of the title bar)
but not on i3 (0/5, withdrawn on unmap) or AwesomeWM (0/5, the window stays in the iconified frame;
restoring it was not tested); the qube prefix stays first in titles with long, fake, RLO, Hebrew and
isolate titles, including i3's tabbed and stacked containers. KDE was not run: 318 extra dom0
packages (about 1 GiB), not a clean X11 install on a shared host.

## Method 3: GUI domain

The private lab could not be booted: aws4 and aws3 answered `CAPACITY WAIT` at every check (5/5 labs or
load above 24), and the standing shared labs had 1.4-3.3 GB free. Because the test needs no network, it
ran on the bare-metal host with throwaway qubes, as the capacity rule allows. The VNC GUI domain was built
by hand to match `qvm.sys-gui-vnc`: template clone of fedora-44-xfce plus `qubes-vm-guivm-4.3.9`,
`qubes-gui-vnc-4.3.21`, `xfce4-screensaver-4.20.0-2.fc44`, `qubes-gui-daemon-4.3.20-1.fc44` (from
security-testing, to match dom0; `current` has 4.3.18), services `lightdm`, `guivm`, `guivm-vnc`, no
network, label black. All 16 RPMs were signature-checked (`rpm -K`) and resolved against a copy of the
template's rpmdb before install. Deviations, all to leave the shared dom0 untouched: the
`template-gui.jinja` rules went into one policy file scoped to this GUI domain, plus an include file with
the same rights the state appends to `include/admin-local-rwx`; the GUI domain's own `guivm` was empty
(Salt: dom0) so no window opened on the shared display; lightdm autologin with a test password for the
lock screen (Salt: greeter login); no Qube Manager or widgets; `qvm-start-daemon` was restarted once by
hand after the policy was completed.

Results (details in covered-clean.md, proof folder `QubesOS__gui-domain__vnc-gui-domain-checks`):
finding 01 reproduces 4/4; the #193 sequence 5/5 (99.9% of the title bar covered); the
stale-frame-extents sequence from EXP-U22-01 aborts that qube's `qubes-guid` in the GUI domain; the
clipboard flow and a deny rule work as in dom0; an intact lock showed a re-mapped qube popup in 0 of 195
frames and passed no keys to the qube.

What a crash means for the user in a GUI domain: a `qubes-guid` crash removes one qube's windows without
saying which qube (only ABRT's generic "Oops!"), and nothing restarts it; the qube keeps running unseen.
A window-manager crash is repaired by xfce4-session in about 0.3 s (one black frame), but if the screen
was locked, the lock screen stays invisible until unlock (finding 02).

## Method 4: sys-gui-gpu

Not covered: no GPU to pass through on any lab host.

## Proof folders for publication

All under `proof-for-publish/` in this lane dir; lab host names removed, qube names explained in each
README:

| Folder | Content |
|---|---|
| `QubesOS__qubes-core-qrexec__prompt-hidden-by-qube-popup/` | finding 01: README, scripts, per-run logs, dom0 decisions for every run, four-desktop sheet, WebM video (r02, cursor and key captions drawn from the event log) |
| `xfce__xfce4-screensaver__lock-not-drawn-after-xfwm4-restart/` | finding 02: README, scripts, logs, every capture (tracker note) |
| `QubesOS__gui-domain__vnc-gui-domain-checks/` | the GUI-domain check set: README, set-up and test scripts, logs, captures |

Lane evidence (all runs, logs, selected frame series): `evidence/`.

## Duplicates and submissions

No earlier submission of ours covers either finding (`docs/submissions.md`, JUDGE-QUEUE items, claimed,
done and held; anonymous GitHub search of qubes-issues). Closest upstream items for finding 01:
QubesOS/qubes-issues#6768, #4705, #7085 (open), #1166 (closed 2019), #6347 (open). No item was queued.

## Hosts, versions and clean-up

- perf2bm dom0: Qubes OS 4.3.2, Xen 4.19.6, KSM off, `qubes-core-qrexec-dom0-4.3.15-1.fc41`,
  `qubes-gui-daemon-4.3.20-1.fc41`, `xfwm4-4.18.0-4.fc41`, `xfce4-screensaver-4.18.4-5.fc41`.
- Removed at the end: qubes `e2e-exp-u50-att`, `-vault`, `-dvm`, `-gui`, `-gtpl`; policy files
  `29-e2e-exp-u50-gui.policy`, `include/e2e-exp-u50-gui-local-rwx` (and the per-trial file and the
  test-only qrexec rule, removed after their runs); `/root/e2e/EXP-U50`, `/var/tmp/e2e-exp-u50`. Policy
  lint is clean. No dom0 package changed in the GUI-domain phase.
- dom0 session state: xfce4-screensaver was not running in dom0 when the lock comparison started; it was
  started for the test and stopped again. xfwm4 now runs under the session manager (pid 2068264) after the
  restart test; it had been started by hand when the i3/AwesomeWM pass restored Xfce. `rpm -V` shows an
  mtime-only change on `/etc/qubes-rpc/policy.RegisterArgument` that this lane did not touch.
- aws2 scratch: `/srv/lanes/EXP-U50/` keeps the work scripts and the full frame series (610 MB); the
  package caches, the template rpmdb copy and the container images `exp-u50-f44`, `exp-u50-t42g` were
  removed.
- No private nested lab was started.

## Models

All analysis, tests, scripts and text in this lane were done by Claude Opus 5.5 (`claude-opus-5-5`). No
patch was written, so the Fable 5.2 patch rule did not come into play.
