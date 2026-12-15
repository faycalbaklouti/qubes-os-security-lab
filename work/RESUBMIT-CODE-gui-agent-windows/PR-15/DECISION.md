# QubesOS/qubes-gui-agent-windows#15: keep

Decision: keep the code and the commit exactly as they are on the PR: head `582914b63b483b152e00bcb162e5f7d548975f27`, tree `8c30669529b5ca649e7c070cfc5ed9d5d230a2e7`, one commit on `master` `e32cf3a072f760793d6d1440830a6216ca95faf8`. No new commit, no push, no reply. The PR text is the only thing to redo, written again from FACTS.md by the prose step.

Written by Claude Opus 5.5 (lane RESUBMIT-CODE-gui-agent-windows) on 15 Dec 2026. The writer gate found Fable 5.2 unavailable when the lane started and chose Opus 5.5 (`family.note`, 11:54:59Z).

## Who wrote this code

The attribution record (RESUBMIT-ATTRIB/attribution.json) says the first version (`c852f80597`, 10 Dec 11:50) came from a Gemini 4 Carbon session. That version passed the capture's width and height to `SendScreenGrants()` and set the globals from the capture. No record names the session that wrote the revision of 16:54 (`582914b6`), which added omeg's three requests. Under the 14 Dec rule, Gemini-written submitted code gets a Fable or Opus rewrite before it goes out. So on 15 Dec I wrote the change again in a clean worktree of `e32cf3a0`, from the bug and omeg's review, without the PR diff open. The result has the same tree, `8c30669529b5ca649e7c070cfc5ed9d5d230a2e7`. Two of my choices were cosmetic and equally good either way, so I took the PR's form: the include block placed after `<log.h>` in capture.c, and the two locals in `StartFrameProcessing()`. With an identical tree there is nothing to push. A new commit would only drop the maintainer's approval.

## What the PR changes

When the desktop resolution changes inside Windows, outside the agent's own `SetVideoMode()` (for example from Windows display settings), DXGI duplication fails, the main loop restarts the capture, and `CaptureInitialize()` shares a framebuffer and grant array sized for the new desktop. On `master`, `g_ScreenWidth`/`g_ScreenHeight` change only in `SetVideoMode()`, so `StartFrameProcessing()` announced the old size and the old grant count. On a shrink, `SendScreenGrants()` read past `grant_refs` and the window went blank in dom0; on a grow it sent too few grants. The PR makes the capture path the one place that sets the active size, and applies the maintainer's three requests on top.

## Owner note (C1.2)

1. Owner: the capture context. `GetDuplication()` sets `width`/`height`, and `ShareFramebuffer()` sizes `grant_refs` from them. `StartFrameProcessing()` on the main loop is the one path that hands a new capture context to the GUI daemon (screen window, grants).
2. Reused: `NUM_PAGES()` from qubes-gui-protocol.h (asked for in r4875759309); the C4200 include wrapper of gui-agent/vchan.h:27-30, copied into capture.c, which doesn't include vchan.h; `CfgWriteDword()`.
3. Other readers of the globals: `HandleButton()`/`HandleMotion()` (pointer scaling), `SetSeamlessMode()` (match the host size), `SendWindowMap()` (fullscreen flag), `HandleConfigure()` and `SetVideoMode()` (no-change checks), `ProcessNewFrame()` (fullscreen damage), `PageToRect()`.
4. Places this patch changes: `StartFrameProcessing()`; `SendScreenGrants()` and `SendWindowCreate()` with their prototype; `SetVideoMode()`; `ShareFramebuffer()` plus one include; the two macros in capture.h.

## Checks against the rules

