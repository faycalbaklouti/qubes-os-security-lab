# Fact list for the EXP-U50 tracker pages (D1.1), with sources and placement

Sources allowed by the brief: verdicts, fact lists, summaries, published proof pages, and upstream source. Abbreviations: FS = finder SUMMARY.md, FJ = finder findings.json, CC = finder covered-clean.md, VS = verifier SUMMARY.md, VJ = verifier verdicts.json, PR6768 = proof README of QubesOS__qubes-issues__6768-prompt-under-qube-popup (sha256 c12fa025), SRC = upstream source read in the lab clones on 17 Dec, LIVE = checked live on 17 Dec. Placement: A = advisory 91, N = audit notes, both = both, X = left out.

## Finding 1 (security, sec:mid)

1. A qube's override-redirect popup can cover the qrexec confirmation prompt while the prompt keeps the keyboard focus; the user's next Enter approves the call with the preselected target. [PR6768, VS] both
2. Precondition: an `ask` rule with `default_target=` for a call the qube can make; Enter at least one second after the prompt took focus, with nothing typed first. [PR6768] both
3. Run 2 (published): stock Qubes OS 4.3.2, Xfce, qubes-gui-daemon-4.3.20-1.fc41, qubes-core-qrexec-dom0-4.3.15-1.fc41, xfwm4-4.18.0-4.fc41, KVM virtual machine, KSM off in dom0 and on at the host; rule `qubes.Filecopy * untrusted-test @default ask default_target=vault-test`; stock: 10 of 10 fully covered, focused and approved (5 popup before the call, 5 after the prompt took focus). With `gui-override-redirect disabled`: 0 of 10 covered; popup first: prompt focused and visible, Enter approved 5 of 5 in plain view; popup after: the popup took the focus, 0 of 5 approved. Enter pressed 1.4 s after the focus. [PR6768] A (table), N (one line)
4. Run 1 (published): bare metal, same dom0 packages, KSM off: all 10 copies approved; 8 measured fully covered and focused at Enter; in 2 the checker crashed but the copies were approved. [PR6768] A
5. i3 and AwesomeWM in dom0, and a VNC GUI domain: every covered prompt was approved (finder: i3 3/3, AwesomeWM 3/3 with 84.5% covered, GUI domain 4/4); the second check audited those logs. Records not published. Counts left out: an earlier unreviewed re-read counted two i3 passes, so the pages give no per-desktop count. [FS, FJ, CC, VS] both, no counts
6. The shipped Whonix `qubes.OpenURL` rule: one Xfce run approved it and a new disposable started. Record not published. [FJ, FS] both, marked unpublished
7. KDE Plasma: advisory 90 covers it. [published] both
8. Second check, another model family, same bare-metal machine, plain test windows: a qube popup stayed above a dom0 keep-above window that kept the focus, in both map orders, with stock qubes-gui-daemon 4.3.20 and with a build of the open qubes-gui-daemon#193; with `gui-override-redirect disabled` the popup was a managed window below. Records not published. [VS, VJ] N
9. qubes-gui-daemon#201 (open): keeps qube popups below screen lockers it knows by name; the prompt is a managed window, so #201 doesn't cover it. [VS, SRC xside.c L3728-L3750] N
10. Managed qube windows (normal, dialog, fullscreen request, keep-above, a 98% popup turned managed) never covered the prompt but could take the focus. A click on a covered OK button lands on the popup. Typed letters reach a hidden prompt's Target field and make the target invalid. A rule without `default_target=` can't be approved by Enter. [FS, CC] N (clean table)
11. Guard: OK usable about one second after the prompt takes focus; earlier Enter and clicks ignored; key presses during the guard don't restart it, so with Enter about twice a second an uncovered prompt was approved 1.28 s after it appeared; qubes-issues#1166 chose this one-second guard. [CC] N
12. Workaround: `qvm-features <qube> gui-override-redirect disabled`, restart the qube; check `override_redirect = "disabled";` in `/var/run/qubes/guid-conf.<xid>`; menus and tooltips then open as normal windows; tested on Xfce only. [PR6768] A
13. Rules with a preselected target: sys-usb Salt state, mouse action `ask` by default -> `qubes.InputMouse * sys-usb dom0 ask default_target=dom0`; keyboard `deny` by default, `ask default_target=dom0` when set to ask [SRC sys-usb.sls e0836d54 L99-L121]; Whonix `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.StartApp` from `@tag:anon-vm` to `@dispvm` [SRC 80-whonix.policy cc2b3689 L35-L45]; Qubes Global Config writes `ask default_target=@adminvm` for USB input devices set to ask and `default_target=@dispvm` rules for disposable exceptions [SRC policy_rules.py 5c645d07 L220-L247, L404-L434; usb_devices.py, policy_exceptions_handler.py]; the device attachment prompt uses the same window class and preselects the qube when only one can take the device [SRC qubes_device_agent.py 5c645d07 L104; qubes-core-admin utils.py fb2b66d8 L234-L241]. No run made a call from sys-usb or a device-attachment prompt. A
14. Code: `FocusStealingHelper` keeps OK off for one second [SRC qrexec_policy_agent.py af105736 L304-L349, L539]; the prompt asks to stay above [L532]; qubes-guid restacks a new popup only below windows it recognises as screen lockers [SRC xside.c 4d8c2519 should_keep_on_top L3728, restack_windows L3762, handle_map L3818]; a newly mapped keep-above window goes below a popup already shown (run 2, popup before the call, 5 of 5 covered) [PR6768]. A
15. Upstream: qubes-issues#6768 "Forbid qube windows from overlaying trusted menus", open; DemiMarie's 2021 plan to forbid app qube windows from overlaying windows in the `_NET_WM_STATE_ABOVE` state; Marek: "Generally, I think it is a good idea, we do similar thing already to avoid popping above a screen locker." Nothing posted there by us (LIVE, 17 Dec: 10 comments, none ours). both
16. Tag: finder sec:low, second check sec:mid; advisory 90 uses sec:mid for the opt-in KDE case. Folder 02 because the default-install paths (sys-usb, Whonix) weren't shown end to end on published records and the user must press Enter at the right moment; QSB bar not met. both

