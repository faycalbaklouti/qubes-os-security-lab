BLOCKING: none

NON-BLOCKING:
- The smallest fix is to remove both automatic OEMDRV requests at their source, which is all the diff does apart from the associated disk wait. | Keep both deletions. The recorded `ks-only-main` and `dd-only-main` boots show why neither alone suffices.
- The two top-level generators own separate requests. On the base, `dracut/kickstart-genrules.sh:35-41` schedules the fallback kickstart. `dracut/driver-updates-genrules.sh:8,12-14,24-25` supplies the implicit driver disk to the loop that schedules it at lines 42-45. | Keep both changes and `anaconda.spec.in:75`. Automatic OEMDRV selection falls from two places to zero. No scheduling logic is duplicated.
- I searched the patch queue, `dracut/`, `pyanaconda/` and `tests/` for OEMDRV, both generators and `wait_for_disks`. `dracut/anaconda-lib.sh:201,220,441` provides device resolution, rule registration and the shared wait. None selects whether to use OEMDRV. | Leave these helpers alone. `ignore_oemdrv_disks()` filters installation destinations, a separate decision.
- No hunk, branch or test needs removing. No tests changed or exercise only a new guard. The existing `tests/unit_tests/dracut_tests/test_driver_updates.py:887-890` checks device name resolution, not automatic loading. | Retain the boot evidence. Both patched scripts match the recorded RPM hashes after accounting for the `/usr/bin` interpreter paths.
- Boots without a driver disk requiring udev lose the OEMDRV wait, configured by `inst.wait_for_disks` with a five-second default. The settle hook remains. Explicit kickstarts, requested driver disks, the driver menu and `QUBES_OEM` retain their existing paths. | Keep the description of the lost wait. No other operator, option default or existing test changes.

CHOICE: n/a

VERDICT: ship
