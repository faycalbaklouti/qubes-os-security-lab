# Global Config: memory and update settings show the old value after "Apply Changes"

After "Apply Changes" on the General page, the two memory fields jump back to the values from before the change, although the new values were written to `/etc/qubes/qmemman.conf`. Changing the other field later and applying again writes the old value back. The dom0 update qube on the Updates page shows the old qube after Apply in the same way. Three smaller problems in the same tool are listed below.

No user has reported these, so they stay in this tracker and were not sent upstream. None has a security impact.

An earlier write-up of this finding said that saving the memory settings corrupts the shipped `qmemman.conf`. That is not the case, see "Not confirmed" below.

## Before and after

Stock is `qubes-desktop-linux-manager-4.3.26-1.fc41`. "With the fix" is a test build of the same version that contains the four commits in `patches/`.

| Case | Stock 4.3.26 | With the fix |
|---|---|---|
| Set "Minimum qube memory" to 250, Apply. Then set "Additional dom0 memory" to 400, Apply. | After the first Apply the file has `vm-min-mem = 250MiB` and the field shows 190 again. The second Apply writes `vm-min-mem = 190MiB`. | The field shows 250. The file keeps `vm-min-mem = 250MiB`. |
| Change the dom0 update qube from `sys-firewall` to `sys-net`, Apply. | `qubes-prefs updatevm` is `sys-net`, the list shows `sys-firewall`. | The list shows `sys-net`. |
| System without Whonix qubes: add one update proxy exception, Apply. | "Update proxy settings" is reported as unsaved right after Apply, and again when the page is opened untouched. | Nothing is reported as unsaved. |
| Press "Apply Changes and Close" while saving fails (`qmemman.conf` made read-only for this). | The error is shown, then the window closes. | The window stays open. |
| `vm-min-mem` commented out in `qmemman.conf`. qmemman accepts that and uses its default. | Global Config doesn't start: `configparser.NoOptionError: No option 'vm-min-mem' in section: 'global'`. | It starts with the default and writes a correct `vm-min-mem` line on Apply. |

The first case on stock (`logs/before-4.3.26.log`):

```
  spin buttons (min qube memory, dom0 boost) at start: (190, 333)
  set min qube memory to 250; page reports unsaved: 'Qube memory settings'
  /etc/qubes/qmemman.conf after the first Apply: ['[global]', 'vm-min-mem = 250MiB', 'dom0-mem-boost = 333MiB', 'cache-margin-factor = 1.3', 'log-level = 30']
  spin buttons right after Apply: (190, 333)
  set dom0 boost to 400 (min qube memory field untouched, shows 190)
  /etc/qubes/qmemman.conf after the second Apply: ['[global]', 'vm-min-mem = 190MiB', 'dom0-mem-boost = 400MiB', 'cache-margin-factor = 1.3', 'log-level = 30']
```

With the fix (`logs/after-fix.log`):

```
  spin buttons right after Apply: (250, 333)
  set dom0 boost to 400 (min qube memory field untouched, shows 250)
  /etc/qubes/qmemman.conf after the second Apply: ['[global]', 'vm-min-mem = 250MiB', 'dom0-mem-boost = 400MiB', 'cache-margin-factor = 1.3', 'log-level = 30']
```

The fields show 190 and 333 for the shipped `200M` and `350M` because Global Config shows MiB. That is not part of this finding.

The memory fields after the first Apply, on stock and with the fix. These two screenshots are from a rerun of the first scenario with the page scrolled down to the fields (`logs/memory-field-screenshots.log`):

![Stock: "Minimum qube memory" shows 190 after 250 was applied](shots/before-scrolled-mem-1-after-first-apply.png)

![With the fix: "Minimum qube memory" shows 250](shots/after-scrolled-mem-1-after-first-apply.png)

## The commits

They are made on upstream `main` (`364dc8a9`) and apply unchanged to `v4.3.26` and to the `release4.3` branch.

