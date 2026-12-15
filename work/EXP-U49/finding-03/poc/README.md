# EXP-U49-03 PoC & Verification Logs

- `09-plant-hostile-payloads.sh` + `09-plant-hostile-payloads.log` (Cases 1 & 6): guest writes `pv-qubes_dom0.img` (`VG qubes_dom0`) and `pv-u25-guestvg.img` to its `private` and `volatile` zvols; records `pvs` / `lvs` with default `/etc/lvm/devices/system.devices` vs `--config devices/use_devicesfile=0`.
- `10-lifecycle-and-snapdev.log` (Step 2): shows `snapdev=visible` also exposing read-only snapshot `/dev/zd*` nodes to non-devicesfile `lvm` scans.
- `12b-post-reboot-1.log`: shows halted `u49-lvm/private` (`/dev/zd0`) still scanned immediately after dom0 reboot when `use_devicesfile=0`.
