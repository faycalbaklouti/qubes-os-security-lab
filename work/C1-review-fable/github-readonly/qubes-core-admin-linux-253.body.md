`dom0` loads `xen_gntalloc` at Linux's 1024-page (4 MiB) default, whereas VMs and stubdomains already raise it. Each `dom0` `qrexec-client` server uses 33 pages and each `qubesdb-daemon` uses 3 pages, leaving little headroom.

Ship `/usr/lib/modprobe.d/00-qubes-xen-gntalloc.conf` (`limit=65536`, sorting before `/etc/modprobe.d/` admin overrides), a companion udev rule, and a `%post` sysfs bump guarded to real Xen `dom0`.

Tested with `./run-tests.sh` (`48/48`), `kmod`/`modprobe -c`, `udevadm verify`, `pylint 10.00/10`, `mypy`, and `0` merge conflicts across open PRs. Not installed on a live `dom0`.

Related to QubesOS/qubes-issues#11373

Written with AI assistance.
