# Proof: app-dispvm silently does nothing for long desktop IDs and D-Bus activated apps

The per-app open-in-disposable setting does nothing for apps with a desktop ID over 37 characters, such as Chrome web apps, and for D-Bus activated apps, such as GNOME Files. This is the `app-dispvm.<app>` service of Qubes OS 4.3.2, and `qvm-service` still reports it as on. The app starts without the override `XDG_DATA_DIRS=/usr/share/qubes/xdg-override`, so files and links opened from it stay in the AppVM instead of going to a disposable qube.

Security grounds: the attacker controls a file or link that the user opens from such an app, for example a mail attachment or a link in a web app. The boundary is the per-app disposable confinement that the user turned on. It fails open into the persistent AppVM, which holds the user's data. The precondition is the opt-in service on an app with a long ID or a D-Bus activated app, so default installs are not affected. I showed on Qubes OS 4.3.2 that the started app has no override. I did not open a real file through `qvm-open-in-dvm` end to end.

Priority is low because the service is opt-in, only these two kinds of apps are affected, and the user still has to open the file or link. Thunderbird is not D-Bus activated and has a short ID, so the documented Thunderbird setup works.

Fix: [QubesOS/qubes-core-agent-linux#PR_NUM_PLACEHOLDER](https://github.com/QubesOS/qubes-core-agent-linux/pull/PR_NUM_PLACEHOLDER), for [QubesOS/qubes-issues#ISSUE_NUM_PLACEHOLDER](https://github.com/QubesOS/qubes-issues/issues/ISSUE_NUM_PLACEHOLDER). The steps to reproduce are in the issue.

| Item | Value |
| --- | --- |
| Base | `b7b82087aaf33042bae818978a7606c12079c11d`, `main` of `qubes-core-agent-linux` when checked |
| `release4.3` | `e1cf5585c03149ec9e331983515b0431779f2da0`, with the same code in `qubes-rpc/qubes.StartApp` and `qubesagent/xdg.py` |
| Commit 1 | `1654a733d05327954c393f9cb080482f3e0a27eb`: compare the QubesDB entries as bytes (`qubes.StartApp`, 3 lines added, 3 removed) |
| Commit 2 | `86a30fb55739bdf44c7f257930e2388aec701120`: don't D-Bus activate apps with `app-dispvm` on (`qubes.StartApp` 2 added, 1 removed, `xdg.py` 7 added, 4 removed) |
| Commit 3 | `49b9bc73581627b6f6d3bfd2be39e708a55a3622`: tests and the RPM spec line for the new test file |
| Reviewed tree | `cd238f2125b764b3744145fc88d5e76fe65f7558` |

The series changes 20 lines outside the tests. The three patches are in [`patches/`](patches/), with these sha256 sums:

```text
467ecd631caea1f64a6138e9f8b2c59bda47ed5dac29490e42556259c78adfd4  0001-qubes.StartApp-compare-app-dispvm-QubesDB-entries-as.patch
b7ac40036ad4f7d60c79d3c3b5132c29920404a238af39717f1128c2c83e0e5c  0002-qubes.StartApp-don-t-D-Bus-activate-app-dispvm-appli.patch
15ddfeee03d154b9b09d930992ef829d994f44106a47c271f18babecffce58a8  0003-tests-cover-app-dispvm-in-qubes.StartApp-and-launch.patch
```

The commits are not signed yet. The tree is what was tested and reviewed. Signing the commits with OpenPGP changes their hashes and leaves the tree as it is.

## The fix in short

Commit 1 compares the QubesDB value as bytes, enables the legacy `/qubes-service/app-dispvm.<app>` entry only when it is `1`, and counts the name in bytes against the 37-byte limit. Commit 2 adds a `dbus_activate` argument to the two launcher functions in `xdg.py`. `qubes.StartApp` passes `dbus_activate=not force_open_dvm`. With it off, `launch()` skips the session bus call and `make_launcher()` loads the launcher from a keyfile, which Gio never D-Bus activates. The `Exec=` line then runs with the override environment. Commit 3 adds the tests. The default `dbus_activate=True` keeps every other caller as it was.

A first version that skipped only the Python D-Bus call did not work, because Gio D-Bus activates a launcher that knows its file name. The keyfile route is what makes the fix work.

## What each piece of evidence shows

| Evidence | Shows | Does not show |
| --- | --- | --- |
| Live run on Qubes OS 4.3.2 ([log](live-qubes-4.3.2.log)) | Before and after in a throwaway Fedora 44 XFCE qube, with real QubesDB and `qvm-service`, and the check that a D-Bus activated app without `app-dispvm` is still started by the bus daemon. | A Debian template, GNOME Files or Chrome. |
| D-Bus session test ([log](dbus-verify.log)) | The real `qubes.StartApp` of the base and the last commit, with a real GLib 2.80.0 `Gio.Application` and no mocks, except a QubesDB stand-in that returns bytes. | Qubes OS itself. |
| Unit tests (below) | Each fix has a test that fails without it. | The behaviour of a real desktop session. |
| GLib source of 2.74.6 to 2.84.0 (below) | The rule that the fix relies on. | The behaviour on versions other than 2.80.0. |
| Review of the tree ([review](code-review.md)) | A review of the code and the tree by another model family, with the verdict ship. | A run on Qubes OS. |

KSM was off during the live run. This matters only for timing and memory results, and this finding has neither.

## Live run on Qubes OS 4.3.2

The log of the run, without its last line, which only says that the test qube was removed afterwards. The test applications are stand-ins with IDs under `org.example`, plus a 47-character Chrome-style ID. Each prints its environment as one `TAG=` line. The lines starting with `dbus-daemon` come from the session bus.

```text
Qubes OS 4.3.2 live verification (KSM=0, dom0 qubes-core-dom0-4.3.51-1.fc41, throwaway fedora-44-xfce AppVM qubes-core-agent-4.3.47-1.fc44)

Dom0 QubesDB entries written by qvm-service:
  /hash-app-dispvm/OpT187BA4uCaDeRkNDNY0t1OzMubLCjMuLUANs69x1k = org.example.W15TestApp
  /hash-app-dispvm/eZmXFcyXKDJU3F5Pq3Stf8LQ4EW-SjbeKrLu8XdmP1A = chrome-aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa-Default
  /qubes-service/app-dispvm.org.example.W15Off = 0
  /qubes-service/app-dispvm.org.example.W15TestApp = 1

=== LIVE BEFORE (unpatched qubes-core-agent-4.3.47-1.fc44, KSM=0) ===
dbus-daemon[1031]: [session uid=1000 pid=1031 pidfd=5] Activating service name='org.example.W15TestApp' requested by ':1.2' (uid=1000 pid=1047 comm="/usr/bin/python3 -- /etc/qubes-rpc/qubes.StartApp")
dbus-daemon[1031]: [session uid=1000 pid=1031 pidfd=5] Successfully activated service 'org.example.W15TestApp'
TAG=dbus-app VIA=dbus-service XDG_DATA_DIRS=<UNSET> XDG_DATA_HOME=<UNSET>
TAG=long-id XDG_DATA_DIRS=/usr/local/share:/usr/share XDG_DATA_HOME=/home/user/.local/share
TAG=short-off XDG_DATA_DIRS=/usr/share/qubes/xdg-override XDG_DATA_HOME=<UNSET>

=== LIVE AFTER + REGRESSION (patched qubes.StartApp + qubesagent/xdg.py, KSM=0) ===
dbus-daemon[1115]: [session uid=1000 pid=1115 pidfd=5] Activating service name='org.example.W15NormalDbus' requested by ':1.3' (uid=1000 pid=1140 comm="/usr/bin/python3 -- /etc/qubes-rpc/qubes.StartApp")
dbus-daemon[1115]: [session uid=1000 pid=1115 pidfd=5] Successfully activated service 'org.example.W15NormalDbus'
TAG=dbus-app-exec XDG_DATA_DIRS=/usr/share/qubes/xdg-override XDG_DATA_HOME=<UNSET>
TAG=dbus-normal VIA=dbus-service XDG_DATA_DIRS=<UNSET> XDG_DATA_HOME=<UNSET>
TAG=long-id XDG_DATA_DIRS=/usr/share/qubes/xdg-override XDG_DATA_HOME=<UNSET>
TAG=short-off XDG_DATA_DIRS=/usr/local/share:/usr/share XDG_DATA_HOME=/home/user/.local/share
```

Before the fix, the D-Bus activated app was started by the bus daemon with no override, the long ID got the session `XDG_DATA_DIRS`, and the app set to `off` still got the override. After the fix, the first two get the override, the `off` app does not, and `dbus-normal` is still started by the bus daemon.

## Unit tests

The two test files of the series, run against four versions of the code. The tests of commit 3 need both fixes, so they fail on the base and after commit 1.

| Test | base | commit 1 | commit 2 | last commit |
| --- | --- | --- | --- | --- |
| `TestStartApp.test_00_hash_entry` | fail | fail | pass | pass |
| `TestStartApp.test_01_service_entry_enabled` | fail | fail | pass | pass |
| `TestStartApp.test_02_service_entry_disabled` | fail | fail | pass | pass |
| `TestStartApp.test_03_non_ascii_name` | fail | fail | pass | pass |
| `TestXdg.test_00_load_desktop_entry` (existing) | pass | pass | pass | pass |
| `TestXdg.test_01_init_to_string` (existing) | pass | pass | pass | pass |
| `TestXdg.test_02_make_launcher_dbus_activation` | fail | fail | pass | pass |
| `TestLaunch.test_00_dbus_activation` | pass | pass | pass | pass |
| `TestLaunch.test_01_no_dbus_activation` | fail | fail | pass | pass |

`test_startapp.py` runs `qubes.StartApp` against a fake QubesDB that returns bytes. `test_00` uses a 47-character ID with only the hash entry and expects the override and `launch(..., dbus_activate=False)`. Two tests use the legacy entry, one with the value 1 and one with 0, and expect the override only for 1. `test_03` uses 30 non-ASCII characters, which are 60 bytes, and expects that no QubesDB path over 63 bytes is read.

In the other file, `test_02` checks that a launcher loaded from a file knows its file name, and that `dbus_activate=False` loads it from a keyfile. `TestLaunch.test_00` checks that the default still D-Bus activates. `TestLaunch.test_01` checks that `dbus_activate=False` makes no session bus call.

The six tests that fail after commit 1 call the interface that commit 2 adds. Their QubesDB and environment assertions for commit 1 pass.

The whole suite with `PYTHONPATH=test-packages python3 -m pytest qubesagent -q` gives 44 passed and 2 skipped on the base, and 51 passed and 2 skipped on the last commit. The 2 skipped tests need `qfile-agent` and `qfile-unpacker`, which were not built on the test host, as on the base. `python3 -m unittest discover` runs 53 tests with the same result.

## GLib

The fix relies on one GLib rule: `Gio.DesktopAppInfo` D-Bus activates a launcher only when it knows its desktop file name, so a launcher loaded from a keyfile never is. I read `gio/gdesktopappinfo.c` of four GLib versions and ran the behaviour on one:

| GLib | Ships in | Source read | Behaviour run |
| --- | --- | --- | --- |
| 2.74.6 | Debian 12 | yes | no |
| 2.80.0 | Ubuntu 24.04 | yes | yes |
| 2.82.0 | Fedora 41 | yes | no |
| 2.84.0 | Fedora 42 and Debian 13 | yes | no |

In all four, `g_desktop_app_info_load_from_keyfile()` sets the application ID only when the file name is known. The internal launch function D-Bus activates only when that ID is set. Both `launch_uris_as_manager()` and `launch()` use it.

The end of [`dbus-verify.log`](dbus-verify.log) shows two runs on GLib 2.80.0. A launcher from a file named like a D-Bus name was D-Bus activated. The same launcher from a keyfile started from its `Exec=` line with the override, with and without `wait=False`.

## Caveats

- If an unconfined instance of a single-instance app is already running, a new process hands the request to it, and the override does not apply. A `GApplication` test outside Qubes OS shows this. I did not run it on Qubes OS. QubesOS/qubes-issues#11057 is the autostart case, and QubesOS/qubes-issues#11132 proposes a qube-wide setting.
- A D-Bus activated entry without an `Exec=` line now fails with "Desktop file didn't specify Exec field" when `app-dispvm` is on, instead of opening outside a disposable qube. The shipped GNOME entries have an `Exec=` line.
- The live run used stand-in apps in a Fedora 44 XFCE qube. A Debian template, GNOME Files and Chrome were not run.
- `flake8` reports no new message in the touched files. For `pylint`, `launch()` now has 18 local variables and 51 statements, over its limits of 15 and 50. The repository has no `pylint` job.
- On `release4.3`, commits 1 and 2 apply unchanged, and commit 3 needs one line of RPM spec context adjusted.

## Files

- [`patches/`](patches/) holds the three patches listed above.
- [`live-qubes-4.3.2.log`](live-qubes-4.3.2.log) is the log of the live run.
- [`dbus-verify.log`](dbus-verify.log) is the D-Bus session test with real GLib.
- [`code-review.md`](code-review.md) is the review of the tree.

<details><summary>Models used</summary>

| Step | Model |
| --- | --- |
| Analysis | Gemini 4 Neon (58 replies) |
| Verification | Gemini 4 Carbon (30 replies) |
| Code and tests | Claude Sonnet 5.5 (86 replies; 2 initial Claude Sonnet 5.6 attempts returned HTTP 503 with no output) |
| Code and tree review | Gemini 4 Neon (16 replies) |
| Prose | Claude Sonnet 5.5 and Claude Sonnet 5.6 |
| Prose review | Gemini 4 Neon |

The counts are the assistant replies that returned text in each step's session transcript. A request that failed with an error and returned nothing is not counted. The Prose and Prose review rows name the models without counts.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patch and tests, Claude Sonnet 5.5 and Claude Sonnet 5.6 drafted this description, Gemini 4 Neon reviewed the code, tree, and text, and Gemini 4 Carbon verified the finding, with no manual check.
