# QubesOS/qubes-notification-proxy#24: end-to-end test

When dom0 can't pass a notification on, the notification agent in the qube used to panic and exit. With this change the
application that sent the notification gets a D-Bus error, and the agent keeps running.

PR: https://github.com/QubesOS/qubes-notification-proxy/pull/24 ("Return an error instead of exiting on UnknownError"), base
`main` at `b8c3dd971f21`. This page covers commit `c2bb0bf04f4af8d61f3111113d2645bddf5cfcc7`, tested on 16 Dec 2026. The
record of the first head `ba5b801d` (12 Dec) stays at the end. That head sent the message "Notification rejected by dom0",
which the current commit drops.

## Commit `c2bb0bf0`, 16 Dec 2026

Evidence tier: live, bare metal. The machine runs Qubes OS 4.3.2 with Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41 and
qubes-core-dom0 4.3.53. dom0 keeps its stock `qubes-notification-daemon-1.1.2-1.fc41` and `xfce4-notifyd-0.9.6`. No dom0
package changed.

Qubes OS 4.3 ships agent 1.1.2, so the commit was cherry-picked onto the `v1.1.2-r4.3` tag without conflicts. The result was
built as the fc44 RPM in a `fedora:44` container, with the same build script as on 12 Dec. One throwaway clone of
fedora-44-xfce and one qube on it got three agents in turn:

| arm | agent package | client sha256 (first 16) |
|---|---|---|
| stock | `qubes-notification-agent-1.1.2-1.fc44` (official, as in fedora-44-xfce) | `59453e84cb62b24c` |
| patched | `qubes-notification-agent-1.1.2-1.n24r.fc44` (this commit) | `60f60719a0ddca39` |
| reverted | `qubes-notification-agent-1.1.2-1.l1notifstock.fc44` (rebuilt from `v1.1.2-r4.3` without it) | `4baf272bae59dd9b` |

In the qube, as the user:

```
N='gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify'
$N e2e 0 '' 'test 1' 'category x-gnome.music' '[]' "{'category': <'x-gnome.music'>}" 8000
$N e2e 0 '' 'test 2' 'plain notification right after' '[]' '{}' 8000      # 0.5 s later
$N e2e 0 '' 'test 3' 'normal notification' '[]' '{}' 8000                 # a few seconds later (normal use)
```

| | stock | patched | reverted |
|---|---|---|---|
| 1st call (dom0 rejects the category) | `NoReply: Remote peer disconnected`, agent panics (`not yet implemented`), NRestarts 0 -> 1 | `org.freedesktop.DBus.Error.Failed: failed`, same agent PID (640), NRestarts 0 | `NoReply: Remote peer disconnected`, agent panics, NRestarts 0 -> 1 |
| 2nd call, 0.5 s later | `NameHasNoOwner ... unit is invalid`, not shown | returns ID 2, shown in dom0 | `NameHasNoOwner ... unit is invalid`, not shown |
| 3rd call | returns ID 2, shown | returns ID 3, shown | returns ID 2, shown |

The screenshots are full-screen captures of the dom0 display, taken 2 s after the second call. In
`revision-2026-12-16/screenshots/patched-fullscreen.png` the pop-up "e2e-rv3n24: test 2 (patched)" is visible. The stock and
reverted captures have no "test 2" pop-up. The `*-regression-fullscreen.png` captures show call 3 in every arm. Other tests
on the same shared machine left the dialog and windows in the middle of the screen.

The repository's tests pass on `main` and on the commit: `cargo test` reports 8 passed, and a release build with
`RUSTFLAGS="-D warnings"` succeeds. They ran in a `fedora:41` container with cargo 1.91.1 and qubes-utils-devel 4.3.17.

Files in `revision-2026-12-16/`:

| file | content |
|---|---|
| `run-rv3n24.log` | the whole run |
| `run-rv3n24.sh` | the script |
| `cargo-test.log` | the repository's tests |
| `build.log`, `SOURCE_COMMIT` | the RPM build |
| `screenshots/` | the six captures |

Not covered: the `main` head (1.2.0) as a package, because Qubes OS 4.3 ships 1.1.2 and the commit applies to it unchanged.
Notification actions and replies were not exercised.

## First head `ba5b801d`, 12 Dec 2026

This ran on the same machine on 12 Dec, 11:26-11:27 UTC. The first head was cherry-picked onto release 1.1.2 and installed in
a throwaway clone of fedora-44-xfce, next to a clone with the official agent. With the official agent the first call got
`NoReply` and the agent panicked. With that head it got `org.freedesktop.DBus.Error.Failed: Notification rejected by dom0`,
the agent kept running, and the second notification was shown. The files are `raw/run-n24.log`, `traces.md`, `traces/` and
`screenshots/`.

Models used: finding: an earlier AI audit session whose model isn't recorded; first patch and its end-to-end test: Claude Opus 5.5; reviews of the first patch: Gemini 4 Carbon and Claude Opus 5.5; current commit, build, tests, bare-metal run and this page: Claude Opus 5.5; code review of the current commit: GPT 6.3 Astra (it asked to drop the made-up message, then approved tree `259f669e`); PR description: Claude Opus 5.5 (written in a clean context from the fact sheet), with cuts suggested by GPT 6.3 Astra.

Written with AI assistance: an AI found the bug, wrote the fix, ran the tests and wrote this page, and the commands and output above are copied from the run log.

<!-- models: QubesOS/qubes-notification-proxy#24 -->
## Models used for each step of QubesOS/qubes-notification-proxy#24

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | an earlier AI audit session (9-12 Dec); the attribution record has no entry for its model |
| code | Claude Opus 5.5 (this lane, 16 Dec): arm written again by hand from main, then reduced after shape round 1; the first head ba5b801d was by Claude Opus 5.5 (session ses_da129a3ddffegzxfKTUxPNwvpC, per RESUBMIT-ATTRIB) |
| verification | Claude Opus 5.5 (12 Dec first head, lane L1-e2e-dom0); Claude Opus 5.5 (16 Dec, this lane: cargo test in fedora:41, fc44 RPM build, bare-metal stock/patched/reverted run on perf2bm) |
| review | GPT 6.3 Astra (shape rounds 1 and 2, 16 Dec), Gemini 4 Carbon and Claude Opus 5.5 (reviews of the first head, 10 Dec) |
| text | Claude Opus 5.5 (prose_writer.py, clean context); cuts and reader test by GPT 6.3 Astra; one restored untested-scope phrase and the disclosure sentence by Claude Opus 5.5 (this lane) |
| decision facts push item proof readme | Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-notification-proxy#24 -->

<!-- models: QubesOS/qubes-issues#11355 -->
## Models used for each step of QubesOS/qubes-issues#11355

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json: no session record of the finder) |
| verification | Claude Fable 5.2 (earlier advisory review); the bare-metal stock, patched and reverted run of 16 Dec quoted here by Claude Opus 5.5 |
| review | unknown (earlier, no pre-posting review recorded); this rework: plan and prose council by GPT 6.3 Astra (rounds 1 and 2) |
| text | Claude Opus 5.5 (prose_writer.py clean-context writer, then lane edits by Claude Opus 5.5), cuts by GPT 6.3 Astra; earlier versions Claude Opus 5.5 |
| kind judgement | unknown (original tag); kept [bug:low] by Claude Opus 5.5 in this lane, not disputed by GPT 6.3 Astra |
<!-- /models: QubesOS/qubes-issues#11355 -->
