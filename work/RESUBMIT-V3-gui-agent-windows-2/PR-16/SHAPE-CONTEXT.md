# Shape round context: QubesOS/qubes-gui-agent-windows#16

Tree that ships: `28c40f8126bcf6c951ca34147380ec7ff86e199d` (`git rev-parse HEAD^{tree}`), one commit on master `e32cf3a072f760793d6d1440830a6216ca95faf8`. Code written by Claude Opus 5.5 in this lane (clean worktree of master, edit tool), byte-identical to the PR head the maintainer approved. Diff: `final.diff` (1 file, +6). Commit message: `commit-msg.txt` (prose_writer, Claude Opus 5.5).

Maintainer's request (omeg, review 2026-12-10): "The check should be in `HandleKeypress()` though to eliminate any other processing in case of invalid key code." He approved this tree the same day.

Owner: `HandleKeypress()` reads the message with `VchanReceiveBuffer()`, and its only path into the tables is `SynthesizeKeycode(keyMsg.keycode, ...)`. `SynthesizeKeycode()` has one caller. `HandleKeymapNotify()` indexes `g_X11ToVk` only with its constant modifier list.
Existing helpers used: `ARRAYSIZE()` (main.c, capture.c), `LogWarning()`, `ERROR_SUCCESS`. The same warn-and-ignore form is in `HandleConfigure()` ("Ignoring invalid resolution") and `HandleServerData()` ("got unknown msg type %d, ignoring").
Duplication: `keycode >= ARRAYSIZE`: 0 places on base, 1 on head.
Tests: the repository has no unit tests (no test commit to split). Verification: EWDK Release builds of master and this tree, 0 warnings. Live, in a Windows 11 qube on Qubes OS 4.3.2, the stock agent and master crash on keycode 0x41414141, while this tree logs `HandleKeypress: ignoring invalid keycode 0x41414141` and keeps running. A Wine harness of the real functions covers 0x26, 0xff, 0x100 and 0x41414141.
