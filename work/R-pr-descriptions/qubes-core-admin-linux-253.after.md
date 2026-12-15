`dom0` loads `xen_gntalloc` at Linux's 1024-page (4 MiB) default, whereas VMs and stubdomains already raise it. Each `dom0` `qrexec-client` server uses 33 pages and each running qube's `qubesdb-daemon` uses 3, so the pool holds about 31 concurrent dom0-to-qube calls, fewer with many qubes running. A clock qube that stalls `qubes.GetDate` calls (QubesOS/qubes-issues#11373) fills it, after which new qubes and new dom0-to-qube calls fail. 65536 pages (256 MiB) leaves room for about 2,000 such calls and still keeps a bound.

There are three pieces because dom0 loads `xen-gntalloc` from the initramfs:

- `/usr/lib/modprobe.d/00-qubes-xen-gntalloc.conf` (`limit=65536`, sorting before `/etc/modprobe.d/` admin overrides) applies once the initramfs is rebuilt.
- Until then, a udev rule raises the limit on the module `add` event that boot coldplug replays after switch-root, but only while it is still 1024. An admin override of exactly 1024 is raised too.
- `%post` raises it right away on a Xen `dom0`.

Tested with `./run-tests.sh` (`48/48`), `kmod`/`modprobe -c`, `udevadm verify`, `pylint 10.00/10` and `mypy`. The udev rule was also run in a Qubes 4.3.2 dom0 (systemd 256.17): with the rule file installed, `udevadm trigger --action=add /sys/module/xen_gntalloc` raised the limit from 1024 to 65536, left a custom 2048 unchanged, and a `change` event did nothing. The package was not built or installed, and no reboot was done.

Related to QubesOS/qubes-issues#11373

Written with AI assistance.