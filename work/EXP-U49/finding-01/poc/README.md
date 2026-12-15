# EXP-U49-01 PoC & Verification Logs

- `11-helper-failure-modes.sh` + `11-helper-failure-modes.log`: reproduces before-fix `zvol_is_qubes_volume` fail-open behavior on Qubes zvol partitions `p1`–`p9` (`volmode=full`), on whole-disk `volmode=dev` Qubes zvols when `zvol_id` returns non-zero (`mdadm`, `lvm pvscan`, `/dev/disk/by-uuid` hijack, `qvm-block ls` `dom0:zd*` pollution matching `QubesOS/qubes-issues#10013`), and on `zvol_open_timeout_ms=1` `-ERESTARTSYS` contention, plus fail-closed false positives on non-Qubes dom0 zvols (`p10`–`p15` and space-named datasets).
- `08-create-qube-and-baseline.log`: `lsinitrd` output showing stock `initramfs-6.18.66-2.qubes.fc41.x86_64.img` lacks `11-qubes-ignore-zvol-devices.rules` and `zvol_is_qubes_volume`.
- `13-verify-patches-and-regression.sh` + `13-verify-patches-and-regression.log`: post-patch verification across all four helper test cases, dracut `lsinitrd` check, and normal-use AppVM regression.
