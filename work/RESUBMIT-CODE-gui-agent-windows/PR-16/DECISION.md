# QubesOS/qubes-gui-agent-windows#16: keep

Decision: keep the code and the commit exactly as they are on the PR: head `dc8ae589b996051196587172613a72ddc943ce24`, tree `28c40f8126bcf6c951ca34147380ec7ff86e199d`, one commit on `master` `e32cf3a072f760793d6d1440830a6216ca95faf8`. No new commit, no push, no reply. The PR text is the only thing to redo, written again from FACTS.md by the prose step.

Written by Claude Opus 5.5 (lane RESUBMIT-CODE-gui-agent-windows) on 15 Dec 2026. The writer gate found Fable 5.2 unavailable when the lane started and chose Opus 5.5 (`family.note`, 11:54:59Z).

## Who wrote this code

The attribution record says Claude Opus 5.5 wrote the first version in the 4 Dec QWT lane (check inside `SynthesizeKeycode()`). The commit was made on 10 Dec, and the revision of 16:13 moved the check into `HandleKeypress()` as omeg asked; no record names the session that wrote that revision. On 15 Dec I wrote the change again in a clean worktree of `e32cf3a0`, from the bug and omeg's review. The result has the same tree, `28c40f8126bcf6c951ca34147380ec7ff86e199d`. With an identical tree there is nothing to push.

## What the PR changes

`HandleKeypress()` passes the 32-bit keycode of a keypress message from the GUI daemon to `SynthesizeKeycode()`, which indexes the 256-entry scancode and name tables without a check. Before that, `HandleKeypress()` may toggle CapsLock; after it, it checks for Ctrl+Shift+Del. The PR ignores a keycode of 256 or more right after the message is read, with a warning, before any of that processing.

## Owner note (C1.2)

1. Owner: `HandleKeypress()`, where the keypress message from the GUI daemon enters the agent, as the maintainer asked ([review](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16#pullrequestreview-6283644424): "The check should be in `HandleKeypress()` though to eliminate any other processing in case of invalid key code").
2. Reused: `ARRAYSIZE()` on the table itself, as main.c and capture.c use it. Both tables are declared `[256]` in xorg-keymap.h, so one bound covers both. The handlers' warn-and-ignore idiom: `HandleConfigure()` ("Ignoring invalid resolution %ux%u") and `HandleServerData()` ("got unknown msg type %d, ignoring").
3. Siblings: `HandleKeymapNotify()` indexes `g_X11ToVk[256]` only with its constant modifier list (largest value 135), so it needs no check. `HandleButton()` logs an unknown button and `HandleConfigure()` ignores an invalid size, and both return `ERROR_SUCCESS`.
4. Places this patch changes: one block in `HandleKeypress()`, right after `VchanReceiveBuffer()`.

## Checks against the rules

| Rule | Result |
|---|---|
| C0.2-C0.6 allowed to send | Existing PR, approved by the maintainer; no new submission. Kind and priority stay `[bug:low]`: the sender is the trusted GUI daemon, and omeg calls it defense in depth ("Input source is gui daemon, so the impact is limited"). No security claim. The bug came from code analysis; whether the body edit goes out under the 14 Dec stop on non-security submissions is the judge's call. No duplicate: ours is the only PR, and the judge queue holds only our 14 Dec CI comment for it (done). |
| C0.3 / C6.3 reviews | omeg asked for the check in `HandleKeypress()`; the head does exactly that, and he [approved](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16#pullrequestreview-6283802579) it at 2026-12-10T16:19:48Z. Since then only our CI comment. Nobody asked for anything, so no reply_file. |
| C1.1 current master | `master` is still `e32cf3a0` (fetched from GitHub 15 Dec). |
| C2.1 / C2.6 style | 4-space indent, Allman braces, `LogWarning()` and `ERROR_SUCCESS` as in the sibling handlers, the `keyMsg.keycode` field as read; LF kept (`git ls-files --eol`). |
| C2.2 build and CI | The 12 Dec EWDK build of a pr16 variant: `Build succeeded. 0 Warning(s) 0 Error(s)`, but no record says which commit it was built from. GitLab CI on the head: `continuous-integration/pullrequest` failure, [pipeline 3181574802](https://gitlab.com/QubesOS/qubes-gui-agent-windows/-/pipelines/3181574802). The `r4.3:build:vm-win10` job hit a vchan timeout while copying files into the Windows build qube for core-agent-windows, before this component was built; our [comment](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16#issuecomment-7687836398) of 14 Dec says so. A retry is the maintainers' button. |
| C3.1 size | 6 changed non-test lines. |
| C3.3 behaviour | Nothing beyond the bug: every keycode below 256 runs exactly as on `master`. |
| C3.7 duplication | `keycode >= ARRAYSIZE(...)`: 0 places on base, 1 on head. No second check in `SynthesizeKeycode()`, its only caller being `HandleKeypress()`. |
| C4.2 three arms | Wine harness on 15 Dec with the real functions of each exact tree (proof-for-publish/QubesOS__qubes-gui-agent-windows__16). `master`: keycode `0x41414141` gives an access violation and `0x100` sends a bogus scancode `0x58`. Head: both are ignored with `HandleKeypress: ignoring invalid keycode ...` and nothing is sent. Head reverted (the `master` tree): the `master` results again. `0x26` and `0xff` give the same output in all three arms. |
| C4.4 built as shipped, live | Not done. The patched agent has never run in a Windows qube, and the 12 Dec binary's source commit isn't recorded. Tracker note 2 has the reasons and a recipe. The PR text must keep saying so. A live stock run on 12 Dec showed the crash: a test build of the GUI daemon sent F12 as keycode 0x41414141, the stock agent logged `ErrUEF: Unhandled exception c0000005`, and the watchdog restarted it. That run is in an unpublished lab log. |
| C5.1 commit message | `style-check --kind commit-msg`: 0 failures. WARN prefix: `vchan-handlers:` follows the file-name prefixes in this repository's log (`capture:`, `watchdog:`). The body mixes tenses and names five identifiers in one sentence. Not worth force-pushing a signed, approved commit whose tree stays the same. |
| C5.2 / C5.3 history, identity | One commit. Author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailer, signed (`policy/qubesos/code-signing` success). |
| C5.5 shape review | Round 2 of COUNCIL/RESUBMIT-CODE-gui-agent-windows-16, on tree `28c40f81`; see "Shape round" below. |
| C6.4 size | No revision. `git diff --shortstat e32cf3a0` before and after this lane: 1 file changed, 6 insertions(+). |

`style-check --kind shape --git <head> --base e32cf3a0 --last-review 2026-12-10T16:19:48Z` (15 Dec): 0 failures, 0 warnings, tree `28c40f8126bcf6c951ca34147380ec7ff86e199d`, 6 changed non-test lines, review gap 117.9 h (INFO only). Log: `logs/style-shape-20261215.txt`.

## Options considered

1. Keep the commit as it is. Chosen: it is what the maintainer asked for and approved, and my rewrite produced the same tree.
2. Put the check in `SynthesizeKeycode()`. That was the first version, and the maintainer asked to move it.
3. Mask or clamp the keycode. That would turn a bad message into a different key instead of ignoring it, and nobody asked for it.

## Shape round

SHAPE-ROUND-PLACEHOLDER
