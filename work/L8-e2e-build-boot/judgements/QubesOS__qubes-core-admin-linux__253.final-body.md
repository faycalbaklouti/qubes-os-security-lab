Raise dom0's `xen_gntalloc` limit from 1024 to 65536 pages, so a qube that stalls dom0-to-qube calls can't fill the grant pool and stop new qubes from starting.

`dom0` loads `xen_gntalloc` at Linux's 1024-page (4 MiB) default, whereas VMs and stubdomains already raise it. Each `dom0` `qrexec-client` server uses 33 pages and each running qube's `qubesdb-daemon` uses 3, so the pool holds about 31 concurrent dom0-to-qube calls, fewer with many qubes running. A clock qube that stalls `qubes.GetDate` calls (QubesOS/qubes-issues#11373) fills it, after which new qubes and new dom0-to-qube calls fail. 65536 pages (256 MiB) leaves room for about 2,000 such calls and still keeps a bound.

There are three pieces because dom0 loads `xen-gntalloc` from the initramfs:

- `/usr/lib/modprobe.d/00-qubes-xen-gntalloc.conf` (`limit=65536`, sorting before `/etc/modprobe.d/` admin overrides) applies once the initramfs is rebuilt.
- Until then, a udev rule raises the limit on the module `add` event that boot coldplug replays after switch-root, but only while it is still 1024. An admin override of exactly 1024 is raised too.
- `%post` raises it right away on a Xen `dom0`.

Installed RPMs in a Qubes OS 4.3.2 dom0:

| Check | Stock `f2120f6` | This PR `6b50105` |
|---|---|---|
| `limit` after install | 1024 | 65536 (set by `%post`) |
| Allocate 2,048 pages via `/dev/xen/gntalloc` | `No space left on device` | `READY ... count=2048` |
| `udevadm trigger --settle --action=add` with `limit=1024` | no rule installed | raised to 65536 |
| Admin override `limit=131072` in `/etc/modprobe.d` | not run | stays 131072 after udev, `%post` and `modprobe -c` |

This dom0 ran nested under KVM (Xen 4.19.6, kernel 6.18.64-1.qubes.fc41.x86_64); the run is a functional limit test. No reboot was done, so the initramfs and boot-time coldplug paths were only exercised through `udevadm trigger`. An earlier udev check in a Qubes 4.3.2 dom0 (systemd 256.17) also showed a custom 2048 left unchanged and a `change` event doing nothing. Tests: `./run-tests.sh` (48/48), `kmod`/`modprobe -c`, `udevadm verify`, `pylint 10.00/10` and `mypy`.

Record and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/98143e2238e05d841384e4ef3ec0c4513ac958a7/proofs/QubesOS__qubes-core-admin-linux__253/README.md

Related to QubesOS/qubes-issues#11373

Full traces of the runs above (verbatim; lab host names removed):

<details><summary>Before: stock qubes-core-dom0-linux RPM (limit=1024 -> ENOSPC at 2048 pages)</summary>

```text
=== QubesOS/qubes-core-admin-linux#253 Live dom0 End-to-End Proof ===
Date (UTC): 2026-12-12T11:45:12Z
Host: Qubes OS 4.3.2 dom0 (KSM enabled on L0 KVM host; functional xen_gntalloc limit test)
Kernel: 6.18.64-1.qubes.fc41.x86_64
release                : 6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
Pre-existing dom0 RPM: qubes-core-dom0-linux-4.4.1-1.stock.a2ff2c3b2864.fc41.x86_64
Stock base SHA: f2120f69f8fa906698d994c68880c48a2ee87ddd
PR #253 head SHA: 6b501059a2687d66108091469b658ff1cdeec568
Initial /sys/module/xen_gntalloc/parameters/limit: 1024

--- 1. BEFORE:Stock qubes-core-dom0-linux RPM (f2120f69f8fa906698d994c68880c48a2ee87ddd) ---
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-dom0-linux-4.4.1-1.stock.a2########################################
Cleaning up / removing...
qubes-core-dom0-linux-4.4.1-1.stock.a2########################################
qubes-core-dom0-linux-4.4.1-1.stock.a2ff2c3b2864.fc41.x86_64
limit=1024
ls: cannot access '/usr/lib/modprobe.d/00-qubes-xen-gntalloc.conf': No such file or directory
ls: cannot access '/usr/lib/udev/rules.d/50-qubes-xen-gntalloc.rules': No such file or directory
Allocating 2048 grant pages via /dev/xen/gntalloc (rc=1): IOCTL_GNTALLOC_ALLOC_GREF: No space left on device
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/98143e2238e05d841384e4ef3ec0c4513ac958a7/proofs/QubesOS__qubes-core-admin-linux__253/trace-before-stock.log

</details>

<details><summary>After + regression: PR #253 RPM (%post, 2048-page alloc, udev rule, custom 131072 override)</summary>

```text
=== QubesOS/qubes-core-admin-linux#253 Live dom0 End-to-End Proof ===
Date (UTC): 2026-12-12T11:45:12Z
Host: Qubes OS 4.3.2 dom0 (KSM enabled on L0 KVM host; functional xen_gntalloc limit test)
Kernel: 6.18.64-1.qubes.fc41.x86_64
release                : 6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
Pre-existing dom0 RPM: qubes-core-dom0-linux-4.4.1-1.stock.a2ff2c3b2864.fc41.x86_64
Stock base SHA: f2120f69f8fa906698d994c68880c48a2ee87ddd
PR #253 head SHA: 6b501059a2687d66108091469b658ff1cdeec568
Initial /sys/module/xen_gntalloc/parameters/limit: 1024

--- 2. AFTER:Upgrade to PR #253 qubes-core-dom0-linux RPM (6b501059a2687d66108091469b658ff1cdeec568) ---
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-dom0-linux-4.4.1-1.pr253.6b########################################
Cleaning up / removing...
qubes-core-dom0-linux-4.4.1-1.stock.a2########################################
qubes-core-dom0-linux-4.4.1-1.pr253.6b501059a268.fc41.x86_64
limit immediately after RPM %post: 65536
-rw-r--r-- 1 root root 253 Dec 12 09:22 /usr/lib/modprobe.d/00-qubes-xen-gntalloc.conf
-rw-r--r-- 1 root root 300 Dec 12 09:22 /usr/lib/udev/rules.d/50-qubes-xen-gntalloc.rules
options xen_gntalloc limit=65536
Allocating 2048 grant pages via /dev/xen/gntalloc (rc=0): READY base_gref=2100 count=2048 contig=0

--- 3. REGRESSION A: udev rule 50-qubes-xen-gntalloc.rules raises default 1024 -> 65536 on module add ---
Before udevadm trigger: limit=1024
After udevadm trigger --settle (from 1024): limit=65536

--- 4. REGRESSION B: Custom administrator override (limit=131072) is preserved by udev rule, %post, and modprobe.d sort order ---
After udevadm trigger + RPM reinstall with custom 131072: limit=131072
modprobe -c order (last line wins in kmod):
options xen_gntalloc limit=65536
options xen_gntalloc limit=131072
=== PR #253 LIVE DOM0 PROOF COMPLETE ===
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/98143e2238e05d841384e4ef3ec0c4513ac958a7/proofs/QubesOS__qubes-core-admin-linux__253/trace-after-pr253.log

</details>

Written with AI assistance.
