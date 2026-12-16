BLOCKING: none

NON-BLOCKING:
- Smallest fix | Remove the two implicit OEMDRV selections where dracut generates its rules, leaving explicit requests intact. The diff does only that.
- State ownership | `dracut/kickstart-genrules.sh:35-41` schedules the fallback kickstart and disk wait. `dracut/driver-updates-genrules.sh:8,12-14,24-25` supplies the implicit driver disk to the loop that schedules it at lines 42-45. These are independent requests. Neither duplicates the other's work.
- Existing helpers and fixtures | I searched the patch queue, `dracut/`, `pyanaconda/` and `tests/` for `OEMDRV`, both generators and their scheduling helpers. `dracut/anaconda-lib.sh:201,220,441` resolves devices, registers rules and shares the disk wait. None chooses the default disk. `test_driver_updates.py:887-890` tests device name resolution, not automatic selection.
- Removals | Keep all three code hunks and `anaconda.spec.in:75`. Removing either driver hunk leaves an unused variable or a stale reference. No tests were added or changed, and none exercise a new guard.
- Other behavior | Boots with no remaining disk wait request lose the `inst.wait_for_disks` delay, five seconds by default. Explicit disk requests retain their wait. The interactive menu, explicit kickstarts, storage exclusions, operators and timeout default are unchanged. The patch applies without fuzz to the supplied base. I verified tree `0b28108a4026929e8a37962504ad5c2707c42f8b`; I did not repeat the installer boots.

CHOICE: n/a

VERDICT: ship
