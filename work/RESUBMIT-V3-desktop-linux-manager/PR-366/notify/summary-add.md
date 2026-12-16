
## 16 Dec 20:03-22:10 UTC: notification escape added to #366 (marmarek, 19:59 UTC: "It's okay to add it here")

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T20:06Z
guide read: qubes-desktop-linux-manager (references/repos/qubes-desktop-linux-manager.md, read at 364dc8a94d3d) 2026-12-16T20:06Z

| PR | keep or rewrite | commits | diff vs main, PR head -> revision | tests | proof | queue items |
|---|---|---|---|---|---|---|
| [#366](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366) | add two commits on the signed head 810f446 (fast-forward) | fix `b4d737b` (one line in `emit_notification`), test `7a4ef87` | +34 -7 -> +51 -9 (added commits +17 -2, production 1/1) | CI per commit 447 / 448 passed, pylint 10.00, mypy, black, screenshot job; new test fails on the PR head, passes, fails reverted | bare-metal Qubes OS 4.3.2 live run, official / patched / official again: `proof-for-publish/QubesOS__qubes-desktop-linux-manager__366-r4/` | `RESUBMIT-V3-desktop-linux-manager-PR-366-notify` (pr-revision, tree 69378b22, priority maintainer) and `-PR-366-notify-comment` (comment, depends on it) |

Result of the live run: with the official 4.3.26 package a USB device described as `<b><u>FAKE DOM0</u></b>` shows "FAKE DOM0" bold and underlined in "Device available", "Device removed" and the attach "Error" notification; with the change the tags show as text. The CHERRY name with `&` and an ordinary SanDisk name read the same with both packages, the widget logged no errors, and the run ended with the official package back (`rpm -V` clean), the widget restarted and both throwaway qubes removed (SWAP.log 21:16 and 21:24 UTC). A first run at 20:40 was void for the patched package: the 4.3.26 backport lacked the `GLib` import that `main` already has, so its widget raised `NameError`; the backport was fixed and the run repeated. Both are recorded on the proof page.

### Council records (lab host COUNCIL/)

| item | rounds |
|---|---|
| RESUBMIT-V3-desktop-linux-manager-366-notify | 1 plan (3 blocking, accepted), 2 patch (clean; 4 non-blocking accepted: docstring, test name, commit messages), 3 shape: ship on 69378b22 |
| RESUBMIT-V3-desktop-linux-manager-366-notify-body | 1 cut-only (12 cuts, title 0 cuts), clean; body.md is the cut text byte for byte |
| RESUBMIT-V3-desktop-linux-manager-366-notify-comment | 1 cut-only reply (5 cuts), clean; reply.txt is the cut text plus the disclosure line |

Critic in every round: GPT 6.3 Astra. Every round has RESPONSES.md.

### Style-check WARNs answered

- Body, W12 possessive (sentence 1, "dom0's devices menu and the widget's notifications"): the cut text; two possessives on different nouns, kept so the text is the round's text byte for byte.
- Body, S6 long sentence: the one required disclosure sentence; it stays one sentence.
- Shape, old-tests (4 lines removed from existing test files): three are the earlier menu test commit's docstring and `make_device` lines (answered in the 16 Dec morning round), one is the module docstring of `qui/tests/test_device_widget.py`, now "Devices widget tests for its notifications."
- Commit messages and the comment: 0 warnings.

### Model record (from this session's transcript)

| step | model |
|---|---|
| plan, code (fix and test), commit messages, CI, live runs, scripts, council answers | Claude Fable 5.1 (every assistant message from 20:03 to 21:26 UTC) |
| after a model fallback at 21:26 UTC: proof README final text, FACTS.md item 8 and placement notes, record corrections, writer runs, cut rounds, queue items, this summary | Claude Opus 5.5 |
| PR body and comment text | Claude Opus 5.5 (prose_writer.py, WRITER-OUT model=claude-opus-5-5) |
| critic, all rounds | GPT 6.3 Astra |
| finding of the notification gap | Claude Opus 5.5 (this lane's 18:25-18:53 UTC session, FACTS-366.md) |

council.py was called with `--author anthropic/claude-opus-5-5` for the three code rounds, but Claude Fable 5.1 wrote that work; each round's RESPONSES.md records the correction, and the critic is of another family than either.

### Incidents

- A test CI container of a stopped run kept running for a few seconds next to the next one in the same worktree; both were stopped and CI ran once more cleanly (the result in unit-and-ci.txt is that clean run).
- Run 2's first lock wait (40 minutes) would have expired behind another lane's 45-minute package-swap run on the same host; it was re-queued with a 90-minute wait. No other lane's lock was touched.

Duplicate check: the PR thread (anonymous API, 21:5x UTC) has marmarek's 19:59 UTC comment as the latest, and no other open item or PR covers notification escaping; the earlier tracker note `PR-366/reply-shell/tracker-note-qui-markup-sinks.md` now goes upstream as this revision (its Global Config part stays a tracker note: nobody asked for it in this PR).
