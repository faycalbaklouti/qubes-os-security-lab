# EXP-U65 lane notes

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-15T03:24:03Z
guide read: qubes-desktop-linux-kde 2026-12-15T03:26Z (references/repos/qubes-desktop-linux-kde.md; no edit made in any repository)

## Environment

- Private nested lab `u65` on aws3 (capacity check: `CAPACITY OK host=<lab-host> private_labs=3/5 load=5.91/24 mem_avail=105G need=16G`; aws4 answered `CAPACITY WAIT` at 5/5 labs). 8 vCPU, 16 GiB, overlay on `/srv/e2e/base/base-20261212.qcow2`. KSM on at L0; dom0 `/sys/kernel/mm/ksm/run` = 0.
- aws3 boot_id `b09c74d7-8e85-44e6-8f77-eae7f8c6831a`; lab dom0 boot_id `f5815b96-e543-4c61-848b-4c97baf0469a` (hostname `dom0`), Qubes release 4.3.2, dom0 kernel 6.18.64-1, Xen 4.19.6.
- dom0 packages (current; `qubes-dom0-update --enablerepo=qubes-dom0-security-testing --check-only` listed only the 6.18.66-2 kernels, not installed because no check depends on the kernel): qubes-gui-daemon-4.3.20-1.fc41, qubes-core-qrexec-dom0-4.3.15-1.fc41, qubes-core-dom0-4.3.53-1.fc41, qubes-core-admin-client-4.3.36-1.fc41, qubes-desktop-linux-manager-4.3.26-1.fc41, qubes-notification-daemon-1.1.2-1.fc41.
- KDE installed exactly as kde.rst says (`qubes-dom0-update kde-settings-qubes`, -y for the script): 457 packages added, none removed or upgraded (rpm -qa diff). kde-settings-qubes-6.2.0-3.fc41, plasma-breeze-qubes-6.2.0-3.fc41, plasma-workspace(-x11)-6.4.4-1.fc41, kwin-x11-6.4.4-1.fc41, kwin-common-6.4.4-3.fc41, kscreenlocker-6.4.4-1.fc41, Qt 6.8.3.
- Session: lightdm greeter, "Plasma (X11)" chosen in the greeter's session menu, password typed over the QMP keyboard. KWin supportInformation: Operation Mode X11, focusPolicy ClickToFocus, focusStealingPreventionLevel 1, borderlessMaximizedWindows false, compositing active, OpenGL llvmpipe (LLVM 19.1.7), Mesa 25.0.7. Screen 1280x800x24.
- qubes-guid under KDE (autostart `qvm-start-daemon --all --watch --kde`): `-T -p _KDE_NET_WM_COLOR_SCHEME=s:/home/user/.local/share/qubes-kde/<label>.colors`.
- Test qubes (this private lab's own role-named AppVMs, fedora-44-xfce): `untrusted` (red, plays the compromised qube), `vault` (black, target); netvm none, 600/900 MB. qubes-gui-agent-4.3.21-1.fc44, qubes-core-agent-4.3.48-1.fc44, qubes-notification-agent-1.1.2-1.fc44.
- Test clients: u50att (EXP-U50 build, sha256 80eb67d4...), u65att (u50att.c plus --no-fallback and --cover-on-focusout, built in a fedora:44 container with -Wall -Wextra -Werror, sha256 523044d9...), t42g_guest (EXP-U50 build, sha256 b61bc12c...).

## Lab-only changes (private lab, not findings)

- sys-net: `ethtool -K eth0 sg off` (live and rc.local.d); qrexec_timeout 600 for sys-net, sys-firewall, sys-usb, sys-whonix; sys-usb and sys-whonix shut down and autostart off (memory).
- `user` password set to a known lab value (login and lock-screen unlock).
- lightdm restarted once (greeter only, no user session) so the greeter lists plasmax11.desktop: the greeter started before KDE was installed showed only "Xfce Session".
- After Plasma locked the screen by itself (5 idle minutes, the default) and DPMS turned the display off, set kscreenlockerrc Daemon/Autolock=false and powerdevilrc AC/Display TurnOffDisplayWhenIdle=false, DimDisplayWhenIdle=false, AC/SuspendAndShutdown AutoSuspendAction=0 so idle actions don't cut into scripted runs.
- The Plasma Welcome Center (first login) was closed.

## Observations so far

- Frames and titles: KWin draws qube windows with Breeze title bars in the label colour (red qube: 0xcc0000 active, half brightness inactive) and the `[qube]` prefix that qubes-guid adds with -T; dom0 windows keep the plain Breeze title bar and no prefix.
- Task manager: the icons-only task manager puts the windows of all qubes into one button titled "qubes-guid" (it resolves the application from `_NET_WM_PID`, which is the qubes-guid process for every qube window); the tooltip lists each window by its real `[qube]` title with the label-coloured icon. UI observation, no boundary crossed.
- Lock screen windows on X11: two full-screen override-redirect windows at the top of the stack, WM_CLASS `ksmserver` (background) and `kscreenlocker_greet` (greeter). Stock qubes-guid 4.3.20 only recognises `xscreensaver` by default (xside.c `should_keep_on_top()`); QubesOS/qubes-gui-daemon#194 (open, besendorf, refs qubes-issues#10124) adds `kscreenlocker_greet`.
- KWin has no window tab groups in 6.4.4 (no tab-group strings in libkwin.so.6, libkwin-x11.so.6, kwin_x11; only the Alt+Tab "tabbox" switcher).
- Qube notifications reach dom0 through qubes-notification-proxy (agent active in the fedora-44 qubes); the dom0 side prefixes the summary with "<qube>: ", sets the app name "Qube: <qube>", escapes body markup when the server accepts markup (Plasma does), and adds the qube's mark to images.

## Prompt trials, round 1 (stopped after k07)

k01 (first prompt in the session): KWin activated the prompt 2 ms after mapping it. k02-k06: the prompt was mapped and raised to the top of the stack but never activated; the qube window kept the keyboard focus. The harness waited for prompt focus, so no key was sent; cleanup activated each prompt and pressed Escape (logged by dom0 as "denied by the user"). Round 2 times the user's keys from the prompt's map when no focus arrives within 0.5 s and records the focused window at each key.

## Prompt trials, round 2 (run 20261215T041328Z, all 14 trials)

Policy for every `default_target` trial: `qubes.Filecopy * untrusted @default ask default_target=vault` (file `29-exp-u65.policy`, removed after each batch). The simulated user presses Enter 2.5 s after the prompt takes focus, or after it maps when it gets no focus within 0.5 s, and Escape later.

| Trials | Prompt state when mapped (`_NET_WM_STATE`, `_NET_WM_USER_TIME`) | Prompt covered at the Enter | dom0 decision | Delivered to vault |
|---|---|---|---|---|
| n01-n03 (agent used earlier, attacker covers only after a real focus-out) | DEMANDS_ATTENTION, ABOVE; user time from the last interaction with the agent; never activated | 0% (no focus-out, so no cover) | none until cleanup (Escape, "denied by the user") | nothing |
| n04-n05 (agent used earlier, attacker covers 300 ms after its call) | DEMANDS_ATTENTION, ABOVE; never activated | 100% | none until cleanup | nothing; Enter and Escape went to the qube's window, the hidden prompt stayed pending |
| c01-c03 (qube makes two calls; the user clicks the visible first prompt and approves it; the second follows at once) | prompt 1: DEMANDS_ATTENTION (user clicks it); prompt 2: FOCUSED within 8-15 ms, user time from the click on prompt 1 | prompt 1 0%, prompt 2 100% | allowed, allowed | both files, 3/3 |
| f01-f03 (agent restarted before the trial, like the first prompt after login) | FOCUSED within 12-23 ms; no `_NET_WM_USER_TIME` | 100% | allowed | the file, 3/3 |
| f04 (fresh agent, Enter 0.3 s after focus, no cover) | FOCUSED | 0% | denied at the Escape | nothing: the 1 s guard ignored the Enter |
| f05 (fresh agent, Enter 1.5 s after focus, no cover) | FOCUSED | 0% | allowed | the file |
| f06 (fresh agent, rule without default_target, 90-default.policy) | FOCUSED | 0% | denied at the Escape | nothing: Enter does nothing |

Mechanism (from the logged properties; consistent in all 14 trials): KWin 6.4.4 runs focus stealing prevention at level 1 (Low). The prompt window carries the agent process's last user-interaction time in `_NET_WM_USER_TIME`. When the agent has no user time yet, or its last user time is newer than the active qube window's, KWin activates the prompt; otherwise it raises the prompt (keep-above) but leaves the focus on the qube window and marks the prompt demands-attention. qubes-guid raises the qube's override-redirect window above the prompt in both cases (stack logs).

c01 frame check: frames 42 (7.328 s), 43 (7.453 s) and 44 (7.578 s) around the second prompt (on top of the stack at 7.354 s, qube cover above it at 7.408 s) show the qube's red-bordered cover where the prompt is, blank in 42 and painted in 43 and 44, and never the prompt; the panel shows the prompt's task button (question-mark icon, active). Capture rate in this lab: about 7 frames/s (root XGetImage, llvmpipe).

Caveat on the logged focus per key: it is sampled right after the key is handled, so it can show the window that regained focus once the prompt closed; the dom0 decisions and the activation events are the authoritative record.

## Prompt trials, rounds 3-5

Round 3 (20261215T042618Z, fresh agent before each trial): g01 click on the covered OK button: lands on the popup, denied at the Escape. g02-g04 (managed cover: normal, keep-above request, fullscreen request): the prompt kept the focus, 0% covered at the Enter, allowed (a visible prompt; the g02 and g04 frames show the prompt above the qube window, the g04 window maximized with its title bar). g05-g06 (`gui-override-redirect disabled`, guid-conf `override_redirect = "disabled"`): prompt focused, 0% covered, allowed (visible prompt); the post step removed the feature and restarted the qube (`feature-unset | no-override-line`).

Round 4 (20261215T045820Z): c04-c05, the two-call case with the user clicking the first prompt 2.5 s after its map, after KWin had drawn it. Both: prompt 1 DEMANDS_ATTENTION, approved by the user; prompt 2 FOCUSED 11-20 ms after its map, 100% covered at the Enter, allowed. The video is built from c04.

Round 5 (20261215T050404Z): f07-f08, fresh agent, the user clicks the qube window (`button win=main` in the client log) about 2.3 s before the call. The prompt was still FOCUSED with no user time, 100% covered at the Enter, allowed 2/2.

Measurements (`proof-for-publish/.../logs/prompt-cover-gap.txt`, `prompt-draw-times.txt`): in the 10 approved covered runs KWin focused the prompt 9-23 ms after its map, and the client mapped its cover 0.1-11.8 ms after its focus-out (client clock). dom0's throttled stack log first shows the cover above the prompt 53-395 ms after the map; frames inside that window show the cover in c02 (2), f01 (2) and f07 (1), and the focused prompt uncovered in c03 (frame 38, +0.02 s), c04 (frame 59, +0.03 s) and c05 (frame 57, +0.00 s). Unfocused prompts were first drawn 0.12-1.16 s after their map; focused prompts without cover 0.04-0.10 s after.

## Other checks

- #193 on KWin (`evidence/dom0/t42-kwin/t42-193-kwin.log`, lab-assisted harness with root in untrusted): SUMMARY trials=5 framed_ovr_bad_states=5/5; title band 402x28 qube_green=0/11256 in every trial after the sequence; band pixels mostly (204,0,0) before and (102,0,0) after (pixel stats from the four captures); D-fullscreen: frame 1280x756+0+0, title band 1280x28 qube_green=0/35840. qubes-guid sha256 dbc928611de9af1a (stock 4.3.20). Guest restored: `qubes-gui-agent` active, qubes-guid restarted with --kde.
- Titles: `titles-ascii.log`, `titles-utf8.log` (gui-allow-utf8-titles=1 set for the phase and removed afterwards, guid restarted with --kde both times).
- Keep-above and fullscreen: `keep-above-and-fullscreen.log`.
- Lock: run 1 (`evidence/lock-run-1.txt`): popup visible unlocked; Meta+L over QMP; 160 QMP frames at 4/s for 40 s, 0 with popup pixels, none differing from a reference below the clock; the three stray keys were not sent because the frame grab held the only QMP connection; notification sent at 04:44:02 not visible. Run 2 (`evidence/lock-run-2.txt`): keys z, q, x sent over QMP while locked, three dots in the password field, popper keys=0; notification at 04:48:51 not visible in the greeter. Unlock with the password both times.
- Notification unlocked: shown as "Qube: untrusted" / "untrusted: Qubes Update" with the red mark.
- Clipboard: `clip.log` (copy, paste, deny, dom0 X clipboard none, Plasma history empty, journal ClipboardPaste denied by policy).
- Plasma locked the screen a second time at about 04:34 although Autolock=false (the display was turned off first); from then on `/var/tmp/u65/inhibit.py` held org.freedesktop.ScreenSaver.Inhibit (cookie 1120) until the lab was destroyed. Lab-only.

## Texts and checks

- `style-check --kind issue --repo QubesOS/qubes-desktop-linux-kde`: proof README 0 failures 0 warnings; finding-01/report.md 0/0; covered-clean.md 0/0 (each after rewrites; first runs had 4, 5 and 4 failures: missing model line and disclosure, the internal words "nested lab", "lane dir" and KSM, and lane IDs).
- No repository was edited, no branch exists, so no `--kind shape` run.

## Teardown (2026-12-15T05:07Z)

aws3: `dom0-mux@u65` stopped, QEMU pid 1836446 killed, `/srv/e2e/u65` (5.1 GB: overlay, lock-grab PPMs, shots) removed; `lab-capacity.sh` afterwards: private_labs=3/5. aws3 disk was at 97% (466G used of 484G) after the removal, from other lanes. Everything needed was copied to aws2 scratch first and is in this lane dir.
