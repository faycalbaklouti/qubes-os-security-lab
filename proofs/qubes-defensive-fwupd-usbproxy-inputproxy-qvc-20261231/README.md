# fwupd, usb-proxy, input-proxy and video-companion fixes

Four Qubes OS packages have small bugs that users can hit today. The firmware update tool in dom0 mishandles two options, empty device menus, an unknown Heads device model and an existing update directory. USB passthrough never tells qubesd when a device is removed. `usb-import` reports success when the attach failed.

The input proxy starts a sender for the virtual GUI device. It keeps a tablet service running after the device is unplugged. It also makes sudo ask for a password for `event10` and later. The webcam extension keeps a stale attachment when a frontend shuts down or a detach fails. The camera senders crash on some cameras, or when the user cancels the monitor dialog.

This bundle has 25 commits: 16 fixes and 9 tests. Each fix is followed by tests that fail on the base commit and pass on the patched tree.

| Repository | Fixes | Tests |
| --- | --- | --- |
| `qubes-fwupd` | 2 | 2 |
| `qubes-app-linux-usb-proxy` | 5 | 2 |
| `qubes-app-linux-input-proxy` | 4 | 2 |
| `qubes-video-companion` | 5 | 3 |

## What each fix changes

`qubes-fwupd` (patches 0013 and 0015 of `fwupd.spec.in`):

- The update VM check, the empty device menus and the `--help` and `--url=` options now work in dom0.
- An unknown device model, the Heads checksum selection and an existing update directory are handled correctly.

`qubes-app-linux-usb-proxy`:

- A trailing backslash in `usb-export` joined two commands, so the notification to qubesd never ran. The write is on its own line now.
- `usb-import` runs under dash, so it uses the POSIX test syntax. It fails when the vhci port is missing instead of reporting a successful attach.
- The name sanitizer keeps the text after an invalid hex escape.
- The fallback helpers pass a `Port` and handle the shutdown of a frontend.

`qubes-app-linux-input-proxy`:

- `qubes-input-trigger` finds the virtual device tag in the udev tag list, stops the sender service of a removed device whatever its type, and allows event numbers up to three digits in sudoers with `sudo -n`.
- `input-proxy-receiver` closes the uinput descriptor once when `register_device()` fails.

`qubes-video-companion`:

- The webcam extension detaches the webcams of a shutting-down frontend and restores the cache entry when a detach fails.
- The senders compute the stream parameters before they publish the notification and the tray icon, and exit with status 1 and a message when there is no camera format or no monitor.
- The receiver accepts `-h`.

## Commits and trees

Every patch is authored by `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` and has no `Co-authored-by` trailer. The patches apply in order on the base commit with `git am`. The tip tree is the tree after the last patch.

| Repository | Base commit | Tip tree |
| --- | --- | --- |
| `qubes-fwupd` | `6029cc32f93ce0031c886dd0c4478e65bf4a2e24` | `bd4ce6743d7e4b8f828981cccdeb13a1912d55c9` |
| `qubes-app-linux-usb-proxy` | `7c09f19ec50519fafa578d7edace23e6f8be8760` | `8ca38dcf137d5a5fe70dca390404ab9b07416918` |
| `qubes-app-linux-input-proxy` | `7d6ceb87f1b25bdff97811a91fc508f9fe783544` | `182cb7ae641648742c94f3f3f3f290aa2f5ea56b` |
| `qubes-video-companion` | `7ac36a3ba6eb9e61379267f35018bdad1ffbf6c9` | `d6ad1e307f37b689a122d914269f39d38b7bcb58` |