## Finding 2 (not security, bug:low)

17. After xfwm4 restarts while the screen is locked (a crash that xfce4-session repairs, or `xfwm4 --replace`), the lock screen is no longer drawn and the display shows the desktop; keyboard and mouse stay grabbed by the locker. [FJ, VS] N
18. dom0: mean brightness 0.0 while locked, 83.4 after one xfwm4 restart, locker still active 10 s later; GUI domain: 0.0 to 77.5, VNC framebuffer identical to the root capture; control without a restart stays black. Second check: 0.0 to 76.1 after `xfwm4 --replace`, locker active. Records not published. [FJ, VS] N
19. Not security: no qube-triggered xfwm4 crash or restart is known, and input stays with the locker. [FJ, VS] N
20. Upstream class: FreeBSD bug 277351 (closed, not accepted) and xfwm4 issue 715 (open). [LIVE] N

## Clean checks and known items (N only, records not published unless linked)

21. Titles (long, fake `[vault]` prefix, RLO, Hebrew, bidi isolate): the real prefix stayed first on Xfce, i3 (also tabbed and stacked containers) and AwesomeWM (title bars and task list). [CC]
22. The #193 sequence (normal, minimise, unmap, map as popup): Xfce 5/5, the window stays inside its frame and covers 70.8% of the title bar (known: advisory 08, open PR #193); i3 0/5, it withdraws the window on unmap; AwesomeWM 0/5, the window ends as a popup inside the minimised frame, restoring not tested; GUI domain 5/5, 99.9% of the title bar. [CC]
23. Colour cues: coloured frames, borders or title bars on all three; i3's log has the colour parse errors of advisory 43. xfce4-panel task buttons show the qube's own title without the `[qube]` prefix, only the coloured icon marks the qube; long-standing behaviour, no item. [CC]
24. GUI domain: the stale-frame-extents sequence aborts that qube's qubes-guid (systemd-coredump); its windows vanish, nothing restarts it, only ABRT's generic "Oops!" says something failed; same abort as the published proof QubesOS__qubes-gui-daemon__stale-frame-extents-abort-and-move-loop. [CC, FS]
25. GUI domain clipboard: default policy pastes from the black to the red qube; a deny rule refuses it. [CC]
26. GUI domain lock screen with a qube re-mapping a popup once a second: no locked frame showed the popup, no key reached the qube, unlock works. Frame count left out (frame series not kept, per the earlier lane). [CC]
27. Window manager crash in the GUI domain: xfce4-session restarts xfwm4 in about 0.3 s and frames the windows again; while locked, finding 2. [FS, CC]

## Not covered (N)

28. KDE Plasma (separate audit, advisory 90); sys-gui-gpu (no GPU to pass through); a GUI domain created by Salt itself (built by hand to match `qvm.sys-gui-vnc`); Wayland; calls other than `qubes.Filecopy` and the Whonix `qubes.OpenURL` rule, in particular a call from sys-usb and a device attachment prompt; restoring AwesomeWM's minimised frame after the #193 sequence. [CC, FS]

## Versions and test levels (N)

29. Bare-metal dom0: Qubes OS 4.3.2, Xen 4.19.6, KSM off; packages as in 3 plus xfce4-screensaver-4.18.4-5.fc41; i3-4.25.1-1.fc41 with i3-settings-qubes-1.17-1.fc41 and awesome-4.3-15.fc41 from the Qubes dom0 repository, removed afterwards (package list identical before and after). Test qubes on fedora-44-xfce without network. [FS, CC]
30. VNC GUI domain on the same machine: a fedora-44-xfce clone with qubes-vm-guivm-4.3.9, qubes-gui-vnc-4.3.21, qubes-gui-daemon-4.3.20-1.fc44, qubes-core-qrexec-4.3.15-1.fc44, xfwm4-4.20.0-3.fc44, xfce4-screensaver-4.20.0-2.fc44. [FS, FJ, CC]
31. Second check: same machine; stock qubes-gui-daemon 4.3.20 and a build of PR #193 (4.4.0-1.gd193.fc41), stock package restored afterwards. [VS]

## Left out (X)

Lab host names, boot IDs, lane and audit IDs, test qube names except those printed in the published proof, the verifier's design notes for a fix (they belong to the #6768 thread), the half-message stall (code reading for the comment), popup sizes and stack indexes (records unpublished), and every count the brief's sources disagree on.
