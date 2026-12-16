# QubesOS/qubes-gui-daemon#196: decision

Decision: keep the code (written again in this lane, identical tree), new commit message. Kind `pr-revision` (the commit changes, the tree doesn't). Written by Claude Opus 5.5 in this lane, 16 Dec 2026.

## Thread state

Open, head `bd2b839cbe816bb15254ffb40c36cec220674ed1` (one commit on `main` 4d8c2519, with a `Co-authored-by: sisyphus-dev-ai` trailer), no comment, no review, no label (snapshot 2026-12-16T06:16:18Z). Nobody asked for a change, so no reply.

## What the bug is

`update_work_area()` requests `_NET_WORKAREA` at offset `_NET_CURRENT_DESKTOP * 4`. When the current desktop points past the end of the property, the X server answers `BadValue`, `x11_error_handler()` treats it as fatal, and `qubes-guid` exits: the qube's windows disappear. The function already keeps the old work area for an unusable property ("Invalid _NET_WORKAREA property (window manager bug?)"), but this case never reaches it.

## Owner note (C1.2)

1. Owner: `update_work_area()`, which reads the property and owns the fallback.
2. Existing helper: the existing "keep the old values" path, reused unchanged.
3. Sibling sites: `x11_error_handler()` is global; changing it would hide `BadValue` for every request (rejected in PLAN.md, option B).
4. Places changed: the `XGetWindowProperty()` call (offset 0, length up to the current entry), the size check, and the reads of the entry (`work_area` points into `scratch`, which must stay the pointer passed to `XFree()`).

C3.7: no new repeated expression.

## Why keep

The code is close to the smallest form of this approach. Of its 32 changed non-test lines (2 above the C3.1 mark), 7 are the comment that says why the read starts at 0, and most of the rest point the reads of the entry at `work_area[...]` instead of `scratch[...]`. It is what I would write.

## Should it exist

Found by code analysis (QubesOS/qubes-issues#11356, ours, `P: minor`); no shipped window manager was seen producing the state (xfwm4 4.18 kept the properties consistent; i3 deletes `_NET_WORKAREA`, awesome doesn't set it). Lane w2a recommended withdrawing it on 15 Dec under C0.2/C0.4. The user's rule of 16 Dec brings already submitted PRs to the current standard ("we want all already submitted brought to the same standard, no pacing on that"), and the brief lists #196, so this lane prepares it. Withdrawal stays the orchestrator's call.

## Code provenance and proof

Every changed line was written in this lane (Claude Opus 5.5, transcript on aws2). The tree, `be36f272f4bca0e947555bb4b0b7cc5b51994b6c`, equals the PR head's, so the published proof (`proofs/QubesOS__qubes-gui-daemon__196/`, tracker 552ea19c, run on Qubes OS 4.3.2 on real hardware with dom0 RPMs of `main` 4d8c251 and the PR head) applies unchanged. No new run.

## Size

`git diff --shortstat` against `main`: PR head 1 file, 21 insertions, 11 deletions; revision the same.

## Commit message

The `Co-authored-by` trailer goes, the subject takes this file's usual `xside:` prefix (12 commits since Dec 2024), and the issue line reads `Fixes QubesOS/qubes-issues#11356`.
