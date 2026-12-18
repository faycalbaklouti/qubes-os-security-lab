# qubes-notification-proxy#24: the notification agent no longer exits when dom0 rejects a notification

When dom0 can't forward a notification, the notification agent in the qube panics and exits, and the next notification is lost. With the fix, the application that sent it gets a D-Bus error, and the agent keeps running. On 16 December 2026, on bare-metal Qubes OS 4.3.2, the stock and the reverted agent panicked on the first call and lost the second one, sent 0.5 s later. With the fix, the second notification was shown. The whole run is in [revision-2026-12-16/run-rv3n24.log](revision-2026-12-16/run-rv3n24.log).

The pull request is [QubesOS/qubes-notification-proxy#24](https://github.com/QubesOS/qubes-notification-proxy/pull/24), "Return an error instead of exiting on UnknownError", on `main` at `b8c3dd971f21`. Its issue is [QubesOS/qubes-issues#11355](https://github.com/QubesOS/qubes-issues/issues/11355). This record tested commit `c2bb0bf04f4af8d61f3111113d2645bddf5cfcc7`. On 16 December it went on the PR as the signed commit `350494ef`, with the same tree, `259f669e`. On 18 December the PR was open, with no review.

The first head of the PR, `ba5b801d`, sent the message "Notification rejected by dom0", which the current commit drops, as the code review asked. Its record of 12 December is [at the end of this page](#first-head-ba5b801d-12-dec-2026).

## Result

In the qube, as the user:

```
N='gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify'
$N e2e 0 '' 'test 1' 'category x-gnome.music' '[]' "{'category': <'x-gnome.music'>}" 8000
$N e2e 0 '' 'test 2' 'plain notification right after' '[]' '{}' 8000      # 0.5 s later
$N e2e 0 '' 'test 3' 'normal notification' '[]' '{}' 8000                 # a few seconds later (normal use)
```

| Call | stock and reverted agent | patched agent |
|---|---|---|
| 1st, dom0 rejects the category | `NoReply`; the agent panics, and NRestarts goes from 0 to 1 | the D-Bus error `Failed`, and the agent keeps running: same PID (640), NRestarts 0 |
| 2nd, 0.5 s later | fails, the unit is invalid, not shown | returns ID 2, shown in dom0 |
| 3rd, a few seconds later (normal use) | returns ID 2, shown | returns ID 3, shown |

The first stock and reverted calls got `NoReply: Remote peer disconnected`, and the stock agent panicked with `not yet implemented`. The first patched call got `org.freedesktop.DBus.Error.Failed: failed`. The second stock and reverted calls got `NameHasNoOwner ... unit is invalid`.

The full-screen dom0 captures were taken 2 s after the second call. In [patched-fullscreen.png](revision-2026-12-16/screenshots/patched-fullscreen.png) the pop-up "test 2 (patched)" from the test qube is visible. The [stock](revision-2026-12-16/screenshots/stock-fullscreen.png) and [reverted](revision-2026-12-16/screenshots/reverted-fullscreen.png) captures have no "test 2" pop-up. The `*-regression-fullscreen.png` captures show call 3 in every arm. Other tests on the same shared machine left the dialog and windows in the middle of the screen.

The repository's tests pass on `main` and on the commit: `cargo test` reports 8 passed, and a release build with `RUSTFLAGS="-D warnings"` succeeds. They ran in a `fedora:41` container with cargo 1.91.1 and qubes-utils-devel 4.3.17.

## The same failure on `main`

The run above uses 1.1.2, the version Qubes OS 4.3 ships. To check `main` (`b8c3dd971f21`, 1.2.0) and the commit as source, the real `notification-proxy-client` built from each ran under `dbus-run-session` in a `fedora:41` container. The script `main-repro/fake_server.py` stands in for the server: it answers the first Notify call with `UnknownError` and the next one with an ID. The commands are in `main-repro/inner.sh`, and the full output is in `main-repro/repro-main-vs-commit.log`.

```
=== b8c3dd971f219fd2beb415570d39f15a9eb5e05f ...
call 1 (server answers UnknownError): Error: GDBus.Error:org.freedesktop.DBus.Error.NoReply: Message recipient disconnected from message bus without replying
client pid 1550: exited, status 0
call 2 (server answers Id): Error: GDBus.Error:org.freedesktop.DBus.Error.ServiceUnknown: The name org.freedesktop.Notifications was not provided by any .service files
thread 'main' (1550) panicked at src/bin/notification-proxy-client.rs:334:63:
not yet implemented
=== fix/notification-category-panic c2bb0bf04f4af8d61f3111113d2645bddf5cfcc7 tree 259f669e78fe761f9aff01808541f0b0db41f881
call 1 (server answers UnknownError): Error: GDBus.Error:org.freedesktop.DBus.Error.Failed: failed
client pid 1618: running
call 2 (server answers Id): (uint32 102,)
client pid 1618: running
```

In the container no systemd restarts the client, so the second call on `main` finds no one owning the name.

## How it was tested

The machine runs Qubes OS 4.3.2 on bare metal, with Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41 and qubes-core-dom0 4.3.53. dom0 keeps its stock `qubes-notification-daemon-1.1.2-1.fc41` and `xfce4-notifyd-0.9.6`. No dom0 package changed.

The commit cherry-picked cleanly onto `v1.1.2-r4.3`. The result was built as the fc44 RPM in a `fedora:44` container, with the same build script as on 12 December. One throwaway clone of fedora-44-xfce and one qube on it got three agents in turn:

| Arm | Agent package and the first 16 digits of the client sha256 |
|---|---|
| stock | `qubes-notification-agent-1.1.2-1.fc44`, the official one in fedora-44-xfce: `59453e84cb62b24c` |
| patched | `qubes-notification-agent-1.1.2-1.n24r.fc44`, this commit: `60f60719a0ddca39` |
| reverted | `qubes-notification-agent-1.1.2-1.l1notifstock.fc44`, rebuilt from `v1.1.2-r4.3` without it: `4baf272bae59dd9b` |

## Not covered

- The `main` head (1.2.0) as an installed package in a qube.
- Several notifications pending at once.
- Notification actions and replies.

## Files

The files of this run are in `revision-2026-12-16/`:

| File | What it holds |
|---|---|
| [run-rv3n24.log](revision-2026-12-16/run-rv3n24.log) | the whole run |
| [run-rv3n24.sh](revision-2026-12-16/run-rv3n24.sh) | the script |
| [cargo-test.log](revision-2026-12-16/cargo-test.log) | the repository's tests |
| [build.log](revision-2026-12-16/build.log), `SOURCE_COMMIT` | the RPM build |
| [screenshots/](revision-2026-12-16/screenshots/) | the six captures |
| [main-repro/](revision-2026-12-16/main-repro/) | the source check of `main` and the commit under `dbus-run-session` |

## First head `ba5b801d`, 12 Dec 2026

This ran on the same machine on 12 December, 11:26-11:27 UTC. The first head was cherry-picked onto release 1.1.2 and installed in a throwaway clone of fedora-44-xfce, next to a clone with the official agent. With the official agent the first call got `NoReply`, and the agent panicked. With that head it got `org.freedesktop.DBus.Error.Failed: Notification rejected by dom0`, the agent kept running, and the second notification was shown. The files are [raw/run-n24.log](raw/run-n24.log), [traces.md](traces.md), [traces/](traces/) and [screenshots/](screenshots/).

<!-- models: QubesOS/qubes-notification-proxy#24 -->
## Models used for each step of QubesOS/qubes-notification-proxy#24

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | an earlier AI audit session (9-12 Dec); the attribution record has no entry for its model |
| code | Claude Opus 5.5 (this lane, 16 Dec): arm written again from main, then reduced after shape round 1; the first head ba5b801d was by Claude Opus 5.5 (session ses_da129a3ddffegzxfKTUxPNwvpC, per RESUBMIT-ATTRIB) |
| plan | Claude Opus 5.5 (this lane, PLAN.md and RESPONSES.md of all rounds) |
| verification | Claude Opus 5.5 (12 Dec first head, lane L1-e2e-dom0); Claude Opus 5.5 (16 Dec, this lane: cargo test in fedora:41, fc44 RPM build, bare-metal stock/patched/reverted run on perf2bm, dbus-run-session source check of main and the commit) |
| review | GPT 6.3 Astra (plan rounds 1-3; shape rounds 1, 2 and 3; prose rounds 2 and 3, 16 Dec), Gemini 4 Carbon and Claude Opus 5.5 (reviews of the first head, 10 Dec) |
| text | Claude Fable 5.1 (prose_writer.py, clean context, after shape round 3); cuts and reader test by GPT 6.3 Astra (prose rounds 2 and 3); one sentence joined between rounds 2 and 3 and the disclosure sentence by Claude Opus 5.5 (this lane) |
| decision facts push item proof readme | Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-notification-proxy#24 -->

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above. The code review of the current commit, by GPT 6.3 Astra, asked to drop the made-up message, then approved tree `259f669e` twice, the second time after the plan review.

Written with AI assistance: an AI found the bug, wrote the fix, ran the tests and wrote this page. The commands and output above are copied from the run log.
