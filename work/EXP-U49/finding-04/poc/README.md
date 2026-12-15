# EXP-U49-04 PoC & Verification Logs

- `10b-revert-backup-props.sh` + `10b-revert-backup-props.log` (Step 7b) & `10c-pool-edge-cases.sh` + `10c-pool-edge-cases.log` (Steps 7a, 7c): pre-fix reproduction of pre-existing container `mountpoint` (`<mountpoint>/<vm>` mounted in dom0) and `volmode=full` retention.
- `13-verify-patches-and-regression.sh` + `13-verify-patches-and-regression.log` & `13b-finish-patch3-and-regression.log`: post-fix verification of container properties (`mountpoint=none`, `volmode=dev`, `snapdev=hidden`, `org.qubes-os:part-of-qvm-pool=true`), `snap_on_start_forensics` pool default propagation, root-pool `destroy()` preservation while child datasets remain, and full AppVM lifecycle + `TC_01_ZFSPool_solidstate` regression.
