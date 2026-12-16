# EXP-U50-01: plan (round 5)

Written by anthropic/claude-opus-5-5 on 15 Dec 2026 (lane run 9; the writer gate found no Fable model, see family.note). It keeps the round-4 choice (C) and corrects what round 4 found wrong in the descriptions. The round-3 plan by Claude Fable 5.2 (option G) stays as PLAN-round3.md.

## Problem

A qube's override-redirect popup can stay above the dom0 qrexec confirmation prompt while the prompt keeps the keyboard focus. The prompt accepts Enter one second after it got focus, so the user's next Enter approves the preselected target of an `ask default_target=` rule without the user seeing the prompt.

## Security grounds (D4.1)

- Attacker: a compromised qube that can show windows. It needs no window open beforehand, and the popup needs no root in the qube.
- Boundary: the user's decision in the dom0 confirmation prompt that guards a qrexec call from that qube. The device-attach prompt subclasses the same window class (source read, not run).
- Precondition and how common: an `ask` rule with `default_target=` for a call the qube can make, and one Enter at least 1 s after the prompt took focus, with no other key typed first. Installs with sys-usb ship `qubes.InputMouse * sys-usb dom0 ask default_target=dom0`. sys-usb can make that call at any time, and the approved call passes its mouse input to dom0. Whonix ships three `@tag:anon-vm` rules with `default_target=@dispvm`. qvm-copy and qvm-open-in-vm ask without a preselected target by default, so Enter does nothing there.
- Visible cue: the popup has the qube's border colour, which is unusual from sys-usb.
- Shown: run 2 below (stock packages, real prompt, Xfce). KDE Plasma 6.4 X11 (EXP-U65 live approvals): 10/10 when KWin gave the prompt focus (first prompt after the agent started, or a second prompt right after the user approved the first in view), 0/5 when KWin only marked the prompt as demanding attention. Denying the first prompt also focuses the second one, from the verifier's GTK focus check, not from approvals.
- Tag `[sec:mid]`, in the queue item only: not high, since the user must press Enter and the effect is what one rule allows; not low, since the sys-usb rule ships by default.

## Options

- G, qubes-gui-daemon: keep a qube's override-redirect windows below an active dom0 keep-above window, at popup map and when such a dom0 window appears. A narrower version of the proposal on #6768 (no fullscreen case). Limit, from the source and not tested: xfwm4 and KWin map a new prompt below a popup already shown, so the qube's own qubes-guid must react to the prompt, and it reads each message body with a blocking read, so a qube with root can stall it with half a message. It still holds against unprivileged processes in the qube. X11-level, so not tied to one window manager.
- P, qrexec-policy-agent: while the prompt is shown, restart its one-second wait whenever a qube window covers it, so Enter works only after a full uncovered second. Needs the agent to follow X stacking changes (X11-only code in a package that also installs in qubes), covers only prompts built on the agent's confirmation window, not the menus #6768 covers, and leaves the prompt hidden. Untested. A check only at the key press is weaker and not proposed.
- C: one comment on #6768 with the grounds, the fresh result, the workaround, G and P with their limits, and a direct question which layer should own it. No code.
- Not proposed: removing Enter or the default button (keyboard use; Tab and Space would still approve unseen); a longer wait (the popup can stay as long as it wants); the window manager or non-blocking reads in qubes-guid (named in the question only).

## Maintainers' preference (evidence)

- #881, marmarek's issue text: "Please either ask for details or propose a design before starting serious work on this." His 2016-11-11 comment moves a protection out of gui-daemon because "VM could avoid this" there. https://github.com/QubesOS/qubes-issues/issues/881
- #6768, marmarek 2021-07-31 on DemiMarie's plan: "Generally, I think it is a good idea, we do similar thing already to avoid popping above a screen locker." No design or PR since; last comment ben-grande, 2026-02-06. https://github.com/QubesOS/qubes-issues/issues/6768
- #7085, marmarek: "I don't want this check to be too complex, or too slow to compute".
- Council: in rounds 3 and 4, Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon chose C; Gemini 4 Carbon (round 3) argued for G as a partial fix.

## Decision: C

G doesn't stop the attacker this item names, and P adds X11 code to the agent, which is marmarek's call. #881 asks for this design question first. KDE: the comment gives the KDE result and says both designs are X11 changes that don't depend on the window manager, neither tested. Our PRs, the prototypes and the paused-daemon trial stay out.

## The comment: what goes where

Visible: the point (no code names), the grounds with the sys-usb rule, the fresh result in one sentence plus the KDE result with the cases where KWin focused the prompt, and the proof link, the workaround with the restart and its side effect, G and P with their limits, one direct question. One fold: per-trial lines of run 2 with visibility, focus and outcome kept apart, and the package versions. Proof folder: README, run 2 and run 1 data with full-screen captures, the KDE data, the test scripts. Last line: `Written with AI assistance (<steps and models>).` Left out: lab, host and lane names, KSM.

## Reproduction (run 2, r9)

Stock packages on a shared Qubes OS 4.3.2 lab (KVM; dom0 KSM off, host KSM on, which doesn't affect stacking or focus), under the lab's /root/e2e/LOCK and LOCK.display; both bare-metal hosts were locked by other jobs (NOTES.md). Qubes untrusted-test (fedora-44-xfce) and vault-test (debian-13-xfce), no netvm, rule `qubes.Filecopy * untrusted-test @default ask default_target=vault-test`. The lab session had no GUI launcher running, so the script starts the GUI daemon of untrusted-test with `qvm-start-daemon untrusted-test` and logs it. Popup shown before the call or right after the prompt took focus, 5 trials each; the dom0 checker presses Enter 1.4 s after focus and records coverage, focus, a full-screen capture, the policy decision and the file in vault-test. Arm 2: the same after `gui-override-redirect disabled` and a restart of the qube. The outcome is read before any cleanup. Run 1 (r8, bare metal, KSM off) is kept in the proof for its stock result.