| Rule | Result |
|---|---|
| C0.2-C0.6 allowed to send | Existing PR, approved by the maintainer; no new submission. The bug came from code analysis, not from a user report. A user can hit it from Windows display settings, and the maintainer accepted the PR, so keeping it is no new non-security submission. Whether the body edit goes out under the 14 Dec stop is the judge's call. Kind and priority stay as on the PR (`[bug:mid]`), with no security claim. No duplicate: ours is the only PR for it, and docs/submissions.md and the judge queue hold nothing else for this repository apart from the #16 CI comment. |
| C0.3 / C6.3 reviews | omeg asked on 10 Dec for `NUM_PAGES` ([r4875759309](https://github.com/QubesOS/qubes-gui-agent-windows/pull/15#discussion_r4875759309)), the capture context's dimensions in `SendWindowCreate()` ([r4875851119](https://github.com/QubesOS/qubes-gui-agent-windows/pull/15#discussion_r4875851119)) and "capture path should own active dimensions, resize thread handle mode changing and registry" ([review](https://github.com/QubesOS/qubes-gui-agent-windows/pull/15#pullrequestreview-6284104768)). The head does exactly those, and he [approved](https://github.com/QubesOS/qubes-gui-agent-windows/pull/15#pullrequestreview-6286145595) it at 2026-12-10T18:48:52Z. Nobody has commented since, so no reply_file. |
| C1.1 current master | `master` is still `e32cf3a0` ("version 4.2.3", 8 Dec; fetched from GitHub 15 Dec). |
| C1.4 general fix | The fix is where the capture path and the announcements meet, at the one caller of `SendScreenGrants()`; no sibling call site has the flaw. |
| C2.1 / C2.6 style | 4-space indent, Allman braces, `IN` annotations, the file's existing casts; every touched file stays LF (`git ls-files --eol`). No `version` edit. |
| C2.2 build | EWDK build of this head on 12 Dec: `Build succeeded. 0 Warning(s) 0 Error(s)` under `/W4 /WX` (gui-agent.exe sha256 `6f01cdad...`, the binary of the live proof). GitLab CI on the head: `continuous-integration/pullrequest` success, [pipeline 3181760946](https://gitlab.com/QubesOS/qubes-gui-agent-windows/-/pipelines/3181760946) (GitHub status API, read 15 Dec). |
| C3.1 size | 35 changed non-test lines. 6 of them fix the grants call; the others are the three changes omeg asked for, two of which remove lines of their own (the macros, `GetSystemMetrics()`). A 6-line fix would leave screen creation, the resize thread and the dump with three different sources for the active size, which omeg asked to fix. |
| C3.3 behaviour | Beyond the bug: in seamless mode the agent now sees an in-guest size change and asks for the host size again (the live proof shows it returning to 1024x768). That follows from `SetSeamlessMode()`'s existing rule "change the resolution to match host, if different". The registry value is unchanged: base set `g_ScreenWidth = width` and wrote it, the head writes `width`. |
| C3.7 duplication | Page count from width x height: 2 places on base (both through `FRAMEBUFFER_PAGE_COUNT`), 2 on head (both `NUM_PAGES((size_t)w * h * 4)`). Writers of `g_ScreenWidth`/`g_ScreenHeight`: 1 on base (`SetVideoMode()`), 1 on head (`StartFrameProcessing()`). The C4200 include wrapper: 1 on base, 2 on head; it is the repository's idiom for that header, and capture.c doesn't include vchan.h. |
| C4.1-C4.4 tests and proof | The repository has no unit tests (guide: `test/` holds manual tools). Live proof at tracker commit 579e315 on this exact head: bare-metal Qubes OS 4.3.2, Windows 11 qube in seamless mode, stock QWT 4.3.0-1 versus this head's `gui-agent.exe`. Stock: blank window, `xcb_shm_attach_fd failed` and `BadAccess` in the GUI daemon log; this head: the window keeps rendering. Regression: startup resolution sync, qubes.VMShell, file copy, a seamless Notepad window. |
| C5.1 commit message | `style-check --kind commit-msg`: 0 failures, 2 WARNs. The `gui-agent:` prefix appears in this repository's own history (guide section 5: 21% of the last 200 commits, `gui-agent:` among them). One body line is 73 characters, one over the wrap width. The body lists the changes instead of saying what broke. That is a real style limit, but fixing it would mean force-pushing a signed, approved commit whose tree stays the same, so it stays. |
| C5.2 / C5.3 history, identity | One commit. Author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailer, signed (one `gpgsig` header; `policy/qubesos/code-signing` success). |
| C5.5 shape review | Round 2 of COUNCIL/RESUBMIT-CODE-gui-agent-windows-15, on tree `8c306695`; see "Shape round" below. |
| C6.4 size | No revision. `git diff --shortstat e32cf3a0` before and after this lane: 6 files changed, 20 insertions(+), 15 deletions(-). |

`style-check --kind shape --git <head> --base e32cf3a0 --last-review 2026-12-10T18:48:52Z` (15 Dec): 0 failures, 1 WARN (`size: 35 changed non-test code lines`, reason above), tree `8c30669529b5ca649e7c070cfc5ed9d5d230a2e7`, review gap 115.4 h (INFO only). Log: `logs/style-shape-20261215.txt`.

## Options considered

1. Keep the commit as it is. Chosen: it is the maintainer's design, approved, built as shipped and proven live, and my own rewrite produced the same tree.
2. Rewrite to the minimum: only pass the capture's size to `SendScreenGrants()`, about 6 lines. Rejected: it drops three changes the maintainer asked for and approved (C6.3), and it needs a new review.
3. Pass the `CAPTURE_CONTEXT*` to `SendScreenGrants()`. Rejected: it ties send.c to capture.h, nobody asked for it, and it adds churn to an approved PR.
4. Drop the width/height parameters of `SendScreenGrants()` and read the globals set a few lines earlier. Not taken: the dump then depends on the globals agreeing with the refs, which is the coupling that caused the bug, and the version omeg reviewed already had the parameters. The shape round was asked about this directly.

## Not part of this decision

- More live coverage (fullscreen mode, Windows 10, growing past the host size) is tracker note 1. The code stays as approved, so nothing new ships before it.
- The PR body has headings and no `Models used:` line. The prose step writes it again from FACTS.md.

## Shape round

SHAPE-ROUND-PLACEHOLDER
