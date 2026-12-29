# Screen locker keeps its grabs when a monitor is plugged in with the unlock dialog open

On Qubes OS 4.3, the screen locker can release its keyboard and pointer grabs when someone plugs in or removes a display while the unlock dialog is open. The grabs stay off until a new window is mapped. The fix keeps both grabs on the overlay while the windows are rebuilt. This page holds the logs, the patches and the test.

- Issue: [QubesOS/qubes-issues#ISSUE_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_NUM)
- Pull request: [QubesOS/qubes-xfce4-screensaver#PR_NUM](https://github.com/QubesOS/qubes-xfce4-screensaver/pull/PR_NUM)

## What happens

A person with physical access to a locked laptop presses a key, so the unlock dialog opens, and then plugs in a display. `recreate_windows()` moves both grabs onto the overlay and removes the old windows. Removing a window cancels its dialog first, and `handle_window_dialog_down()` moves both grabs back onto that window. Destroying the window right after releases them. QSB-111 added the overlay move to prevent this kind of gap, so this is an incomplete fix.

The fix adds a 1-bit `recreating` flag. While it is set, `handle_window_dialog_down()` skips only the grab move. Everything else in that handler still runs, so `dialog_up` is reset and the next unlock request works.

## Commits

The hashes are those of the unsigned local commits and change when the pull request commits are signed. The tree hash does not.

| What | Hash |
|---|---|
| Base, `version 4.18.4-5` | `adabecf721d96b12d54eaf424821494f25c1ea6f` |
| Commit 1, Keep grab on overlay when recreating windows | `37087cb6c869f63e0767cf345d477a3a68616c2e` |
| Commit 2, Add test for grabs when a monitor is plugged in | `134d099f02eac0046e51d59df2b5e6ab113154b7` |
| Tree of Commit 2 (`HEAD^{tree}`) | `55c98908b6d7f4d97a9b63902f7284c1d9376d9e` |

Commit 1 adds the `0004` patch file and its `Patch4:` line in the spec. Commit 2 adds `tests/grab-on-recreate/`. `rel` and `version` are untouched.

## Results

### Live Qubes OS 4.3.2 dom0

Display `:0` is a virtual display. Versions: xfce4-screensaver 4.18.4-5.fc41, xfwm4 4.18.0-4.fc41 and Xorg 21.1.23-3.fc41. The log is [`logs/live-dom0-qubes-4.3.2.log`](logs/live-dom0-qubes-4.3.2.log).

| Run | After `Handling dialog down` | Dialog opens again | `probe-grab` after the windows were mapped |
|---|---|---|---|
| Shipped binary | `Moving devices grab from 2E0000C to 2E00011` (overlay to the window destroyed next) | yes | both `AlreadyGrabbed` |
| Patched binary | no grab move, next step is `Creating a Window` | yes | both `AlreadyGrabbed` |

The probe ran after the new windows had grabbed again, so it doesn't separate the two runs. The grab move in the trace does.

### Fedora 41 container

The container ran the real `xfce4-screensaver-dialog`, PAM unlock through `pam_unix`, Xvfb with RandR and a checksum-verified 4.18.4 tarball. [The build log](logs/build-both.log) shows `Patch4` in the spec listing and all four patches applying without fuzz in the prep step.

| Check | Without the fix | With the fix |
|---|---|---|
| `scripts/run-test.sh`, 10 runs ([before](logs/repeat-before.summary), [after](logs/repeat-after.summary)) | 10 of 10 fail | 10 of 10 pass, with the dialog opening again and a real password unlock |
| 1 ms grab sampler, 10 runs ([before](logs/watch-before.samples), [after](logs/watch-after.samples), summaries [before](logs/watch-before.summary) and [after](logs/watch-after.summary)) | one sample with both grabs free in each run | no sample in any run |
| Single run ([before](logs/e2e-before.log), [after](logs/e2e-after.log)) | `FAIL: the grab was moved to a window that is destroyed` | `OK: unlocked` |

The full daemon logs of the single runs are [`logs/e2e-before.screensaver.log`](logs/e2e-before.screensaver.log) and [`logs/e2e-after.screensaver.log`](logs/e2e-after.screensaver.log). The `.samples` files are copied from the sampler output of each run and sorted by time. The summaries only hold the exit code of each run.

## Files

- [`patches/0001-Keep-grab-on-overlay-when-recreating-windows.patch`](patches/0001-Keep-grab-on-overlay-when-recreating-windows.patch) is Commit 1, and [`patches/0002-Add-test-for-grabs-when-a-monitor-is-plugged-in.patch`](patches/0002-Add-test-for-grabs-when-a-monitor-is-plugged-in.patch) is Commit 2. [`patches/SHA256SUMS`](patches/SHA256SUMS) holds their checksums.
- [`scripts/run-test.sh`](scripts/run-test.sh) and [`scripts/probe-grab.c`](scripts/probe-grab.c) are the committed test, byte for byte as in Commit 2.
- [`scripts/probe-watch.c`](scripts/probe-watch.c) is the 1 ms sampler. It isn't part of the commits.
- [`logs/`](logs/) holds the logs named above, with the temporary path of the patched binary shortened.

## Limits

- The monitor change was a virtual RandR monitor, not a physical HDMI or DisplayPort hotplug.
- The gap measured in the container is about one 1 ms sample. A permanent loss with no monitor left was not reproduced on a virtual display, because each change fires another rebuild that grabs the overlay again.
- No key press reaching another client during the gap was captured. What the gap exposes comes from the source. Setting the input focus to `None` does not stop passive pointer grabs (`XGrabButton`), so they still fire while the active pointer grab is gone. The map handler sets the focus to the new window before it grabs again. Any focus change while no grab is held lets keyboard input through.
- The committed test decides pass or fail from the daemon's `--debug` output and a one-shot X probe. A continuously polling probe disturbed the daemon's own grab, so the sampler stays outside the test.
- Upstream `xfce4-screensaver` 4.20.3 has the same code. It also fixed an untrapped X11 `BadWindow` exit, in commit `bcacc87794`. That commit doesn't apply cleanly to 4.18.4, and a port would install a global X error handler that needs a maintainer decision, so it is not part of this change.

<details>
<summary>Models used</summary>

| Step | Model |
|---|---|
| Find the bug | Gemini 4 Neon (30 turns) |
| Triage and refute the draft claims | Gemini 4 Neon (16 turns), after GPT 6.3 Astra returned an error on all 4 attempts |
| Write the patch, the test and the container logs | Claude Sonnet 5.5 (87 turns) |
| Review of the patch and its shape, and the container re-test | Gemini 4 Neon (19 turns) |
| Live dom0 run | Gemini 4 Neon (`gemini/gemini-4-neon`), as the session that drove the dom0 |
| Write the issue, the pull request text and this page | Claude Sonnet 5.5 (26 turns, plus one revision round) |
| Review of the texts | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon found, triaged, ran the live dom0 test and reviewed the code and text, Claude Sonnet 5.5 wrote the code and text, no check by hand.
