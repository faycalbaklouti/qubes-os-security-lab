# PLAN: QubesOS/qubes-gui-agent-windows#16 (code, commit and text)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-gui-agent-windows-2, 16 Dec 2026).

## Problem

A keypress message from the GUI daemon carries a 32-bit keycode. `HandleKeypress()` passes it to `SynthesizeKeycode()`, which indexes the 256-entry scancode and name tables without a check, so a keycode of 256 or more reads past them (a wrong key for 0x100, an access violation for a large value). The sender is the trusted GUI daemon, so this is defense in depth (omeg: "Input source is gui daemon, so the impact is limited. As defense in depth it's a good catch.").

## State of the PR

One commit dc8ae589 on master e32cf3a0, tree 28c40f81, +6 lines in `HandleKeypress()`. omeg asked for the check in `HandleKeypress()` ("to eliminate any other processing in case of invalid key code", review 6283644424); the head does that, and he approved it at 2026-12-10T16:19:48Z. Nothing since but our CI comment. The commit message was created in a Gemini 4 Carbon session (attribution.json), and the revision's writer is unrecorded.

Owner note (C1.2): (1) Owner: `HandleKeypress()`, where the message is read with `VchanReceiveBuffer()`. (2) Reused: `ARRAYSIZE()` (main.c:415, capture.c:95) on the table itself; both tables are `[256]` in xorg-keymap.h. Warn-and-ignore idiom of `HandleConfigure()` ("Ignoring invalid resolution") and `HandleServerData()` ("got unknown msg type %d, ignoring"). (3) Siblings: `HandleKeymapNotify()` indexes `g_X11ToVk` only with constant modifier indexes; `HandleButton()` warns on an unknown button. (4) Places changed: one block in `HandleKeypress()`.

## Code options

C1. Keep the approved code: written again in this session from master and omeg's review, it gives the same tree 28c40f81.
C2. Check in `SynthesizeKeycode()`: the first version; omeg asked to move it.
C3. Mask the keycode (`& 0xff`): turns a bad message into a different key; nobody asked for it.

Preferred: C1, by omeg's review and approval. The repository has no unit tests (guide section 3), so there is no test commit to split out.

## Commit options

M1. Keep commit dc8ae589 (signed, approved). But its message is Gemini-session text, mixes tenses ("passed ... indexes") and has five identifiers in one sentence.
M2. Same tree, new commit message written by prose_writer from FACTS.md, judge re-signs, force-push. A force-push may dismiss the approval; the tree he approved stays.

Preferred: M2. The rule says submitted text a Gemini model wrote gets a Claude rewrite, and the PR-15 rework in this repository did the same (message-only pr-revision). Subject: the repository's log is mostly unprefixed capitalized imperatives (82%; `gui-agent:` and `capture:` in 21% of the last 200); `vchan-handlers:` is not a prefix it uses. Title = subject + `[bug:low]`.

## Text options

T1. Visible: two or three sentences (what breaks, cause, the change), bold Testing and verification fold (three to five sentences: Wine harness with the real functions of each tree, three arms, results, not run in a live Windows qube, proof link), then two trace folds with the decisive lines (master: 0x100 sends scancode 0x58, 0x41414141 access violation; this branch: both ignored with the warning). No Fixes line (no issue).
T2. One-line body like PR #7. Too thin for a maintainer to see what was tested.

Preferred: T1; the guide says median 9.5 visible words for merged human PRs, so the visible part stays short and the evidence sits in folds.

## Kind

`[bug:low]` stays: trusted sender, the maintainer's own words; no security claim.

## Proof

The 15 Dec harness came from a lane with no transcript, so this lane re-runs it (three arms: master, head, head reverted) on aws2 and publishes the proof folder from this lane.

## Must keep working

Keycodes below 256 (0x26 -> scancode 0x1e, 0xff), CapsLock sync and Ctrl+Shift+Del: unchanged code paths for valid keycodes. Not run in a live Windows qube; the body says so.

## Choice (recorded after council round 1, 16 Dec 2026)

C1 (tree 28c40f81, written again in this session), M2 (new commit message by prose_writer, same tree, judge re-signs) and T1 revised as the critic proposed. The critic's blocking point on proof is accepted. This lane adds EWDK Release builds of master and of this tree (0 warnings each) and a live run in a throwaway Windows 11 qube on bare-metal Qubes OS 4.3.2, in three arms: stock, this PR, and master as the PR reverted. A test qubes-guid sends F12 as keycode 0x41414141, and each arm has observable regression typing (text before and after, CapsLock). Round-1 answers: COUNCIL/RESUBMIT-V3-gui-agent-windows-2-PR-16/round-1/RESPONSES.md.
