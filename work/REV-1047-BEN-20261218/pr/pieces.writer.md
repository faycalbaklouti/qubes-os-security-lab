- AdminVM gets a read-only `virt_mode`, as Ben asked. On each access it returns the mode that dom0's kernel reports in `/sys/hypervisor/guest_type` ("pv" or "pvh"), or an empty string if that file can't be read.

---

On the same lab, `qvm-prefs dom0 virt_mode` printed "pv" and `admin.vm.property.Get` answered `default=True type=str pv`, and setting it was refused. With `dom0=pvh`, the nested dom0 hung before the disk unlock, so only the new unit test covers "pvh"; that test fails on main. After a new boot, the block, PCI and USB listings printed the same output as the benchmarked commits, with times in the same range.
