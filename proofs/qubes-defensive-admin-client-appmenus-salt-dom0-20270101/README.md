# Ten small fixes for the Admin API client, appmenus and four Salt formulas

These are ten reliability fixes in six Qubes OS repositories. The two Python repositories carry a test for each fix in a separate commit. None of the fixes shows a security impact, so none is presented as one. The patch series are in `patches/`, and `verify.sh` rebuilds and checks every tree.

| Repository | Base | Head | Tree |
|---|---|---|---|
| `QubesOS/qubes-core-admin-client` | `e25f8150ed9631953c43d79fd1939bcd8ce3d510` | `b3a7d60c424394581ef04d727188b3c9fce9f68c` | `d465191e30849264f165d15923cd6ab3c299ceb2` |
| `QubesOS/qubes-desktop-linux-common` | `992d022cd39bc4523d67d62d52f2f4374b6ff0e1` | `80f59cc37449528d768aafca704ac958bc55937b` | `415c473485b6556b1d947b74bef81ffd946ae359` |
| `QubesOS/qubes-mgmt-salt` | `f3619c8a669cc76961f551fae64ed618b0d6e4bb` | `d3b9c22d9bcc2a89b251c4ca45b9eeac21707a7d` | `1a64e08a05963d4cb1257bee18c2970da934a534` |
| `QubesOS/qubes-mgmt-salt-dom0-update` | `320420b88ee3da50b62e37408c65cb2aa8135a1b` | `578b6874b5fd29373259e04d76f62000b906b11f` | `81f2e137c4be3179327a89fc81b31678bcbc961b` |
| `QubesOS/qubes-mgmt-salt-dom0-qvm` | `763d186277bb74a7e5d1c6bcfbf1e7ca39400591` | `b873b0f4ecbea8e1d73b590ee4b8ed1fc0e642e6` | `679e3dccdfb29cc9cb4b1a3f1155ae00d53f3e4a` |
| `QubesOS/qubes-mgmt-salt-dom0-virtual-machines` | `e0836d5424d984fa4e3ba69509889efd44bb7dfe` | `6cdc4b974f87e060845c4bf27fa10b22032f2c51` | `5a23a69e84e7f75db4e10116b467d459f785583f` |

## What each fix changes

**qubes-core-admin-client**

- The paranoid-mode restore replaced a tilde in the backup log with a dot. It now keeps all printable ASCII.
- `DeviceInfo.subdevices` raised `AttributeError` for every device, with or without a parent. It now compares the parent's port id and device class.

**qubes-desktop-linux-common**

- `sanitise_categories()` returned a lone semicolon when no category was allowed, so the desktop entry began with an empty category. It now returns an empty string.
- A localized key such as `Comment[es_419]` did not match the key pattern. The unanchored search then found a `name:Key=value` sequence inside the value and created an application entry from it. The pattern now accepts digits, dots and hyphens in the locale.

**qubes-mgmt-salt**

- `ssh-wrapper` encoded the heredoc as strict ASCII and crashed on any non-ASCII character. It now passes the original bytes on.

**qubes-mgmt-salt-dom0-update**

- `_sanitize_output()` removed a color sequence only at the very start or end of the output. Any other one lost its escape character and reached the package parser as the text `_[0m`. It now removes all of them.
- A failed update call made `latest_version()` raise `TypeError` instead of the intended Salt error, because it passed its message arguments as extra parameters. The message is now formatted first.

**qubes-mgmt-salt-dom0-qvm**

- Detaching a device through `qvm.devices` built the assignment with an argument the class no longer accepts. It now calls `DeviceAssignment.new()`, as the attach branch does.
- The service, feature and tag functions removed duplicates from a list while looping over it, which skipped entries. They now loop over a copy.

**qubes-mgmt-salt-dom0-virtual-machines**

- The shared qube template dropped the device and firewall settings, although the `qvm.vm` state accepts both. It now passes them on, in the order that state runs its actions.

## How it was checked

