# Screen locker, Xvfb and Xfce settings fixes

Five small fixes to the dom0 screen locker, the Xvfb wrapper script and the Xfce settings package. Each has a test that fails without the fix and passes with it. None of them breaks a Qubes OS security boundary by itself, so none is a security report.

| Repository | What breaks | Fix | Kind |
|---|---|---|---|
| qubes-xfce4-screensaver | After a failed lock attempt the screen locker still reports itself active and refuses every later lock request. | Only record the locked state when the lock was taken. | bug:mid |
| qubes-xfce4-screensaver | When logind refuses an inhibitor, the next release closes file descriptor 0. | Start the descriptors at -1 and clear them after closing. | bug:low |
| qubes-xfce4-screensaver | A screen that grows in one direction shrinks the black overlay in the other. | Resize to the larger of screen and overlay in each direction. | bug:low |
| qubes-xorg-x11-server | `xvfb-run` makes a cookie but never gives Xvfb the authority file, so every local user can connect. `--auto-display` is rejected. | Pass `-auth` with a file that holds the cookie before the server starts, accept the long option. | bug:low |
| qubes-desktop-linux-xfce4 | Removing the package prints an `mv` error for each file that was never backed up. | Skip files without a backup. | bug:low |

## The fixes

### Screen locker: failed activation

The listener asks the manager to lock, but ignores the answer. If the manager cannot grab the keyboard and pointer, the listener still marks itself active and announces it on D-Bus. Later lock requests are refused as "already active", so the session stays unlocked until something clears the state. Xfce master already checks the answer, inside a larger change to the activation signals that 4.18.4 does not have.

The fix returns early when an activation fails. Deactivation still always clears the state.

### Screen locker: file descriptors

The sleep inhibitor and the per-client inhibitors are zeroed memory, so their "not acquired" check (`< 0`) never matches. When logind is missing or refuses the request, the release then calls `close(0)`. The sleep inhibitor is also not cleared after closing. The fix initializes all of them to -1 and clears the sleep inhibitor.

### Screen locker: overlay size

The overlay starts at 7680x4320 and the code comment says it is only ever resized upwards. But the handler resizes to the screen size in both directions as soon as one is larger, so a screen of 11520x2160 makes the overlay 2160 pixels high. The fix uses the maximum in each direction.

### xvfb-run

The script writes the cookie to an authority file and sets `XAUTHORITY` for Xvfb. The server ignores that variable, and only reads `-auth`. A client without any cookie is therefore accepted.

The fix gives the server its own authority file, made with the cookie before the server starts, and passes it with `-auth`. The file has to be complete first. With `--auto-display` the display number is only known once the server runs. A server that finds an empty file accepts every client. The cookie for the command stays in the client's file as before.

The script is carried unchanged from an upstream source, so `xvfb-run.sh.sha512` is refreshed to match the edited file.

### xfce4-settings-qubes

A replaced file is backed up only when its trigger package is installed. The scriptlet on removal moves every backup back, including those that do not exist. The fix skips them.

## Candidates left out

| Candidate | Why it is not here |
|---|---|
| Screen locker ignores PAM account checks | The upstream code says on purpose that it does not care about the result. Enforcing it could lock an administrator out of dom0 after a password expires. This is for Xfce to decide. |
| Overlay not raised and unlock input stranded during monitor changes, window manager colors in a GuiVM, PNG and SVG themes | Not reproduced. The test environment has no Xfce session or window manager build. |
| AwesomeWM Lua 5.5 patch misses two assignments | Wrong. Lua 5.5.0 builds and compiles every Lua file of awesome 4.3 with the current patch. Only the first variable of a `for` loop is read-only. |
| i3 border defaults overwrite user settings | The patch says it overwrites them on purpose. The unused color directives were not tested. |
| Xephyr size patch and DRI2 patch | Carried from maintainers and upstream. No failure was reproduced. |
| KDE palette script, `update-xfce-config`, XML headers, `debian-quilt` | No failure reproduced, or cosmetic. The `debian-quilt` script is the same template in many Qubes repositories. |

No fix repeats an earlier report or pull request that I found. The three screen locker patches touch code that the earlier overlay, grab and dialog reports do not.

## Evidence and what is not tested

| Tier | What ran | Limits |
|---|---|---|
| Real code, simulated trigger | The listener test compiles the real listener against a private D-Bus daemon that has no logind. A signal handler that refuses stands in for a grab that fails. | A real grab failure takes about 12 seconds and was not reproduced. |
| Real code, direct call | The overlay test creates the real manager on Xvfb screens of 11520x2160, 4000x6000 and 1024x768, and calls the size handler. | No RandR hotplug, no real monitors. |
| Real tools | The `xvfb-run` test starts Xvfb and reads the display with and without the cookie. A stand-in for Xvfb records whether the `-auth` file already holds an entry when the server starts. | Only same-user clients. No second user, no TCP. |
| Extracted script | The scriptlet runs under plain `sh` in a scratch tree. | Not built into an RPM, not run by rpm on Fedora or in dom0. |

Not tested: `qubes-builderv2` builds, installation on Qubes OS, a live lock screen. The screen locker was built against Ubuntu 24.04 libraries (GTK 3.24.41), not Fedora. The repository guide asks for upstream Xfce fixes to be cherry-picked. The first screen locker patch is a reduced form of an upstream change, and Xfce master still has the other two bugs, so those should go to Xfce first.

## Commits

Applying the patches with `git am --committer-date-is-author-date` to the base commit gives these commits and trees. `trees.json` records the same values.

| Repository | Base commit | Commits | Tree of the last commit |
|---|---|---|---|
| qubes-xfce4-screensaver | `adabecf721d96b12d54eaf424821494f25c1ea6f` | `ac4ca79c1dcbb68679b115e21dff961a9ab172b8`<br>`6dfc2734122fa06547697c7c3bba595dabbb43d5`<br>`6fdefd22b8d2958d73c8450c318a651b7af463f3` | `a30b197c2895666a3531d649d03c4c2ddf20747e` |
| qubes-xorg-x11-server | `4578e5786206e06d2d690146bc563039dfb3bb37` | `d7204497c372fabf9689b603c1b897f7cd07871d` | `2443be90a621288f198bcf152202a904d3330720` |
| qubes-desktop-linux-xfce4 | `ca3b66e8c793c9b0e51f04227128d3a7a83f38fd` | `bc2e630490cf71fc944d758ca2c557441698b773` | `1f9da04b98261743aa5021bfacdcbe3cb9cf52e6` |

## Reproduce

```
REPOS_DIR=<clones of the three repositories at the base commits> bash verify.sh > verification.log 2>&1
```

`REPOS_DIR` is required. The script exits with status 2 without it.

The script rebuilds each branch from the patches and compares it with the recorded trees. It checks the commit hygiene, builds the screen locker before and after, and runs every harness on the base and on the fixed tree. It exits with status 2 on a setup or compile error. The log ends with `ALL CHECKS PASSED` when every check passes.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Candidate findings | Gemini 4 Carbon |
| Source checks, patches, harnesses, this text | Claude Sonnet 5.5 |
| Review of the patches, harnesses and this text, three rounds | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the candidates, Claude Sonnet 5.5 wrote and ran everything, Gemini 4 Neon reviewed three rounds, no hand checks.
