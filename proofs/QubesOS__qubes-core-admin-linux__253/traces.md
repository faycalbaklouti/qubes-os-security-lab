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

</details>
