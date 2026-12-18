# Global Config: a commented-out memory key stops it from starting, and two smaller problems

Three small problems in Global Config, found by reading the code and confirmed on a live system. No user has reported them, so they stay in this tracker and were not sent upstream. None has a security impact.

An earlier write-up of this finding said that saving the memory settings corrupts the shipped `qmemman.conf`. That is not the case, see "Not confirmed" below. A fourth problem from the same finding, values that jump back after Apply, has a user report and its own record: [values after Apply](../QubesOS__qubes-desktop-linux-manager__global-config-values-after-apply-8753/README.md).

## Before and after

"Official" is `qubes-desktop-linux-manager-4.3.26-1.fc41`. "With the commits" is a test build of the same version that contains the three commits in `patches/`. A second run of the official package after the test builds matched the first (`logs/3-official-again.log`).

| Case | Official 4.3.26-1 | With the commits |
|---|---|---|
| A commented-out `vm-min-mem` line. qmemman accepts it and uses its default. | Global Config doesn't start (error below). | It starts with the default and writes a correct `vm-min-mem` line on Apply. |
| System without Whonix qubes: add one update proxy exception, Apply. | "Update proxy settings" is reported as unsaved right after Apply, and again when the page is opened untouched. | Nothing is reported as unsaved. |
| Press "Apply Changes and Close" while saving fails. | The error is shown, then the window closes. | The window stays open. |

The commented-out line is in `qmemman.conf`. On the official package Global Config then stops with `configparser.NoOptionError: No option 'vm-min-mem' in section: 'global'`. In the last case, making `qmemman.conf` read-only forced a save failure.

The first case on the official package (`logs/1-official.log`):

```text
  5:#vm-min-mem = 200M
$ qubes-global-config    # real tool, as user; 40 s limit
  configparser.NoOptionError: No option 'vm-min-mem' in section: 'global'
```

With the commits (`logs/2-with-the-commits.log`), where exit 124 means the tool was still running when the 40 seconds were over:

```text
$ qubes-global-config    # real tool, as user; 40 s limit
  (exit 124; 124 means it was still running after 40 s and was stopped)
  spin buttons (min qube memory, dom0 boost) at start: (200, 333)
  /etc/qubes/qmemman.conf after the first Apply: ['[global]', '#vm-min-mem = 200M', 'dom0-mem-boost = 333MiB', 'cache-margin-factor = 1.3', 'log-level = 30', 'vm-min-mem = 250MiB']
```

The update proxy case on the official package and with the commits:

```text
  page reports unsaved right after Apply: 'Update proxy settings'
  page reports unsaved right after Apply: ''
```

"Apply Changes and Close" with a failing save, on the official package and with the commits:

```text
  application asked to quit: True; main window visible: False
  application asked to quit: False; main window visible: True
```

## The commits

They are made on upstream `main` (364dc8a9) and the same changes are in the test build on `v4.3.26`.

1. `0001` uses the default for a memory key that is missing from the `[global]` section, as qmemman does. It writes the whole `key = value` line when it has to add one. The old code appended only the key name.
2. `0002` compares the update proxy exceptions with the rules of the policy file minus the default rules. The old code always dropped the last two rules, and without Whonix there is only one default rule.
3. `0003` closes the window after "Apply Changes and Close" only if the save worked.

## Not confirmed

"Saving the memory settings corrupts the shipped `qmemman.conf`." The shipped file sets both keys (owner package, permissions and content are in the log), and with it Apply writes correct lines.

The faulty loop exists. On a copy of the file with both keys commented out, the installed class appends `vm-min-memdom0-mem-boost` and the copy no longer parses. This is `mem-harness` in `logs/1-official.log`, a harness run, not the GUI:

```text
  after save_values: last lines of the copy: ['# log-level - Warning 30, Info 20, Debug 10', '#  Default: 30', 'log-level = 30', 'vm-min-memdom0-mem-boost']
      configparser: ParsingError: Source contains parsing errors: '/tmp/exp-u14-qmemman-copy.conf'
```

But the official tool can't get there: the loop only runs when a key is missing, and then Global Config doesn't start at all (first row of the table). qmemman itself starts with such a file (`logs/qmemman-commented-key.log`).

## Checks

Changing the memory fields with the shipped file writes correct lines before and after.

The upstream unit tests pass: 355 on `main` and 356 with the whole series, which adds one test for another record (`logs/unit-tests.log`). On the `v4.3.26` tag the same 11 tests of other pages fail with and without the commits in this test container. The `release4.3` branch head has the test updates for them. `black` 26.5.1 and `pylint` with the repository's settings report nothing on the changed files. The unit tests ran on trees that contain all eleven commits of this check. Four of the five regression tests written for this finding during the audit (`scripts/test_memory_and_updates.py`) cover these three problems. All five fail on `main` and pass with the series.

## How it was tested

- Qubes OS 4.3.2 running nested under QEMU/KVM: Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`. KSM is on at the outer host, and nothing here depends on timing or memory accounting.
- The official package is the signed `qubes-desktop-linux-manager-4.3.26-1.fc41`. On 13 Dec 2026 it is the newest build in the 4.3 `current` and `current-testing` repositories, and `security-testing` has none.
- The test build is `qubes-desktop-linux-manager-4.3.26-1.0.u14all.fc41`: tag `v4.3.26` (04cf4265) plus eleven commits, built from the package's own spec file in a Fedora 41 container and installed with `rpm -U` (`logs/packages.log`). The eleven are the three in `patches/` here and those of three other records for this package: [device assignment rules](../QubesOS__qubes-desktop-linux-manager__global-config-device-rules-merged/README.md), [devices widget](../QubesOS__qubes-desktop-linux-manager__devices-widget-dispvm-templates-10754/README.md) and [values after Apply](../QubesOS__qubes-desktop-linux-manager__global-config-values-after-apply-8753/README.md). They change different functions.
- The official packages were restored, and `rpm -V` reports no differences.

Global Config ran in dom0's XFCE session with its live qubesd, `qmemman.conf` and policy files. `scripts/t04.py` created the application's own object in that session, set its fields and pressed its buttons through GTK. Error dialogs were written to the log. For the commented-out key the real `qubes-global-config` command was also started. The lab's Whonix qubes were removed for the update proxy case. `qmemman.conf` was put back after each scenario.

## Not covered

- Pointer and keyboard input.
- Screenshots. These three cases show nothing that the log lines don't.
- `qubes-core-dom0` 4.3.55 from `current-testing` (the lab has 4.3.53 from `current`).
- `main` was not run live.

## Files

- `logs/1-official.log`, `logs/2-with-the-commits.log`, `logs/3-official-again.log`: the four scenarios on the official package, with the commits, and on the official package again
- `logs/qmemman-commented-key.log`: qmemman restarted with `vm-min-mem` commented out
- `logs/packages.log`, `logs/unit-tests.log`
- `patches/`: the three commits
- `scripts/`: the driver, the harness for the config writer and the wrapper

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