1. `0001` uses the default for a memory key that is missing from the `[global]` section, as qmemman does, and writes the whole `key = value` line when it has to add one. The old code appended only the key name.
2. `0002` records the saved memory values and the saved dom0 update qube as the new initial values. The page is reset to its initial values after every save.
3. `0003` compares the update proxy exceptions with the rules of the policy file minus the default rules. The old code always dropped the last two rules, and without Whonix there is only one default rule.
4. `0004` closes the window after "Apply Changes and Close" only if the save worked.

## Not confirmed

"Saving the memory settings corrupts the shipped `qmemman.conf`." The shipped file sets both keys (`rpm -qf`, owner and content are in the log), and with it Apply writes correct lines (first row of the table).

The faulty loop exists. On a copy of the file with both keys commented out, the installed class appends `vm-min-memdom0-mem-boost` and the copy no longer parses (`mem-harness` in `logs/before-4.3.26.log`, a harness run, not the GUI). But the stock tool can't get there: the loop only runs when a key is missing, and then Global Config doesn't start at all (last row). qmemman itself starts with such a file (`logs/qmemman-commented-key.log`).

## Checks

The upstream unit tests pass with and without the commits: 355 on `main`, 301 on the `release4.3` branch (`logs/unit-tests.log`). On the `v4.3.26` tag the same 11 tests of other pages fail with and without the commits in this test container; the branch head has the test updates for them. `black` 24.4.2 and `pylint` with the repository's settings report nothing on the changed files. Upstream formats with black 26.5.1, which was not run. The unit tests ran on trees that contain all eleven commits. The five regression tests written for these cases during the audit (`scripts/test_memory_and_updates.py`) fail on `main` and pass with the commits.

## How it was tested

Qubes OS 4.3.2 in a nested lab (QEMU/KVM, KSM on at the outer host): Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41`. Stock is the official signed `qubes-desktop-linux-manager-4.3.26-1.fc41` package. On 13 Dec 2026 it is the newest build in the 4.3 `current` and `current-testing` repositories, and `security-testing` has none. The fix build is `qubes-desktop-linux-manager-4.3.26-1.0.u14fix.fc41`: tag `v4.3.26` (`04cf4265`) plus eleven commits, built from the package's own spec file in a Fedora 41 container and installed with `rpm -U` (`logs/install.log`). The eleven are the ones in `patches/` here and those of two other records for this package, [device assignment rules](../QubesOS__qubes-desktop-linux-manager__global-config-device-rules-merged/README.md) and [devices widget](../QubesOS__qubes-desktop-linux-manager__devices-widget-dispvm-templates-10754/README.md). They change different functions. The official packages were put back afterwards and `rpm -V` reports no differences.

Global Config ran in a real XFCE session on dom0's display against the real qubesd, the real `qmemman.conf` and the real policy files. A script (`scripts/t04.py`) created the tool's own application object in that session and set its fields and pressed its buttons through GTK, so there was no pointer or keyboard input. Error dialogs were written to the log. For the commented-out key the real `qubes-global-config` command was also started. The screenshots are full-screen captures of the lab display, taken from the host. The lab's Whonix qubes were removed for the update proxy case. `qmemman.conf` and the update qube were restored after each scenario.

## Not covered

Whether qmemman picks up a changed value (it reads the file when it starts). Mouse and keyboard input. `qubes-core-dom0` 4.3.55 from `current-testing` (the lab has 4.3.53). KSM was on at the outer host; nothing here depends on memory accounting.

## Files

- `logs/before-4.3.26.log`, `logs/after-fix.log`: the six scenarios on stock and with the fix
- `logs/memory-field-screenshots.log`: the rerun of the first scenario for the two screenshots
- `logs/qmemman-commented-key.log`: qmemman restarted with `vm-min-mem` commented out
- `logs/install.log`, `logs/unit-tests.log`
- `patches/`: the four commits
- `scripts/`: the driver, the harness for the config writer and the wrapper
- `shots/`: the two screenshots above
