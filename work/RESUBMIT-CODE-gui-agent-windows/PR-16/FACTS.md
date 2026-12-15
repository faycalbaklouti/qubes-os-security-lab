# FACTS: QubesOS/qubes-gui-agent-windows#16 (D1 fact list for the prose step)

PR https://github.com/QubesOS/qubes-gui-agent-windows/pull/16, title `vchan-handlers: ignore keycodes outside the keymap tables [bug:low]` (keep it), branch `fix/keycode-bounds`, head `dc8ae589b996051196587172613a72ddc943ce24`, tree `28c40f8126bcf6c951ca34147380ec7ff86e199d`, base `master` `e32cf3a0`. The code stays; only the body is written again (D2.9: from these facts and the final diff, not from the current body). Placement hints: V visible, F folded, P proof page only, X leave out.

## Symptom (V; the first sentence names no function)
- A keypress message from the GUI daemon with a keycode of 256 or more makes the Windows GUI agent read past its keymap tables. With a large keycode the agent crashes. With keycode 256 it sends a wrong key.

## Who and when (V, one clause)
- Only a GUI daemon that sends such a keycode, which the stock one doesn't: X11 keycodes stop at 255. The GUI daemon is trusted, so this is defense in depth, as the maintainer said ("Input source is gui daemon, so the impact is limited. As defense in depth it's a good catch.", https://github.com/QubesOS/qubes-gui-agent-windows/pull/16#pullrequestreview-6283644424). No security claim.

## Cause (V, one sentence, at most two identifiers)
- The keypress handler passes the 32-bit keycode to the key synthesis, which indexes the 256-entry scancode and name tables without a check.

## The change (V in behaviour terms)
- `HandleKeypress()` ignores a keycode of 256 or more with a warning right after reading the message, before the CapsLock sync, the key synthesis and the Ctrl+Shift+Del check. Every keycode below 256 is processed as before.
- (X) Placement: the maintainer asked for the check in `HandleKeypress()` instead of the key synthesis. The diff shows it, so the text doesn't need to say it.

## Verification (V: one or two sentences plus the proof link; F: the outputs)
- Wine harness, three arms, 15 Dec. The agent's real keypress functions were copied verbatim from each tree and run under Wine 10.0 with the real keymap tables. Only the vchan read was replaced.
- `master`: keycode `0x41414141` gives an access violation, and `0x100` sends scancode `0x58` (read past the table). This head: both are ignored with `HandleKeypress: ignoring invalid keycode ...`, and nothing is sent. The head reverted: the `master` results again. Keycodes `0x26` (scancode `0x1e`) and `0xff` give the same output in all three arms.
- Proof page: PROOF_URL (the publisher replaces it with the permalink of proof-for-publish/QubesOS__qubes-gui-agent-windows__16). The three outputs are short enough to fold into the body verbatim, one `<details>` per arm.
- (F or P) GitLab CI on this head is red. The `r4.3:build:vm-win10` job hit a vchan timeout while copying files into the Windows build qube for core-agent-windows, before this component was built. Our comment of 14 Dec explains it: https://github.com/QubesOS/qubes-gui-agent-windows/pull/16#issuecomment-7687836398 . Leave it out of the body if that comment is enough.
- (X) The published Trace 49 Wine run of 10 Dec tested the first version of the patch, with the check in the key synthesis. Don't cite it as a test of this head. The current body's table can't be reused.
- (X) A live run on 12 Dec showed the crash on stock Qubes Windows Tools 4.3.0. A test build of the GUI daemon sent F12 as keycode 0x41414141, the agent logged `ErrUEF: Unhandled exception c0000005`, and the watchdog restarted it. That run is only in an unpublished lab log, so it can't be cited unless it gets published first.

## Limits (V: one sentence)
- The patched agent was not run in a live Windows qube: the harness replaces the GUI daemon side and doesn't exercise the CapsLock path for an invalid keycode.

## References (V)
- No issue on qubes-issues; there is no `Fixes` line.

## Kind and priority
- `[bug:low]`, as on the PR. Hardening against a malformed message from a trusted sender, with no security claim. The bug came from code analysis.

## Models (for the `Models used:` line; from the records, not memory)
- Finding and first verification: Gemini 4 Neon (fourth-pass hunt and hostile verification lanes of 2 Dec, per the attribution record, which bases this on advisory finding IDs and a ledger).
- Patch: first version by Claude Opus 5.5 (QWT lane of 4 Dec, attribution record; the commit itself was made on 10 Dec in a Gemini 4 Carbon orchestrator session). Moved into `HandleKeypress()` on 10 Dec by a session the records don't name. Re-derived on 15 Dec by Claude Opus 5.5 with a byte-identical tree.
- Verification: the three-arm Wine harness of 15 Dec by Claude Opus 5.5 (this lane).
- Review: council plan round by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. Shape round 2: see DECISION.md.
- Text: whoever the prose step uses. Write the line from the records at posting time.
