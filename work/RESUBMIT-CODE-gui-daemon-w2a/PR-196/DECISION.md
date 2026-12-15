# QubesOS/qubes-gui-daemon#196: decision

Decision: withdraw (close the PR with one short comment, push nothing), unless the council shows the maintainers would rather keep it (PLAN.md options A and B). Written by Claude Opus 5.5 (writer while Fable 5.2 is unavailable, 15 Dec rule), 2026-12-15.

## Thread state

Open, one commit (bd2b839c on `main` 4d8c2519), no review, no comment, no label (snapshot 2026-12-15T13:08:50Z). Linked issue QubesOS/qubes-issues#11356, opened by us on 10 Dec from code analysis, labelled `P: minor`, `needs diagnosis`, `pr submitted`, `C: gui-virtualization`, `affects-4.3`, no comment. The commit carries a `Co-authored-by: sisyphus-dev-ai` trailer. Patch author by the attribution record: Claude Opus 5.5.

## What the bug is

`update_work_area()` reads `_NET_WORKAREA` starting at `_NET_CURRENT_DESKTOP * 4`. If the current desktop points past the end of the property, the X server answers `BadValue`; `x11_error_handler()` ignores only `BadWindow` races, so `qubes-guid` exits and the qube's windows disappear. The function already keeps the old work area for a short or malformed `_NET_WORKAREA`, but this case doesn't reach that path.

## Who can hit it

Nobody is known to. The old proof and the issue produced the state only with `xprop -root -set` from a dom0 X client. xfwm4 4.18 (the default) kept the two properties consistent while changing the number of workspaces (5 of 5 tries). i3 deletes `_NET_WORKAREA` (`ewmh_update_workarea()`), and awesome doesn't set it, so for them the "no _NET_WORKAREA" fallback applies and no request fails. KDE's window manager was not tried. No user has reported it; the issue's own text says "I do not know which window managers hit this in practice".

## Why withdraw

- C0.2: a non-security bug found by code analysis stays in the tracker (marmarek, qubes-devel msg06016).
- C0.4: without a window manager that produces the state, this is a theoretical fix; marmarek closing our qubes-vmm-xen#230 on 11 Dec: "please do not open minor pull request, as you are basically doing denial of service on our review" (https://github.com/QubesOS/qubes-vmm-xen/pull/230).
- The user's decision of 14 Dec stops non-security submissions; closing a PR is not a submission.
- The issue stays open with its reproducer and the cause, so it can be picked up if a window manager is found that does this.

## Why not keep

The code is correct and close to the smallest form of its approach (read from offset 0 and index the current desktop's entry: 21 insertions, 11 deletions, 7 of them a comment). It is what I would write if the change should exist; it is options A and B in PLAN.md and the fallback if the council shows the maintainers want it.

## Size

`git diff --shortstat origin/main`: head 1 file, 21 insertions, 11 deletions; withdrawal: no diff.
