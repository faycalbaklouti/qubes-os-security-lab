# xfwm4: use-after-free when a qube closes its window during a grab

A qube can make the dom0 window manager in Qubes OS 4.3.2 read freed memory by closing its own window at the wrong moment. That is after an Escape-cancelled drag of a normal window, or during a drag, resize or titlebar button hold on a shaded window. Four code paths do this, and each one crashed an AddressSanitizer build every time. The patch makes all four loops stop touching the window once it is gone. With it, the four cases gave 0 of 4 crashes in three runs, and ten normal-use checks passed.

![Live Qubes OS 4.3.2 dom0 with patched xfwm4](live-dom0-patched-xfwm4.png)

The screenshot is the full dom0 screen while the patched binary was running. It shows the window decorations and titlebar buttons of an `[untrusted]` window and a `[vault]` entry in the panel. It is not evidence of memory safety.

## The four crashes

| # | Where | Trigger | ASan report |
|---|---|---|---|
| 1 | `clientButtonReleaseFilter`, `src/moveresize.c:627` | Drag a normal window, press Escape, the qube destroys the window, release the button | READ of size 8 |
| 2 | `clientMoveEventFilter`, `src/moveresize.c:886` | Drag a shaded window, the qube destroys it (`DestroyNotify` with no `UnmapNotify`), move the pointer | READ of size 4 |
| 3 | `clientResizeEventFilter`, `src/moveresize.c:1393` | Alt+right-click resize of a shaded window, the qube destroys it, move the pointer | READ of size 8 |
| 4 | `clientButtonPressEventFilter`, `src/client.c:4256` | Hold a titlebar button on a shaded window, the qube destroys it, release the button | READ of size 8 |

Each trace shows the read landing in a `Client` struct that was already freed. The stock build without ASan did not crash on its own, and no code execution was shown.

## Results

| Run | Build | Result |
|---|---|---|
| Before | `4.18.0` with Qubes patches 0001 to 0009, ASan and UBSan, Xvfb | 4 of 4 cases report heap-use-after-free |
| After | Same plus the fix, ASan and UBSan, three consecutive runs | 0 of 4 in each run (`[0, 0, 0]`) |
| Regression | Fix applied, ASan build and Fedora 41 release build, Xvfb | 10 of 10 pass on each build |
| Live dom0 | Fix applied, Fedora 41 release build, Qubes OS 4.3.2 | Move, Escape cancel, Maximize and all four destroy cases pass; `xfwm4` PID unchanged |

The ten regression cases are move, Escape cancel, Alt+right-click resize, Close, Minimize and Maximize, plus the four destroy cases. After each destroy case the test checks that `xfwm4` removed the frame and framed the next window.

## Live dom0 run

- dom0 packages: xfwm4 4.18.0-4.fc41, qubes-gui-daemon 4.3.23-1.fc41 and qubes-release 4.3-6.fc41, on kernel 6.18.51.
- Stock binary SHA-256: `1b6a0c94feaeb5984281c92924ffc77c873dde2e347f7e814a62ba38abc38161`. `rpm -V xfwm4` was clean before and after the test.
- Patched binary SHA-256: `be77c7aa912a9b130546466cebba608a1691d5d94702813d32f05dab229c6603`. It ran with `--replace --compositor=off` as PID 230291.
- KSM (kernel same-page merging, which changes memory accounting) was off in dom0 and on the outer host, so it did not affect this run.
- Drag moved a window from 446,281 to 526,321. Escape cancel brought it back from 616,371 to 526,321. Maximize grew it from 388x268 to 1280x769, and Shade shrank it to 388x28.
- The test then restored the stock binary, and `rpm -V xfwm4` was clean again.

## Builds

| Build | SHA-256 |
|---|---|
| ASan and UBSan with the fix | `ba59f67f23bb90a8c0185152561145373b188933d9ea6a97b597d2a384336605` |
| Fedora 41 release with the fix | `be77c7aa912a9b130546466cebba608a1691d5d94702813d32f05dab229c6603` |

The patch adds 49 lines and removes 7 in three source files. The reviewed tree is `5007c1cdad4cd0ba77ed0e085efaa8198d6fdfa3`. A cross-family review of that tree found no blocking points.

## Upstream Xfce

Upstream `xfce/xfwm4` at [`24e2847ffa78`](https://gitlab.xfce.org/xfce/xfwm4/-/tree/24e2847ffa78172ee86d0a379e2229c053a1ed38) has the same code. The move and resize filters still match only `UnmapNotify` at [`moveresize.c` line 1105](https://gitlab.xfce.org/xfce/xfwm4/-/blob/24e2847ffa78172ee86d0a379e2229c053a1ed38/src/moveresize.c#L1105) and line 1646. The titlebar button filter does the same at [`client.c` line 4188](https://gitlab.xfce.org/xfce/xfwm4/-/blob/24e2847ffa78172ee86d0a379e2229c053a1ed38/src/client.c#L4188), and the release filter ignores a destroyed window. The patch applies there with `patch -p1 --fuzz=0` and line offsets only. We have not reported this to Xfce yet.

## Not tested

- An installed package build of the patched RPM. The live run used the release binary started by hand.
- A live run of the unpatched binary with a before screenshot.
- Wayland, a GUI domain (`sys-gui`), and compositor-on mode.
- Bare-metal hardware.
- Building upstream `HEAD` with the patch. Only the dry-run apply was checked.
- `show_popup_cb`, which did not reproduce under ASan, so the patch leaves it alone.

## Files

- [`asan-before-after.log`](asan-before-after.log): the before run and three after runs.
- [`regression.log`](regression.log): the Xvfb regression runs on three builds.
- [`live-dom0-xfwm4-4.3.2.log`](live-dom0-xfwm4-4.3.2.log): the live dom0 run.
- [`0001-Fix-use-after-free-when-a-client-goes-away-during-a-.patch`](0001-Fix-use-after-free-when-a-client-goes-away-during-a-.patch): the fix.
- [`live-dom0-patched-xfwm4.png`](live-dom0-patched-xfwm4.png): the full-screen dom0 screenshot.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery, ASan runs and live dom0 verification | Gemini 4 Neon |
| Patch, regression tests, this page, the issue, the PR body and the chat note | Claude Sonnet 5.5 |
| Patch review, priority rating and text review | GPT-6.3 Astra |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patch and this page, Gemini 4 Neon ran the tests, and GPT-6.3 Astra reviewed the patch. Nothing was checked by hand.
