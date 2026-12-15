# Plan: QubesOS/qubes-gui-daemon#201, keep or rewrite

## Problem

On Qubes OS 4.3, override-redirect windows that a qube maps (menus, tooltips, some notification popups) can be drawn above the xfce4-screensaver lock screen (QubesOS/qubes-issues#10465, a user report). `qubes-guid`'s guard doesn't recognize xfce4-screensaver by default, and `restack_windows()` stops searching at the qube's window, so a popup that is mapped again after it was moved below the locker is raised above it.

## Owner and places

- `restack_windows()` decides where an override-redirect window goes relative to keep-on-top windows; `handle_map()` is its only caller. `parse_cmdline()` sets the default screensaver list; `usage()` prints it, and the man page is generated from `--help`.
- The diff changes exactly those four places. `should_keep_on_top()`, which matches the names, is reused unchanged.

## Options

A. Keep both commits unchanged in code; reword the second commit's subject, which has 63 characters (limit 60). Tree stays `6ec1c6d2`.
B. Drop the move of the restack before `XMapWindow()` and keep only the full-stack search: 11 changed lines fewer (23 instead of 34), but a new popup is mapped above the locker until the restack request arrives after the `XQueryTree()` round trip.
C. Squash the two commits: they fix two independent causes, and the first one alone helps only xfce4-screensaver.
D. Also add other lockers to the default list (kscreenlocker_greet): QubesOS/qubes-gui-daemon#194 by another contributor already does that.

## Maintainers' preference, with evidence

- marmarek on https://github.com/QubesOS/qubes-issues/issues/10465: the VM-side windows above the locker come from "a hack that tries to moves them below, but that's reactive". The PR keeps that mechanism and makes it hold.
- Separate commits for separate changes: https://doc.qubes-os.org/en/latest/developer/code/source-code.html ("Never mix different changes into one commit!").
- Commit style: the repository guide, section 5 (13 of 35 merged non-version commits use unprefixed sentence case; bare `QubesOS/qubes-issues#N` is the usual issue line).

## Choice

A. Both commits keep their code; commit 2's subject becomes "Keep qube popups below the lock screen when they are mapped" (59 characters), and both commits end with the bare `QubesOS/qubes-issues#10465`.

## After round 1

Choice A confirmed (Neon: ready after non-blocking changes; GPT's one blocking point is answered by the proof's first-commit-only arm). New heads aecad5a and d75a63c on the same tree `6ec1c6d2`. Answers in `COUNCIL/RESUBMIT-gui-daemon-w2b-201/round-1/RESPONSES.md`.

## Verification

The code is unchanged, so the earlier end-to-end proof stays valid: a nested Qubes OS 4.3.2 lab, `qubes-gui-daemon` 4.3.20 with both commits as RPMs, the popup over the lock screen in 19/2841 (blank saver) and 150/2473 (animated) frames before, 0/3030 and 0/2769 after, normal behaviour unlocked. The shape round runs on the tree `6ec1c6d2`; `style-check --kind commit-msg` on both messages.
