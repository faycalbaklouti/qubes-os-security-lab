# Lost events, stale caches and tray state in three Qubes OS repositories

Four small reliability bugs leave programs and tray widgets with stale or missing state until someone restarts them. None of them crosses a security boundary. Each fix is small, and the tests sit in separate commits.

## What breaks

**qubes-core-admin-client.** `listen_for_events()` stops for good when qubesd restarts in the middle of an event, or when one event field is longer than 64 KiB, even with `reconnect=True`. The program then gets no more events.

`wait_for_domain_shutdown()` never returns when a qube it waits for is deleted. A deleted qube, a disposable for example, sends no shutdown event, and after a reconnect its state reads as unknown instead of halted.

`DeviceCollection.detach()` cleared the assignment cache instead of the attachment cache, so a detached device stayed in `get_attached_devices()`. With caching off, `devices[...]` still cached what it found, so a new device in the same port looked like the old one. On `device-removed` the port id was cut at its second colon, so ports such as `2-1:1.0` stayed cached.

**qubes-desktop-linux-common.** The appmenus extension has two methods named `provides_network_setter`. The second one replaced the first, so changing `provides_network` never updated the menu entries. Resetting `guivm` to its default did not move the entries to the new GUI domain, and setting `internal` to an empty value did not bring them back.

**qubes-desktop-linux-manager.** After qubesd reconnects, qui-domains appends the row of a qube created in the meantime after the Qube Manager entry. A property access error calls `remove_domain_item()` with the wrong arguments and raises `TypeError`. Resetting netvm, label or debug leaves the old tooltip, icon and debug entry. qui-updates never rereads its state on reconnect and ignores the removal of the end-of-life feature. It also raises `KeyError` when a disposable disappears before the widget looks it up.

## Commits

Patches are in `patches/<repository>/`, applied in this order on top of the base commit. The tree column is the `HEAD^{tree}` of each repository after its last commit.

| Repository | Base | Last commit | Tree |
|---|---|---|---|
| `qubes-core-admin-client` | `e25f8150ed` | `2130d854ba` | `e993491bd2` |
| `qubes-desktop-linux-common` | `992d022cd3` | `89f2ae533b` | `5501e8d0f7` |
| `qubes-desktop-linux-manager` | `29328b587e` | `465bcf196a` | `83152f901c` |

| Repository | Commit | Subject |
|---|---|---|
| `qubes-core-admin-client` | `3461ed648f` | Reconnect after a truncated or oversized event |
| `qubes-core-admin-client` | `577355bf28` | Stop waiting for a deleted qube |
| `qubes-core-admin-client` | `a4b5afc539` | q-dev: clear the attachment cache on detach |
| `qubes-core-admin-client` | `579066b227` | q-dev: cache devices only when caching is enabled |
| `qubes-core-admin-client` | `61cffb5e31` | q-dev: keep the whole port id on device-removed |
| `qubes-core-admin-client` | `6f4b964475` | tests: check reconnect and the wait for a deleted qube |
| `qubes-core-admin-client` | `2130d854ba` | tests: check the device caches after detach and removal |
| `qubes-desktop-linux-common` | `95db34b6f9` | appmenus: stop the guivm handler from hiding provides_network |
| `qubes-desktop-linux-common` | `95c99dae03` | appmenus: restore menu entries when internal is set empty |
| `qubes-desktop-linux-common` | `89f2ae533b` | tests: check the appmenus extension handlers |
| `qubes-desktop-linux-manager` | `49e1f2bb7e` | qui-domains: sort in qubes created while qubesd was away |
| `qubes-desktop-linux-manager` | `4abf50d28e` | qui-domains: fix removing a row after a property error |
| `qubes-desktop-linux-manager` | `c7f8235613` | qui-domains: follow resets of netvm, label and debug |
| `qubes-desktop-linux-manager` | `d3edccb177` | Recheck updates after a reconnect |
| `qubes-desktop-linux-manager` | `63410d82ca` | Clear the unsupported warning when os-eol is removed |
| `qubes-desktop-linux-manager` | `f1be7fbb7c` | Ignore a qube removed before domain-add looks it up |
| `qubes-desktop-linux-manager` | `e8f067eb2a` | qui-domains: check rows after reconnect and property resets |
| `qubes-desktop-linux-manager` | `465bcf196a` | Check the updates widget after reconnect and removals |

Full hashes and trees are in `trees.json`.

## Left out on purpose

The qui-domains row visibility after a reconnect needed no change. `update_state()` already shows running qubes and hides halted ones, so only the sort position was wrong. qui-updates does not handle `property-set:template`, because its support check reads the features of the qube itself and a template change does not alter them.

<details><summary><strong>Testing and verification</strong></summary>

I ran everything on a plain Linux machine. There was no live Qubes OS system, so none of this ran against a real qubesd, a real GUI domain or a real USB device. Unit tests use the repositories' own fixtures. The tray tests use real GTK menus under Xvfb.

| Repository | New tests on base sources | New tests on patched sources |
|---|---|---|
| `qubes-core-admin-client` | 7 failed, 47 passed | 54 passed |
| `qubes-desktop-linux-common` | 1 failed, 3 errors, 22 passed | 26 passed |
| `qubes-desktop-linux-manager` | 9 failed, 22 passed | 31 passed |

Regression check on the whole unit suites. The admin client has 15 failures on the base commit and the same 15 with the patches, and 7 more tests pass. The `qui` suite goes from 139 to 148 passing tests. The appmenus suite passes completely.

Static checks on the touched files. pylint reports no message that is new in any repository. `black -l88 --check` is clean for the manager, which enforces it. The admin client is not black-formatted upstream and reports the same three files before and after. mypy reports the same 8 errors in the admin client before and after.

Not run. The admin client integration tests need a Qubes host. The `qubes_config` tests need `ansible_runner`, which is not installed here. This host has no `gbulb`, so the tray tests use a small stub of it.

`verify.sh` repeats all of this and writes `verification.log`.

</details>

<details><summary>Decisive lines, new tests on base sources</summary>

```
FAILED qubesadmin/tests/events.py::TC_00_Events::test_011_reconnect_after_truncated_event
FAILED qubesadmin/tests/events.py::TC_00_Events::test_012_reconnect_after_oversized_field
FAILED qubesadmin/tests/events.py::TC_20_EventsUtils::test_000_domain_delete_stops_waiting
FAILED qubesadmin/tests/devices.py::TC_00_DeviceCollection::test_031_detach_clears_attached_cache
7 failed, 47 passed in 0.30s
FAILED (failures=1, errors=3)
9 failed, 22 passed, 7 warnings in 0.51s
```

</details>

<details><summary>Decisive lines, new tests on patched sources</summary>

```
54 passed in 0.10s
Ran 26 tests in 0.512s
OK
15 failed, 825 passed, 66 skipped, 2 xfailed   (admin client base)
15 failed, 832 passed, 66 skipped, 2 xfailed   (admin client patched)
139 passed   (qui base)
148 passed   (qui patched)
```

</details>

<details id="models-used"><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the bugs and reviewing them | Gemini 4 Neon |
| Patches, tests, harnesses and this text | Claude Sonnet 5.5 |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, tests and text, Gemini 4 Neon found and reviewed the bugs.
