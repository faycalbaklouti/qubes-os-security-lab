# Plan: QubesOS/qubes-gui-daemon#196 (_NET_WORKAREA), rework of 16 Dec 2026

Author: Claude Opus 5.5 (this lane's writer while Fable 5.2 is constrained).

## Problem

`update_work_area()` reads `_NET_WORKAREA` at offset `_NET_CURRENT_DESKTOP * 4`. If the current desktop points past the end of the property, the X server answers `BadValue`, `x11_error_handler()` treats it as fatal, and `qubes-guid` exits, so all of that qube's windows disappear. The function already keeps the old work area for an unusable `_NET_WORKAREA` ("window manager bug?"), but this case never reaches it. Reported by us from code analysis (QubesOS/qubes-issues#11356, P: minor); no window manager we tried produces the state (xfwm4 4.18 kept the two properties consistent 5 of 5 times; i3 deletes the property, awesome doesn't set it).

## Options

- A. Keep the code (bd2b839c, 21+ 11-): read from offset 0 up to the current desktop's entry, index that entry, and take the existing keep-the-old-values path when the property is shorter. New commit message: no `Co-authored-by` trailer, the repository's `xside:` prefix.
- B. Ignore `BadValue` in `x11_error_handler()` for this request. A global error-handler change for one call site; it would also hide real `BadValue` errors elsewhere.
- C. Withdraw (C0.2/C0.4: found by code analysis, no known window manager produces it).

## Trade-offs

- A changes one function; 7 of its added lines are the comment that says why the read starts at 0. The rename `scratch[...]` → `work_area[...]` is needed because `scratch` must stay the pointer passed to `XFree()`.
- C leaves a fatal exit on a state that a window manager bug can produce; the issue would stay open with the reproducer.
- The 16 Dec rule asks for every submitted PR to be brought to the standard, not withdrawn; withdrawal stays the orchestrator's call.

## What the maintainers would prefer

A over B: marmarek asks for the fix in the owner and for distinct conditions per error ([#180]: "This should get separate condition, to have accurate error message"); the existing "window manager bug?" message is exactly this function's path for a bad property. Between A and C there is no maintainer statement; I recommend A because the code is already small and reviewed by nobody yet.

## Tests and commits

No C test harness, so no test commit. The tree equals the PR head (be36f272), so the earlier proof applies: on Qubes OS 4.3.2 on real hardware (KSM off), `main` exits with `BadValue` in `X_GetProperty` on a nested X screen with a one-entry `_NET_WORKAREA` and current desktop 2, the branch keeps running with "Using old values"; on the real xfwm4 session switching the 4 workspaces keeps qubes-guid running and a maximized window stops at the panel. No new run. Builds with -Werror (0 warnings, this lane).

## Text

- First: qubes-guid exits and the qube's windows disappear when the two root properties disagree.
- Visible: cause and fix, two short paragraphs; the limit that no shipped window manager was seen producing it.
- Bold Testing fold, one decisive trace fold. `Fixes QubesOS/qubes-issues#11356`. Kind `[bug:low]`.
- Title: `xside: read _NET_WORKAREA from its start [bug:low]` (the commit subject).

## Choice

A for the patch, after round 1 (GPT 6.3 Astra: C for submission, A for the patch). Keeping the PR open or withdrawing it is the orchestrator's decision; the queue item says both councils recommend withdrawal. Added a run that checks the entry used on a nonzero desktop.
