# FACTS: QubesOS/qubes-gui-agent-windows#16 (fact list for the prose step)

PR https://github.com/QubesOS/qubes-gui-agent-windows/pull/16, branch `fix/keycode-bounds`, base `master` e32cf3a0. The code stays (tree 28c40f81, 1 file, +6 lines in `gui-agent/vchan-handlers.c`). The commit message, the title and the body are written again from these facts and the diff. Placement: V visible, T bold Testing and verification fold, F plain trace fold (decisive lines only), P proof page only, X leave out.

## Symptom (V; the first sentence names no function)
- A keypress message from the GUI daemon with a keycode of 256 or more makes the Windows GUI agent read past its 256-entry keymap tables. With a large keycode the agent crashes, and the GUI watchdog service restarts it about a second later.
- (P) Keycode 0x100 sent scancode 0x58 in the Wine harness build: an out-of-bounds read, whose result depends on the build. Don't claim a particular wrong key.

## Who and when (V, one clause)
- Only a GUI daemon that sends such a keycode. The stock one doesn't: X11 keycodes stop at 255. The GUI daemon is trusted, so this is defense in depth, as the maintainer said in his review ("Input source is gui daemon, so the impact is limited. As defense in depth it's a good catch."). No security claim.

## Cause (V, one sentence, at most two identifiers)
- The keypress handler passes the 32-bit keycode from the message to the key synthesis, which indexes the scancode and name tables without a check.

## The change (V, in behaviour terms)
- `HandleKeypress()` ignores a keycode of 256 or more with a warning right after reading the message, before the CapsLock sync, the key synthesis and the Ctrl+Shift+Del check. So an invalid message changes nothing in the qube. Every keycode below 256 is handled as before.
- (X) That the check moved there at the maintainer's request: the diff shows it.

## Verification
- (T) The Testing and verification fold has exactly these five facts, one sentence each, in this order:
  1. Where: bare-metal Qubes OS 4.3.2, a Windows 11 qube with Qubes Windows Tools 4.3.0, only `gui-agent.exe` replaced by an EWDK Release build (no warnings).
  2. How the bad keycode got there: a test build of qubes-guid 4.3.20 sent F12 as keycode 0x41414141.
  3. Before and after: the stock agent and master built the same way crashed on F12 and were restarted about a second later; this branch logged a warning and kept running.
  4. Normal use, in all three runs: Notepad got the text typed before and after F12 and a word typed with CapsLock on.
  5. Untested and proof: Windows 10, seamless mode and Ctrl+Shift+Del weren't tested, and the full logs, screenshots and the test daemon's diff are on the proof page: PROOF_URL
- (P) Built with the EWDK through qubes-builderv2's local Windows build script, Release, MSVC `/W4 /WX`: 0 warnings for this branch and for master.
- (P) Details of the live run on bare-metal Qubes OS 4.3.2 in a Windows 11 qube with stock Qubes Windows Tools 4.3.0, replacing only `gui-agent.exe`. Three arms: stock, this branch, and master built the same way (this change reverted). The GUI daemon was a test build of qubes-guid 4.3.20 with a three-line hook that sends F12 as keycode 0x41414141. In each arm, text was typed into Notepad before and after F12, then CapsLock on, `caps`, CapsLock off.
- (P) Result in detail: with stock and with master, the agent crashes on F12 and is restarted about a second later, and the text typed after it still arrives once the new agent runs. With this branch the key is ignored with a warning, the same agent process keeps running, and the text typed before and after F12 and the CapsLock word arrive in all three arms ("typed before F12. typed after F12. CAPS end").
- (P) Not run: Windows 10, seamless mode (the qube ran in desktop mode), Ctrl+Shift+Del. The CapsLock skip for an invalid keycode isn't visible live, because the next valid key synchronizes CapsLock anyway.
- (P) Proof page contents: PROOF_URL (full logs, screenshots, the hook's diff, and a Wine harness run of the real keypress functions of each tree, which also covers keycode 0x100 and the last table entry 0xff).
- (F, stock) the decisive agent log lines: `ErrUEF: Unhandled exception c0000005 at ...` at the F12 time, then the new agent log starting about a second later.
- (X) Whether the GUI daemon reconnects or exits after a crash: the test GUI daemon kept the same window, delivered the keys typed after the restart, and had exited by the end of the arm. That is the daemon's behaviour, not this change's.
- (F, this branch) `HandleKeypress: ignoring invalid keycode 0x41414141` (twice: press and release), and no new agent log.
- (F, master build) `ErrUEF: Unhandled exception c0000005 at ...` at the same code offset as stock.
- (X) Harness and lab details, qube names, host names, hashes beyond what the folds show.

## Limits (T, one sentence; already above)

## References (V)
- No issue on qubes-issues, so no `Fixes` line.

## Kind and priority
- `[bug:low]`, as on the PR: defense in depth against a malformed message from a trusted sender.

## Commit message (for --kind commit-msg)
- Subject: imperative, capitalized, no prefix (the repository's usual form), at most about 50 characters. Candidate: "Ignore keycodes outside the keymap".
- Body: what was wrong (a keycode of 256 or more reads past the keymap tables), why the check sits right after the message is read (nothing else runs for an invalid message), wrapped at 72. No test narration.
