# Plan: QubesOS/qubes-gui-daemon#196 under the 14 Dec rules (author: Claude Opus 5.5)

## Problem

`qubes-guid` exits, and the qube's windows disappear, when dom0's `_NET_CURRENT_DESKTOP` points past the end of `_NET_WORKAREA`: `update_work_area()` asks for the property at an offset beyond its end, the X server answers `BadValue`, and `x11_error_handler()` treats that as fatal. Only a dom0 X client writing the two root properties by hand has produced that state; xfwm4 4.18 didn't (5 of 5 tries), i3 deletes `_NET_WORKAREA` and awesome doesn't set it, KDE was not tried.

## Current PR head (bd2b839c, 21+/11-)

Reads `_NET_WORKAREA` from offset 0 up to the current desktop's entry, sends a short property to the existing "Invalid _NET_WORKAREA property (window manager bug?)" path, which keeps the old work area, and indexes the current desktop's four values; a 7-line comment explains why.

## Options

A. Keep the head (new commit without the trailer). Correct and tested (bare-metal dom0 with xprop, Xvfb with ASan and UBSan, xfwm4 workspace switching), but it guards a state no known window manager produces.

B. As A with a two-line comment (about 16+/11-). Same trade-off.

C. Make `BadValue` on `X_GetProperty` non-fatal in `x11_error_handler()` and keep the old values when the request fails (about 7+/2-). Smaller, but it changes error handling for every property read in `qubes-guid`.

D. Withdraw: close the PR with one short comment; push nothing. QubesOS/qubes-issues#11356 stays open with its reproducer and cause.

## Choice and evidence

D. The 14 Dec rules ask first whether the change should exist (qubes-code-quality C0). C0.2 keeps a non-security bug found by code analysis in the tracker (marmarek, qubes-devel msg06016: "Please priority existing issues (things users reported as practical problems) over issues you (or your agent) find by code analysis"). C0.4 sends only bugs with user impact; marmarek, closing our qubes-vmm-xen#230 on 11 Dec: "please do not open minor pull request, as you are basically doing denial of service on our review" (https://github.com/QubesOS/qubes-vmm-xen/pull/230). In gui-daemon he asks for the case that produces a problem before taking a change for it (#172: "Do you have a test case for this?"), and the issue's label `needs diagnosis` asks the same. We have none beyond setting the properties by hand. The user stopped non-security submissions on 14 Dec; a withdrawal is not one.

Counterpoint I weighed: the existing "window manager bug?" paths show Marek wants `qubes-guid` to survive inconsistent window-manager properties, and ben prefers a PR for every issue. If the critics show with evidence that the maintainers would take it as it is, A is the fallback (same tree, new commit), with B's shorter comment only if a critic asks for it; C is rejected either way because it widens error handling for every property read.

## What the judge does for D

Re-read the PR and the issue (no change since 10 Dec expected), close the PR with one comment of one or two sentences written by the prose step from FACTS.md, leave the issue open, push nothing.