| Repository | Patch | Kind | Subject | Commit | Tree |
| --- | --- | --- | --- | --- | --- |
| `qubes-fwupd` | 1 | fix | Fix update VM and menu handling in qubes-fwupdmgr | `291b425cb623` | `dff6afcc1144` |
| `qubes-fwupd` | 2 | tests | tests: cover the update VM and menu fixes | `d91bd8d756ad` | `8da97abbae86` |
| `qubes-fwupd` | 3 | fix | Fix update-heads release and directory handling | `14a61321b6fb` | `471933b6fce0` |
| `qubes-fwupd` | 4 | tests | tests: cover the update-heads fixes | `b7bb658476eb` | `bd4ce6743d7e` |
| `qubes-app-linux-usb-proxy` | 1 | fix | usb-export: notify dom0 when cleanup() runs | `1a95e43723e1` | `0792252e5989` |
| `qubes-app-linux-usb-proxy` | 2 | fix | usb-import: use POSIX test syntax | `07cb5a177a3f` | `d0cdc341dd5b` |
| `qubes-app-linux-usb-proxy` | 3 | fix | usb-import: fail when the vhci port is missing | `7de4f4b0196f` | `6cf1bb3e61fe` |
| `qubes-app-linux-usb-proxy` | 4 | tests | tests: check usb-export and usb-import | `82e6398d233d` | `52de390d8ef0` |
| `qubes-app-linux-usb-proxy` | 5 | fix | core3ext: keep the text after an invalid hex escape | `f202d121ffef` | `120505dbb157` |
| `qubes-app-linux-usb-proxy` | 6 | fix | utils: use a Port in the fallback helpers | `ce04a9319878` | `18633c337d92` |
| `qubes-app-linux-usb-proxy` | 7 | tests | tests: check _sanitize() and the fallback helpers | `95d9cb09ab1c` | `8ca38dcf137d` |
| `qubes-app-linux-input-proxy` | 1 | fix | qubes-input-trigger: skip the virtual device with a seat tag | `c6f1b2fec2a3` | `fcf4db592da5` |
| `qubes-app-linux-input-proxy` | 2 | fix | qubes-input-trigger: stop the service of a removed device | `54ab93706d37` | `4891be2f9d53` |
| `qubes-app-linux-input-proxy` | 3 | fix | qubes-input-trigger: allow event numbers above 9 in sudoers | `7a9012cea706` | `ec18974de884` |
| `qubes-app-linux-input-proxy` | 4 | tests | tests: check qubes-input-trigger and its sudoers rules | `6f9346cf973b` | `ee2ba9fc807a` |
| `qubes-app-linux-input-proxy` | 5 | fix | input-proxy-receiver: close the uinput device once | `171fd9ba588b` | `e68194aa95aa` |
| `qubes-app-linux-input-proxy` | 6 | tests | tests: check that the receiver closes the uinput device once | `261e23615414` | `182cb7ae6416` |
| `qubes-video-companion` | 1 | fix | core3ext: detach the webcams of a shutting-down frontend | `ef66a342f2b3` | `946b1add5843` |
| `qubes-video-companion` | 2 | fix | core3ext: keep the cache entry when a detach fails | `0d0077be7ab1` | `6d6a5f18153d` |
| `qubes-video-companion` | 3 | tests | tests: check the webcam extension on shutdown and detach | `6560c1ee2dfe` | `d0f542384eb8` |
| `qubes-video-companion` | 4 | fix | sender: compute the parameters before publishing the stream | `f2864d4d96dd` | `7f28188b26b3` |
| `qubes-video-companion` | 5 | fix | sender: exit cleanly without a camera format or a monitor | `211c6cafdfcd` | `24b1a11efd47` |
| `qubes-video-companion` | 6 | tests | tests: check the start of the webcam and screenshare senders | `666246d84488` | `20af2b9c3704` |
| `qubes-video-companion` | 7 | fix | receiver: accept -h as the short form of --help | `bce6d96000aa` | `a1291ad7e9f5` |
| `qubes-video-companion` | 8 | tests | tests: check the options of the receiver | `1170de63f797` | `d6ad1e307f37` |

The full hashes are in `trees.json`.

<details><summary><strong>Testing and verification</strong></summary>

`verify.sh` ran on a clean checkout of each base commit, and `verification.log` is its output. For each repository it applies the patches with `git am` and compares the resulting tree with `trees.json`. It then runs the new tests on the base commit, where they must fail, and on the patched tree, where they must pass. The `qubes-fwupd` tests run against fwupd 2.0.16 with the patches of `fwupd.spec.in` applied. The script exits 0 only when every check gives the expected result.

The shell scripts were also syntax checked, `input-proxy-receiver` was built with `-Wall -Wextra -Werror` and the receiver script passed `shellcheck`. The receiver test runs with AddressSanitizer and UBSan.

These are unit tests with stand-ins for udev, systemd, qubesdb, sysfs, gi and the tray icon. I did not install the packages on a running Qubes OS system or attach a real USB device, input device or webcam, so the end-to-end behavior is not tested.

To run it, point `QUBES_REPOS_DIR` at a directory with checkouts of the four repositories at the base commits plus `qubes-core-admin` and `qubes-core-qrexec`, then run `bash verify.sh`. Set `FWUPD_TARBALL` to use a local `fwupd-2.0.16.tar.xz`.

</details>

<details><summary>qubes-fwupd: before and after</summary>

```
before (base patches, new tests): fails as expected (10 failing tests)
after (all patches): passes as expected
    Ran 38 tests
    OK (skipped=15)
```

</details>

<details><summary>qubes-app-linux-usb-proxy: before and after</summary>

```
before (base, new tests): fails as expected (6 failing tests)
after (all patches): passes as expected
    Ran 8 tests
    OK
```

</details>

<details><summary>qubes-app-linux-input-proxy: before and after</summary>

```
before (base, new tests): fails as expected (5 failing tests)
after (all patches): passes as expected
make -C src (-Wall -Wextra -Werror): passes as expected
```

</details>

<details><summary>qubes-video-companion: before and after</summary>

```
before (base, new tests): fails as expected (7 failing tests)
after (all patches): passes as expected
shellcheck of the receiver: passes as expected
```

</details>

<details><summary>Final result of verify.sh</summary>

```
all checks gave the expected result
```

</details>

<details id="models-used"><summary>Models used</summary>

| Step | Model |
| --- | --- |
| Discovery of the bugs | Gemini 4 Carbon |
| Patches, tests, harnesses and this README | Claude Sonnet 5.5 |
| Review | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the bugs, Claude Sonnet 5.5 wrote the patches and README, Gemini 4 Neon reviewed them.
