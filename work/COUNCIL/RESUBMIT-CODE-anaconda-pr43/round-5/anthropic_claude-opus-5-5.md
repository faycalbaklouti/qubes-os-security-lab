1. The smallest fix that removes the symptom is to delete the two upstream rules that fetch from `LABEL=OEMDRV` when the boot line didn't ask for them: the kickstart arm and the driver-update arm. The diff does only that. Inside 0048 it deletes the `""` arm of `dracut/kickstart-genrules.sh` (base lines 35-41) and `DD_OEMDRV` in `dracut/driver-updates-genrules.sh` (base lines 8, 12-14, 25). Its two insertions are the loop line and the comment line above it, which would otherwise be wrong. Outside 0048 the only change is `Patch0048:` at `anaconda.spec.in:75`. Removing only the kickstart half wouldn't fix the issue. In the stock, main and PR rows of TESTS-SO-FAR.md, the driver update from the OEMDRV drive ran as root even with `inst.ks=` and on the `QUBES_OEM` entry's arguments.

2. The state is the list of sources each pre-trigger hook registers udev rules for. The kickstart source belongs to the `case "${kickstart%%:*}"` block in `kickstart-genrules.sh`. The driver-update source belongs to the `$DD_OEMDRV $DD_DISKS` loop in `driver-updates-genrules.sh`. Both are installed separately (`dracut/module-setup.sh:43`, `:67`), and no shared OEMDRV helper exists that could own both. Places on the base that compute or schedule the same thing:
   - `kickstart-genrules.sh:37`: the OEMDRV kickstart rule. Removed.
   - `kickstart-genrules.sh:39`: `wait_for_disks`. Removed.
   - `driver-updates-genrules.sh:14`, `:25`: the OEMDRV driver-update rule. Removed.
   - `driver-updates-genrules.sh:45`: `wait_for_disks` for requested disks. Kept, and correctly so.

   The places acting on OEMDRV go from 2 on base to 0 on head. The diff adds no expression.

3. I searched `dracut/`, `tests/` and `pyanaconda/` for `OEMDRV`, `wait_for_disks`, `dd_interactive` and `dd_disk`, and read `parse-anaconda-dd.sh`, `parse-anaconda-kickstart.sh`, `anaconda-lib.sh:360-455` and `module-setup.sh`.
   - `anaconda-lib.sh` offers only generic helpers (`when_diskdev_appears`, `disk_to_dev_path`, `wait_for_disks`). The boot option `inst.wait_for_disks=0` drops the wait but not the rule. No existing switch turns OEMDRV off, so deletion is the only option that adds no code.
   - Bare `inst.ks` becomes `nfs:auto` (`parse-anaconda-kickstart.sh:11-12`), so it never reached the removed arm. Nothing is lost there.
   - `tests/unit_tests/dracut_tests/test_driver_updates.py:888` uses OEMDRV only as a device name for symlink resolution in `driver_updates.py`. It never runs the genrules scripts, so it is unaffected.
   - The queue's idiom for turning off upstream behaviour is a deletion patch (0034, base.py -6). This patch follows it.

4. Nothing to delete. The diff adds no tests, so no test exercises a guard. Each deleted line served only the OEMDRV rules. The one rewritten comment (`driver-updates-genrules.sh:24`) would be false if it stayed as it was. `ignore_oemdrv_disks` (`pyanaconda/ui/lib/storage.py:365`) and the stage-2 `/run/install/ks.cfg` branch stay, which is correct: removing them would go beyond the bug.

5. Changes beyond the bug:
   - Boots that name no driver disk no longer get the `wait_for_disks` delay (default 5 s). The lines that scheduled it are inside the deleted blocks, so this follows from the fix rather than adding to it, and the patch description says so. Timing wasn't measured; the default and `nostick` boots reached the installer.
   - The upstream OEMDRV feature (`docs/kickstart.rst:14`, `docs/driverdisc.rst:57`) no longer runs by itself on the Qubes installer. Explicit `inst.ks=hd:LABEL=OEMDRV:/ks.cfg` and `inst.dd=hd:LABEL=OEMDRV` still work (`ks-only-pr43` and `dd-only-pr43` rows).
   - No operators, defaults, versions, `%changelog` or existing tests change.
   - Shellcheck gives one new `SC2154` on `kickstart-genrules.sh:6`, because the deleted `-z "$kickstart"` test had silenced it. Repository CI runs no shellcheck.
   - PR #42 touches only `50-qubes.ks`, so `Patch0048` doesn't collide with it.

BLOCKING: none

NON-BLOCKING:
- `kickstart-genrules.sh:27-29`: the comment in the `cdrom` arm still mentions the "5 sec wait for OEMDRV feature", which no longer exists after 0048. | No change. Editing it would add a hunk in upstream code to carry through every rebase for a comment-only gain, as the round-4 critics also concluded.
- `kickstart-genrules.sh:6`: the new shellcheck `SC2154` for `kickstart`. | No change. The variable is set in `parse-anaconda-kickstart.sh`, the file already has the same finding for `kstype` and `hookdir`, and CI doesn't run shellcheck.

CHOICE: n/a

VERDICT: ship
