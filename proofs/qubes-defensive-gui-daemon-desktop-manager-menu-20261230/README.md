# Defensive patches for the GUI daemon, the desktop tools and the menu

This folder holds 23 fix patches and 23 test patches for defects in four Qubes OS repositories. Every fix has a test in the commit after it. Each new test fails on the current upstream code and passes with the fix. Nothing here has been sent to the upstream projects.

None of the defects lets an untrusted qube break out of its qube. The code that misbehaves runs in dom0 or the GUI domain and reacts to state that dom0 or the window manager controls. The table says who hits each one. Patch 04 has the one privacy angle. After "Detach and attach to new disposable qube", a qube that had the microphone kept it. The user has to start that action.

## What each patch does

| # | Repository at base commit | What went wrong | Who hits it | Patches |
|---|---|---|---|---|
| 1 | `qubes-gui-daemon` at `04fa479dd3b6` | `qubes_get_all_atom_properties()` never returned when the property grew between two reads or had another type, and returned 8 bit data as an array of `long`. After a failed read of `_NET_WM_STATE` with the default log level, the daemon told the qube that all window flags were cleared. | Dom0 or GUI domain, window manager that changes `_NET_WM_STATE` | `01a` to `01d` |
| 2 | same | `icon-receiver` handled a late `DestroyNotify` of a window by removing the map entry of a newer window with the same remote ID. | Dom0 or GUI domain, qube that reuses window IDs quickly | `02a`, `02b` |
| 4 | `qubes-desktop-linux-manager` at `29328b587ebc` | "Detach and attach to new disposable qube" detached from the disposable template and not from the qubes that had the device. "Detach and attach to other qube" and `detach_from_all()` looped over a set that the detach event changes. | Devices tray, devices that several qubes can have, such as the microphone | `04a` to `04d` |
| 5 | same | One queue for all device classes lost the attachments of the second class when a USB drive showed up as a usb and as a block device. | Devices tray | `05a`, `05b` |
| 6 | same | The `internal` feature handler added internal qubes to the attach targets and removed the other ones. | Devices tray | `06a`, `06b` |
| 7 | same | Removing a device raised `AttributeError` when there is no `dom0:mic` device. | Devices tray in a GUI domain without the microphone | `07a`, `07b` |
| 8 | same | The "your qubes have been paused" notification never appeared while any qube was halted. The tooltip refresh ran once. | Domains tray | `08a` to `08d` |
| 9 | same | Canceling the update before it started marked only the first qube as canceled. | Qubes Update | `09a`, `09b` |
| 10 | same | A copy of zero bytes showed the size of an older file. Rebuilding the menu after a shortcut change left the status row empty. | Global clipboard tray | `10a` to `10d` |
| 11 | same | `qmemman.conf` was corrupted when `vm-min-mem` or `dom0-mem-boost` was missing. Global config kept reporting unsaved memory and update proxy settings after saving. | Global config | `11a` to `11h` |
| 12 | `qubes-desktop-linux-menu` at `2b378998d238` | Running qubes were not sorted by name and the sort function returned a bool. A tall menu window was resized to its height as the width. The recent apps list dropped the wrong entry. Removing a qube stopped at the first entry without a parent. | App menu | `12a` to `12h` |
| 13 | `qubes-manager` at `a12e503d527d` | A character split between two reads of the install output stopped the install dialog without an OK button. Removing a qube left its row in the template switcher. | Template manager and switcher | `13a` to `13d` |

Patch letters run in commit order, with `a`, `c`, `e` and `g` for fixes and `b`, `d`, `f` and `h` for tests. Apply them in numbered order within each repository.

### Notes on single patches

Patch `01a` asks for the number of items read so far plus what is left, and refuses a property that is not a list of 32 bit atoms. The test harness `atom_properties_harness.c` includes the real `xside.c`, runs it against a real X server, and wraps `XGetWindowProperty()` to count reads and to grow the property after the first read. The Python test builds it the same way the existing keymap test of `qubes-gui-daemon#209` does. It is skipped when the compiler, `xvfb-run` or the source tree is missing, and the harness is not part of any installed package.

