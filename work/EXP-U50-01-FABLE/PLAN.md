# EXP-U50-01: plan (round 4)

Written by anthropic/claude-opus-5-5 on 15 Dec 2026 (lane run 8; the writer gate found no Fable model). It replaces the round-3 plan by Claude Fable 5.2 (option G, kept as `PLAN-round3.md`): its facts stay, its choice changes.

## Problem

A qube can keep an override-redirect window above the qrexec confirmation prompt in dom0 while the prompt has the keyboard focus. The prompt accepts Enter after one second of focus, so the user's next Enter confirms the pre-selected target of an `ask default_target=` rule although the user can't see the prompt.

## Security grounds and tag (D4.1, D4.2)

- Attacker: a compromised qube with a window on screen. An unprivileged process with the stock GUI agent is enough (verifier, bare metal).
- Boundary: the user's decision in dom0's confirmation prompt, which guards a qrexec call from that qube. The device-attach prompt reuses the same dialog class (`AttachmentConfirmationWindow`).
- Precondition: an `ask` rule with `default_target=` for a call the qube can make, and one Enter at least 1 s after the prompt took focus. Default installs with sys-usb write `qubes.InputMouse * sys-usb dom0 ask default_target=dom0` (`qvm/sys-usb.sls` at e0836d5, pillar default `ask`). That prompt appears when a USB mouse is connected, and sys-usb can start the call at any time. Whonix adds three `@tag:anon-vm` rules with `default_target=@dispvm` (a disposable starts). The prompts most users see (qvm-copy, qvm-open-in-vm) have no pre-selected target by default, so Enter does nothing there.
- Shown: finder, 20/20 Enter confirmations with the prompt fully covered (bare-metal 4.3.2, Xfce, stock packages). Verifier: the same stacking on stock qubes-gui-daemon 4.3.20 with the popup mapped before or after the prompt; `gui-override-redirect disabled` keeps the prompt on top. KDE Plasma 6.4.4 (KWin X11, nested lab): 10/10 when KWin focuses the prompt (first prompt after login, or a second prompt right after the user answers or denies the first), 0/5 when KWin keeps focus on the qube.
- Not DoS and not same-domain: a window of one qube decides an answer in dom0.
- `[sec:mid]`: not high, because the user must press a key and the effect is what one rule allows; not low, because the sys-usb rule ships by default and approving it lets sys-usb drive the dom0 pointer. A comment has no title tag; the tag goes into the queue item.

## Options

- G, qubes-gui-daemon: keep a qube's override-redirect windows below the active dom0 window that has `_NET_WM_STATE_ABOVE`, at popup map and when the active window changes (DemiMarie's plan on #6768). Limit: both Xfce and KWin stack a new prompt under a popup that is already mapped, so G must react to the prompt, in the qube's own qubes-guid. That daemon waits for a full message header and then reads the body with `read_data()`, which polls the vchan only (xside.c:5403, txrx-vchan.c:99-100 at 4d8c2519). A qube with root can send half a message and keep its daemon from handling X events. Source read, not run. One trial with the prototype installed and the qube's daemon paused from dom0 (lab-assisted, SIGSTOP) left the prompt covered and approved. Prototype: 84+/3- on top of our unreviewed #201.
- P, qubes-core-qrexec policy agent: the existing one-second focus guard also counts "a qube window covers the prompt", checked when Enter arrives. It holds whatever the qube's daemon does, but needs X stacking queries (python-xlib or Xlib code) in a GTK tool that also runs in a GUI domain; about 65 lines plus Xvfb tests.
- C: one comment on #6768 with the grounds, the evidence, the workaround, both designs with their limits, and a direct question which layer should own the fix. No code.
- Not pursued: removing Enter as a way to confirm (marmarek, #1166: "significant degradation of user experience"); a longer delay (the popup stays as long as it wants).

## Maintainers' preference (evidence)

- #881 (marmarek's GUI-protection issue, `security`, `P: major`): "Please either ask for details or propose a design before starting serious work on this." marmarek, 2016-11-11: "Having it in gui-daemon would work only when VM window is active - so VM could avoid this by hiding the window as @rustybird explained. So, better do it as xfce shortcut." He moves a protection out of the daemon when the qube can evade it there, which is G's limit. https://github.com/QubesOS/qubes-issues/issues/881
- #6768: DemiMarie's plan; marmarek: "Generally, I think it is a good idea, we do similar thing already to avoid popping above a screen locker." Direction agreed in 2021, no design since; last comment ben-grande, 6 Feb 2026, "Related: #5721" (read live 15 Dec 11:50 UTC). https://github.com/QubesOS/qubes-issues/issues/6768
- #7085: "I don't want this check to be too complex, or too slow to compute"; #4705: "do not break legitimate applications"; qubes-core-qrexec#232: "No, I won't accept qrexec-client linked with libsystemd" (new dependencies are his call).

## Decision: C

G doesn't stop the attacker this item names, and the round-3 critic who chose G agreed it holds only against processes without root. P isn't small, and adding X11 code to the agent is marmarek's call. #881 asks for exactly this kind of design question first. The prototype is not queued and the comment doesn't mention #201 or #193.

## The comment: what goes where

Visible, in this order: the point with the four grounds (sys-usb rule named, how often it appears), the result of the fresh run in one sentence with the proof link, the workaround `qvm-features <qube> gui-override-redirect disabled` (cheap for sys-usb, which rarely shows windows), the design point in two or three sentences (G needs the daemon to react when the prompt appears and a qube with root can stall it; P holds regardless but adds X11 stacking code to the agent), then one direct question. One fold: the reproduction commands and output of both arms. KDE: one clause visible, details in the proof folder. Last line: `Written with AI assistance (<steps and models>).` Left out: our PRs, the prototype, lab and qube names, KSM.

## Fresh reproduction (bare metal, KSM off, under /root/e2e/LOCK and LOCK.display)

Stock packages, versions recorded. Throwaway qubes work and vault (no netvm), rule `qubes.Filecopy * work @default ask default_target=vault`. In work: a GTK popup (override-redirect) over the screen centre, then `qvm-copy` of a small file. dom0 presses Enter 1.5 s after the prompt has focus. Observables: whole-screen capture just before Enter, stacking order, the policy daemon's log line, the file in vault. Arm 2: the same after `qvm-features work gui-override-redirect disabled`. Then remove both qubes and the rule, and log it in SWAP.log.