| Evidence | What ran | What it shows |
|---|---|---|
| Upstream unit tests | The touched suites of the two Python repositories, plus `pylint` as their CI runs it | The suites pass before and after. The admin client goes from 81 to 83 tests and the appmenus suite from 22 to 24 |
| Three arms per fix | The test fails on the base, passes with the fix, and fails again with the fix reverted | The tests exercise the fixed lines |
| Harnesses | `harnesses/` imports the Salt modules under Salt 3007.1 with a mocked Admin API, and renders the Jinja template outside Salt | The fixed code paths run. These four repositories have no test fixtures of their own |

Everything ran on plain Linux with Python 3.12.3. Nothing was installed on Qubes OS, no package was built and no `qubesctl` run touched a dom0. We did not confirm that `qubes-dom0-update` really prints a reset sequence followed by a newline. The detach fix is checked only up to the call to `unassign()`.

To check it yourself, run this with clones of the six repositories in one directory:

```sh
REPOS_DIR=<directory> bash verify.sh
```

The script exits 2 on a setup error and otherwise ends with `ALL CHECKS PASSED`. `verification.log` is the log of the run behind these results.

## Left out

A review dropped two more changes because their effect cannot be seen. The GUI daemon config check never receives a non-ASCII value. The empty default whitelist prints the same output as before.

The same audit found further defects that need a larger fix or a design decision. They concern the RPM version check in `qvm-template`, the prefix match in backup restore, unbounded reads in the paranoid restore, and plus or star characters in device serial numbers. They also concern non-integer GUI features, the appmenus queue races, stale menu entries after an uninstall, the `/srv` copy for management disposables, and the package list parser in the dom0 update module. The command line form `qubesctl qvm.devices <qube> attach <device>` also fails, because its arguments do not match what `parse_device()` expects.

<details><summary>Commits</summary>

`QubesOS/qubes-core-admin-client`

- `896169518237dc8e08ee7b88367dd3784f7141d6` Keep tilde in the sanitized backup restore log
- `7808e5df6e53fd2b030afc1c89517bf4f9da96c0` tests: cover printable ASCII in backup log sanitizing
- `740daa2532c23ebea54971ae167958349841f699` Fix DeviceInfo.subdevices
- `b3a7d60c424394581ef04d727188b3c9fce9f68c` tests: cover DeviceInfo.subdevices

`QubesOS/qubes-desktop-linux-common`

- `dd991e15c5570fe655c1a15cc3a64d7f29f92829` Do not emit an empty Categories entry
- `5d984ce1f1fdc42b6dd9b54e6151254fcea54eb0` tests: cover empty Categories after sanitizing
- `c5a3dce74978aa3c6619426769058b52c81c6823` Accept digits, dots and hyphens in locale keys
- `80f59cc37449528d768aafca704ac958bc55937b` tests: cover localized keys with digits in appmenus input

`QubesOS/qubes-mgmt-salt`

- `d3b9c22d9bcc2a89b251c4ca45b9eeac21707a7d` Pass non-ASCII script text through ssh-wrapper

`QubesOS/qubes-mgmt-salt-dom0-update`

- `221c7883ffb4228e66ab55a83c3107fef725218a` Strip every color sequence from qubes-dom0-update output
- `578b6874b5fd29373259e04d76f62000b906b11f` Format the latest_version() error message

`QubesOS/qubes-mgmt-salt-dom0-qvm`

- `8694288eb61ec51c18f6e4da67acf717448c5470` qvm.devices: create the assignment to detach with new()
- `b873b0f4ecbea8e1d73b590ee4b8ed1fc0e642e6` Drop duplicate names without skipping entries

`QubesOS/qubes-mgmt-salt-dom0-virtual-machines`

- `6cdc4b974f87e060845c4bf27fa10b22032f2c51` Pass devices and firewall actions to qvm.vm

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the bugs | Gemini 4 Carbon |
| Patches, tests, harnesses and this text | Claude Sonnet 5.5 |
| Review of the patches | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the bugs, Claude Sonnet 5.5 wrote the patches, tests and this text, and Gemini 4 Neon reviewed the patches, with no step checked by hand.