Patch `04c` loops over a copy of the attachments. The test removes the qube from the set inside the detach call, as the real event does.

Patch `07a` only skips the microphone links when there is no microphone. The two other places that use the microphone already did that.

Patch `10c` takes the label out of the old menu item before adding it to the new one.

Patch `11e` compares against the loaded rules that are not the two default rules. Patch `11g` loads the rules again after saving, as `reset()` does.

Patch `13a` also flushes the decoder when the output ends, so a character cut off at the end becomes a replacement character and is not dropped.

Patch `13b` adds the new test file `test_templates.py` to `rpm_spec/qmgr.spec.in` and `debian/install`, next to the other test files, so the packages still build with their file lists.

## What is not in this folder

- **i3 colors.** The color settings that `qubes-desktop-linux-i3-settings-qubes` ships, `client.background <label> <color>`, do not match the parser in the i3 patch, which takes one color for `client.background`. Checking it needs an i3 build with the Qubes patch, and this host lacks the development files for it. The fix also changes the config grammar, so the maintainers should choose the direction. Nothing is sent for it.
- **Clipboard source on clear.** The clear action of the clipboard tray writes `dom0` as the source and the clipboard daemon writes an empty name. The lines sit in the code that `qubes-desktop-linux-manager#365` changes, so a patch would conflict. It belongs after that pull request.
- **Downgradable templates in qubes-manager.** The list of downgradable templates is always empty, because installed names are removed from the available list first. Computing it from names would show every template of the same version as a downgrade, so it needs a version comparison. That is a design change and it is left alone.

## How it was checked

The type check that the menu repository runs in its CI passes on all 26 files after the patches. `verify.sh` runs it.

`verify.sh` runs everything in a temporary directory that it removes at the end. For each repository it takes the base commit, applies only the test patches, and runs the tests of each fix. They must fail. Then it applies the fix patches one by one and runs the tests again. They must pass. The checks cover all fixes, with 95 steps in the log, `verification.log`.

The C harness is built with `-Wall -Wextra -Werror -fsanitize=address,undefined`. It runs on a real X server through `xvfb-run`, with a stub for `libvchan`, because the real library needs Xen. The Python tests use the mock classes from `qubes-core-admin-client` where the repository does so. After all patches, the complete test directories of `qubes-desktop-linux-manager` (469 passed, 1 skipped) and `qubes-desktop-linux-menu` pass, except `test_appmenu.py`. Its three tests fail the same way on the base commit here, because the GtkLayerShell typelib is missing and a stand-in is used. `black` with the repository width leaves the changed Python files alone.

The patches were not run on a live Qubes OS system, and none of the GUI behavior was looked at on a real screen. Only the logic that each test reaches is proven.

### Style checks

The style checker ran on every commit message and, for each numbered group, on the diff of that group. Each group is meant to be its own pull request. The result is 0 failures, and `style-check.log` has the output. The warnings are about two commit prefixes that the repositories do not use yet. Two statements now appear three times, one in group 7 and one in group 9. One commit message has a long sentence. Groups 1 and 12 have much test code next to a small fix, and the harness of group 1 needs a real X server to show the endless loop.

### Conflicts with open pull requests

`verify.sh` downloads the open pull requests and applies them on top of the patches. They apply without conflict. These are `qubes-gui-daemon#198`, `#199`, `#200`, `#201`, `#208` and `#209`, `qubes-desktop-linux-manager#365`, `#366` and `#368`, and `qubes-manager#484`. The hunks that come closest are `01c` and the keymap changes in `#209`, which are more than 60 lines apart, and the test file lists of `qubes-manager#484`, where the new lines go after a different test file.

### Models used

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Fix patches, test patches and this page | Claude Sonnet 5.5 |
| Review of the code, the shapes, the tests and the text | Gemini 4 Neon |

</details>

### Commit identity

Every commit is by `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, with no `Signed-off-by` or `Co-authored-by` lines. `trees.json` lists the commit and tree of every patch and the final tree of each repository.

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, the tests and this text, and Gemini 4 Neon reviewed them, while no person has read them yet.
