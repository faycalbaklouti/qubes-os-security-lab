BLOCKING: none

NON-BLOCKING:
- The smallest fix applies the R4.2 default filter to stage 5 discovery and import unless LVM already configures one. The diff also changes discovery when a devices file exists. | Keep `--devicesfile ""`. Without it, the probe ignores the filter and tells users to remove a setting they never made (`vgs-probe-r43-dom0.txt:7-17`).
- The stage 5 block owns the devices file in [`scripts/qubes-dist-upgrade-r4.3.sh`](https://github.com/QubesOS/qubes-dist-upgrade/blob/2e5077735aaba6dd9bdceba331f6406ff14805f5/scripts/qubes-dist-upgrade-r4.3.sh#L564-L569). On the branch, lines 568-581 select the filter once, 582 probes, 583 imports and 585 refreshes. | Keep the single import site. Both commands consume the same array.
- I searched both scripts for `global_filter`, `lvmconfig`, `--config`, `devicesfile`, the three LVM commands and the volume helpers at lines 118-137. None of those helpers selects eligible devices. | Keep the option-array idiom at lines 416-420 and all ten rules. They match the R4.2 package default in order.
- No hunk, branch or repository test warrants deletion. The repository has no unit fixture. `lvmconfig-test.txt` cases 2-8 exercise the selection guard; `patched-stage-5-cases.txt` cases 1-7 check actual devices-file contents. | Keep the distinction between configuration checks and observed import behavior.
- A repeat `--finalize` can populate an existing empty devices file that `main` leaves empty (`container-empty-devices-file.txt:23-36,71-90`; installed-package case 4). The `-n` operator, refresh command, stage order, CLI defaults and existing tests remain unchanged. | Retain the disclosure of this behavior. The filter governs new imports; it does not remove previously listed devices.

CHOICE: n/a

VERDICT: ship
