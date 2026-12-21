# XL-028: Live Lab Verification of V-023-01

## LEAD V-023-01

LAB V-023-01: reproduced

**Important Qubes OS 4.3.2 deployment scope finding (from bare-metal `perf2bm` and `qubes-vmm-xen` packaging):**
- The code defect in trees `r44` (`qubes-vmm-xen` `main`, patch `0605-libxl-do-not-require-filling-backend_domid-to-remove.patch`) and `r43` (`qubes-vmm-xen` `release4.3`, patch `0606-libxl-do-not-require-filling-backend_domid-to-remove.patch`) **reproduces 100% as verifier `XV-023` predicted** whenever `xl devd` inside a Xen driver domain (`driver_domain = 1`) links against `libxenlight` built from `r44` or `r43` (3/3 non-Valgrind runs and 3/3 Valgrind runs on both `r44` and `r43`, covering `vif` detach, domain `destroy`, `vbd` block detach, and synchronous `X44-0218-02` heap use-after-free).
- **However, stock Qubes OS 4.3.2 VM driver domains (`fedora-44-xfce`, `debian-13-xfce`, `archlinux`) are NOT affected today.** `qubes-vmm-xen/.qubesbuilder` (on both `origin/release4.3` and `origin/main`) builds `xen.spec` (which applies patch `0606`/`0605`) only for `host` (`dom0`). Live tests on bare-metal Qubes OS 4.3.2 (`perf2bm`) confirmed that `fedora-44-xfce` runs Fedora Project's `xen-libs-4.21.2-6.fc44` / `xen-runtime-4.21.2-6.fc44`, `debian-13-xfce` runs Debian trixie's `libxenmisc4.20` / `xen-utils-4.20` (`4.20.3+127-gc42374a105-0+deb13u1`, with `qubes-vmm-xen-guest` only shipping `/etc/xen/xl.conf.qubes`), and `qubes-vmm-xen/archlinux/PKGBUILD.in` omits patch `0606`/`0605`. On unmodified `perf2bm`, client shutdown, live `qvm-prefs <qube> netvm <other>` (`0.21s`, exit 0), and `qvm-block detach` (`0.12s`, exit 0) all executed `vif-route-qubes offline`, cleared `nft` `allowed` and `downstream`, removed backend xenstore paths, and logged zero dom0 timeouts.
- **Additional detail observed:** `libxl__parse_backend_path` sets `dev->backend_kind` but leaves `dev->kind` at `0` (`LIBXL__DEVICE_KIND_NONE`), so the failed read path in `xldevd.log` is literally `/libxl/<domid>/device/none/<devid>/backend` (`Permission denied` from `/libxl/<domid>`).
- **Spoofing question settled:** Qubes patch `1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch` is applied in both `r43` (`xen/common/domctl.c`) and `r44` (`xen/common/domid.c`). It forbids explicit domid selection and refuses to wrap around after `DOMID_FIRST_RESERVED` (`32752`), so domid reuse cannot occur within a Qubes host boot; even when stale `"vif<domid>.0" . <ip>` elements remain in `nft` `ip qubes allowed`, a later qube cannot receive the reused domid to spoof the old address under Qubes Xen.
- **Relevance of the reproduced defect:** Patch `0605`/`0606`'s own commit message explicitly states that it is meant to keep `libxl__initiate_device_generic_remove` working `"outside the toolstack domain - specifically in the backend domain as part of the xendriverdomain service"`. Any driver domain running `qubes-vmm-xen`'s `libxenlight` (`r43`/`r44` builds, custom Fedora host-repo driver domains, or if patch `0605`/`0606` is upstreamed to Xen/distros) hits every one of the four failures below on every `vif`/`vbd` removal.

---

### 1. Where it ran, versions, and KSM state

#### A. Live nested Xen (`xenlab`) on `aws` — `r44` (Xen 4.22.0 + Qubes patch 0605) and `r43` (Xen 4.19.6 + Qubes patch 0606)
- **Host (`aws`):** `boot_id = 01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, `/sys/kernel/mm/ksm/run = 0` (`xenlab` also launches QEMU with `mem-merge=off`).
- **`XL-028-r44` (`xen44 release`):**
  - `hostname = xen44`, `boot_id = 3846f430-d697-431d-ba0b-0bcbe5e6b13c`, dom0 `/sys/kernel/mm/ksm/run = 0`
  - `xl info`: `xen_version : 4.22.0`, `xen_extra : .0`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `total_memory : 8191`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`
  - Xen banner (`xl dmesg`): `(XEN) Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:24:17 UTC 2026`
  - Dom0 & driver-domain userspace: `/usr/lib/libxenlight.so.4.22.0` (built from `r44`, not stripped), `/usr/sbin/xl`, `valgrind-3.24.0`, `nftables v1.1.3`, Linux `6.12.122+deb13-amd64` (Debian 13.8; `dpkg -l` does not list Xen because `xenlab` installs tools via `make install-tools`)
  - Kit differences vs bare-metal Qubes OS: nested Xen (KVM L1), Debian 13 dom0 using `xl` directly (not libvirt/qubesd), `vif-xl028` hotplug script mirroring `vif-route-qubes` `online`/`offline` `nft` updates, PVH driver domain (`driver_domain = 1`) running `r44`'s `/usr/sbin/xl devd` and `/usr/lib/libxenlight.so.4.22.0`.
- **`XL-028-r43` (`xen43 release`):**
  - `hostname = xen43`, `boot_id = 33c1c405-d9e1-485c-b617-d87bc82397a5`, dom0 `/sys/kernel/mm/ksm/run = 0`
  - `xl info`: `xen_version : 4.19.6`, `xen_extra : .6`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `total_memory : 8191`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`
  - Xen banner (`xl dmesg`): `(XEN) Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:27:19 UTC 2026`
  - Dom0 & driver-domain userspace: `/usr/lib/libxenlight.so.4.19.0` (built from `r43`, not stripped), `/usr/sbin/xl`, `valgrind-3.24.0`, `nftables v1.1.3`, Linux `6.12.122+deb13-amd64`

#### B. Bare-metal Qubes OS 4.3.2 (`perf2bm`) — stock Qubes deployment check
- `hostname = dom0`, `boot_id = e9a577f1-113b-43c8-89f9-a1968ce39ff8`, dom0 `/sys/kernel/mm/ksm/run = 0`
- Dom0 RPMs: `xen-hypervisor-4.19.6-9.fc41.x86_64`, `xen-libs-4.19.6-9.fc41.x86_64`, `xen-runtime-4.19.6-9.fc41.x86_64`, `libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`
- `xl info`: `xen_version : 4.19.6`, `xen_extra : .6`, `xen_scheduler : credit2`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share vmtrace gnttab-v1`, `nr_cpus : 6`, `total_memory : 32658`, `cc_compiler : gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`
- VM template packages observed inside throwaway NetVMs:
  - `fedora-44-xfce`: `xen-libs-4.21.2-6.fc44.x86_64`, `xen-runtime-4.21.2-6.fc44.x86_64` (Vendor: Fedora Project), `qubes-core-agent-networking-4.3.48-1.fc44.noarch`, `nftables-1.1.6-2.fc44.x86_64`
  - `debian-13-xfce`: `xen-utils-4.20` `4.20.3+127-gc42374a105-0+deb13u1`, `libxenmisc4.20` `4.20.3+127-gc42374a105-0+deb13u1`, `xen-utils-guest` `5.0.4-1+deb13u1`

---

### 2. Commands (reproducible by a fix lane)

On `aws` (run for `xen44` and/or `xen43`, before and after rebuilding `/usr/lib/libxenlight.so*` inside the VM and re-running `setup_xenlab_drvdom.sh` so `drvdom.img` gets the patched library):

```bash
# 1. Check capacity and boot xenlab VM (xen44 for r44, xen43 for r43)
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
xenlab start XL-FIX-r44 xen44 release

# 2. Copy the test scripts from R/XL-028/scripts/ and provision drvdom.img + client.img
S=/srv/qubes-lab/runs/completion-20261212/XL-028/scripts
xenlab copy XL-FIX-r44 "$S/setup_xenlab_drvdom.sh" /root/setup_xenlab_drvdom.sh
xenlab copy XL-FIX-r44 "$S/run_v023_01.py" /root/run_v023_01.py
xenlab copy XL-FIX-r44 "$S/vg_v023_01.py" /root/vg_v023_01.py
xenlab ssh XL-FIX-r44 "chmod +x /root/setup_xenlab_drvdom.sh && /root/setup_xenlab_drvdom.sh" < /dev/null

# 3. Run Check 0 (dom0-backed control) + 3 driver-domain removals (network-detach, destroy, block-detach + network-detach)
xenlab ssh XL-FIX-r44 "python3 -u /root/run_v023_01.py" < /dev/null

# 4. Run 3x Valgrind xl devd check (X44-0218-02 UAF triggered by V-023-01)
xenlab ssh XL-FIX-r44 "python3 -u /root/vg_v023_01.py" < /dev/null

# 5. Clean up
xenlab stop XL-FIX-r44
```

Expected pass criteria after a fix for `V-023-01` (with `r44`/`r43` `libxenlight` rebuilt and copied into `/root/drvdom.img`):
- `xl -vvv network-detach client1 0` and `xl -vvv block-detach client3 xvdb` exit `0` in `<2s` (no 10s `xswait timeout`).
- `drvdom` `/var/log/xen/xldevd.log` has zero `(null)/state` or `unable to read device state` errors.
- `drvdom` `/var/log/xen/vif-xl028.log` records matching `offline` entries for every `online` entry, and `nft list set ip qubes allowed` and `downstream` are empty after detach/destroy.
- `/local/domain/<drv_id>/backend/{vif,vbd}/<cid>` is removed by `xl devd`.
- Valgrind reports zero `Invalid read`/`Invalid write` on the freed nested `ao` during normal async removal (note `X44-0218-02` itself remains latent on synchronous error paths until fixed separately).

---

### 3. Decisive lines verbatim

#### A. `r44` (`XL-028-r44`, Xen 4.22.0 + patch 0605) — 3/3 reproduced (plus 3/3 under Valgrind)

**Run 1 (`xl -vvv network-detach client1 0`, domid 9 backed by `drvdom` domid 8) — `rc=1, elapsed=10.06s`:**
```text
[RUN 1 dom0 xl -vvv network-detach client1 0: rc=1, elapsed=10.06s]
  libxl: debug: libxl_device.c:1266:device_hotplug: Domain 9:Backend domid 8, domid 0, assuming driver domains
  libxl: debug: libxl_aoutils.c:88:xswait_timeout_callback: removal of backend path: xswait timeout (path=/local/domain/8/backend/vif/9/0)
  libxl: error: libxl_device.c:1419:device_destroy_be_watch_cb: Domain 9:timed out while waiting for /local/domain/8/backend/vif/9/0 to be removed
  libxl: error: libxl_device.c:1506:device_addrm_aocomplete: Domain 9:Unable to remove vif with id 0
  libxl_device_nic_del failed.
```

`drvdom` `/var/log/xen/xldevd.log`, `/var/log/xen/vif-xl028.log`, `nft`, and xenstore after Run 1:
```text
--- xldevd.log ---
libxl: error: libxl_xshelp.c:218:libxl__xs_read_checked: xenstore read failed: `/libxl/9/device/none/0/backend': Permission denied
libxl: error: libxl_xshelp.c:218:libxl__xs_read_checked: xenstore read failed: `(null)/state': Invalid argument
libxl: error: libxl_device.c:1103:libxl__initiate_device_generic_remove: Domain 9:unable to read device state from path (null)/state
--- vif-xl028.log ---
2026-12-21T15:01:22Z command=online vif=vif9.0 path=backend/vif/9/0 ip=10.137.0.14
--- nft allowed ---
table ip qubes {
	set allowed {
		type ifname . ipv4_addr
		elements = { "vif9.0" . 10.137.0.14 }
	}
}
--- nft downstream ---
table ip qubes {
	set downstream {
		type ipv4_addr
		elements = { 10.137.0.14 }
	}
}
[RUN 1 dom0 xenstore backend/vif/9/0 AFTER network-detach]
frontend = "/local/domain/9/device/vif/0"
frontend-id = "9"
online = "0"
state = "6"
```

**Run 2 (`xl -vvv destroy client2`, domid 10) — `rc=0, elapsed=10.07s`:**
```text
[RUN 2 dom0 xl -vvv destroy client2: rc=0, elapsed=10.07s]
  libxl: debug: libxl_device.c:1266:device_hotplug: Domain 10:Backend domid 8, domid 0, assuming driver domains
  libxl: debug: libxl_aoutils.c:88:xswait_timeout_callback: removal of backend path: xswait timeout (path=/local/domain/8/backend/vif/10/0)
  libxl: error: libxl_device.c:1419:device_destroy_be_watch_cb: Domain 10:timed out while waiting for /local/domain/8/backend/vif/10/0 to be removed
  libxl: error: libxl_domain.c:1587:devices_destroy_cb: Domain 10:libxl__devices_destroy failed
```
After Run 2, dom0's forced teardown removed `/local/domain/8/backend/vif/10`, while `drvdom` never ran `offline` and accumulated both stopped clients in `nft`:
```text
--- vif-xl028.log ---
2026-12-21T15:01:22Z command=online vif=vif9.0 path=backend/vif/9/0 ip=10.137.0.14
2026-12-21T15:02:00Z command=online vif=vif10.0 path=backend/vif/10/0 ip=10.137.0.15
--- nft allowed ---
		elements = { "vif9.0" . 10.137.0.14,
			     "vif10.0" . 10.137.0.15 }
--- nft downstream ---
		elements = { 10.137.0.14, 10.137.0.15 }
```

**Run 3 (`xl -vvv block-detach client3 xvdb` + `xl -vvv network-detach client3 0`, domid 11) — both `rc=1`, `10.03s` and `10.06s`:**
```text
[RUN 3 dom0 xl -vvv block-detach client3 xvdb: rc=1, elapsed=10.03s]
  libxl: error: libxl_device.c:1419:device_destroy_be_watch_cb: Domain 11:timed out while waiting for /local/domain/8/backend/vbd/11/51728 to be removed
  libxl: error: libxl_device.c:1506:device_addrm_aocomplete: Domain 11:Unable to remove vbd with id 51728
  libxl_device_disk_safe_remove failed.
[RUN 3 dom0 xl -vvv network-detach client3 0: rc=1, elapsed=10.06s]
  libxl: error: libxl_device.c:1419:device_destroy_be_watch_cb: Domain 11:timed out while waiting for /local/domain/8/backend/vif/11/0 to be removed
  libxl: error: libxl_device.c:1506:device_addrm_aocomplete: Domain 11:Unable to remove vif with id 0
  libxl_device_nic_del failed.
```
`drvdom` `xldevd.log` recorded identical failures for both `vbd/51728` and `vif/0`, leaving `/local/domain/8/backend/vbd/11/51728` behind and accumulating all three clients (`vif9.0`, `vif10.0`, `vif11.0`) in `nft allowed` and `downstream`:
```text
libxl: error: libxl_xshelp.c:218:libxl__xs_read_checked: xenstore read failed: `/libxl/11/device/none/51728/backend': Permission denied
libxl: error: libxl_xshelp.c:218:libxl__xs_read_checked: xenstore read failed: `(null)/state': Invalid argument
libxl: error: libxl_device.c:1103:libxl__initiate_device_generic_remove: Domain 11:unable to read device state from path (null)/state
libxl: error: libxl_xshelp.c:218:libxl__xs_read_checked: xenstore read failed: `/libxl/11/device/none/0/backend': Permission denied
libxl: error: libxl_xshelp.c:218:libxl__xs_read_checked: xenstore read failed: `(null)/state': Invalid argument
libxl: error: libxl_device.c:1103:libxl__initiate_device_generic_remove: Domain 11:unable to read device state from path (null)/state
```

**Valgrind on `r44` `/usr/sbin/xl -vvv devd -F` (3/3 removals: domids 18, 19, 20; normal-use ping 0% loss before each detach):**
```text
==237== Invalid write of size 8
==237==    at 0x48C8E42: libxl__ptr_add (in /usr/lib/libxenlight.so.4.22.0)
==237==    by 0x48C3119: libxl__xs_get_dompath (in /usr/lib/libxenlight.so.4.22.0)
==237==    by 0x48C7316: backend_watch_callback (in /usr/lib/libxenlight.so.4.22.0)
==237==    by 0x48D99F9: watchfd_callback (in /usr/lib/libxenlight.so.4.22.0)
==237==    by 0x48DA3FE: afterpoll_internal (in /usr/lib/libxenlight.so.4.22.0)
==237==    by 0x48DA599: eventloop_iteration (in /usr/lib/libxenlight.so.4.22.0)
==237==    by 0x48DB9AB: libxl__ao_inprogress (in /usr/lib/libxenlight.so.4.22.0)
==237==    by 0x48C7D8C: libxl_device_events_handler (in /usr/lib/libxenlight.so.4.22.0)
==237==    by 0x12C1E8: main_devd (in /usr/sbin/xl)
==237==    by 0x11655E: main (in /usr/sbin/xl)
==237==  Address 0x4e303c8 is 72 bytes inside a block of size 144 free'd
==237==    at 0x484787F: free (vg_replace_malloc.c:989)
==237==    by 0x48C6815: libxl__initiate_device_generic_remove (in /usr/lib/libxenlight.so.4.22.0)
==237==    by 0x48C72DC: backend_watch_callback (in /usr/lib/libxenlight.so.4.22.0)
...
==237==  Block was alloc'd at
==237==    at 0x484BBA3: calloc (vg_replace_malloc.c:1675)
==237==    by 0x48C8F26: libxl__zalloc (in /usr/lib/libxenlight.so.4.22.0)
==237==    by 0x48DC383: libxl__nested_ao_create (in /usr/lib/libxenlight.so.4.22.0)
==237==    by 0x48C6FDF: backend_watch_callback (in /usr/lib/libxenlight.so.4.22.0)
```
And the second use-after-free in `check_and_maybe_remove_guest` (`libxl_device.c:1640`, called at `1836`):
```text
==237== Invalid read of size 8
==237==    at 0x48C8DDF: libxl__ptr_add (in /usr/lib/libxenlight.so.4.22.0)
==237==    by 0x48C921A: libxl__vsprintf (in /usr/lib/libxenlight.so.4.22.0)
==237==    by 0x48C92F6: libxl__sprintf (in /usr/lib/libxenlight.so.4.22.0)
==237==    by 0x48C404A: check_and_maybe_remove_guest.part.0 (in /usr/lib/libxenlight.so.4.22.0)
==237==    by 0x48C768A: backend_watch_callback (in /usr/lib/libxenlight.so.4.22.0)
...
==237==  Address 0x4e303c8 is 72 bytes inside a block of size 144 free'd
```

#### B. `r43` (`XL-028-r43`, Xen 4.19.6 + patch 0606) — 3/3 reproduced (plus 3/3 under Valgrind)

Identical results on `XL-028-r43` (`drvdom` domid 2, clients domid 3, 4, 5):
- Run 1 (`xl -vvv network-detach client1 0`): `rc=1, elapsed=10.06s`, `timed out while waiting for /local/domain/2/backend/vif/3/0 to be removed`, `libxl_device_nic_del failed.`
- Run 2 (`xl -vvv destroy client2`): `rc=0, elapsed=10.07s`, `timed out while waiting for /local/domain/2/backend/vif/4/0 to be removed`, `libxl__devices_destroy failed`.
- Run 3 (`xl -vvv block-detach client3 xvdb` and `xl -vvv network-detach client3 0`): both `rc=1`, `10.03s` each, `timed out while waiting for /local/domain/2/backend/vbd/5/51728` and `/vif/5/0`, `vbd` backend directory left behind, `nft` retained all 3 clients (`vif3.0`, `vif4.0`, `vif5.0`), zero `offline` calls in `vif-xl028.log`.
- `drvdom` `xldevd.log`:
```text
libxl: error: libxl_xshelp.c:218:libxl__xs_read_checked: xenstore read failed: `/libxl/3/device/none/0/backend': Permission denied
libxl: error: libxl_xshelp.c:218:libxl__xs_read_checked: xenstore read failed: `(null)/state': Invalid argument
libxl: error: libxl_device.c:1103:libxl__initiate_device_generic_remove: Domain 3:unable to read device state from path (null)/state
```
- Valgrind on `r43` (`libxenlight.so.4.19.0`, 3/3 removals domids 12, 13, 14):
```text
==237== Invalid write of size 8
==237==    at 0x48C8AC2: libxl__ptr_add (in /usr/lib/libxenlight.so.4.19.0)
==237==    by 0x48C2D09: libxl__xs_get_dompath (in /usr/lib/libxenlight.so.4.19.0)
==237==    by 0x48C6F16: backend_watch_callback (in /usr/lib/libxenlight.so.4.19.0)
...
==237==  Address 0x4e2c358 is 72 bytes inside a block of size 144 free'd
==237==    at 0x484787F: free (vg_replace_malloc.c:989)
==237==    by 0x48C6415: libxl__initiate_device_generic_remove (in /usr/lib/libxenlight.so.4.19.0)
```
and `check_and_maybe_remove_guest.part.0` (`0x48C3C0B` / `0x48C3C4A`) reading the same freed 144-byte nested `ao` block.

#### C. Stock bare-metal Qubes OS 4.3.2 (`perf2bm`) — unaffected because VM templates ship distro `libxenlight`

- `fedora-44-xfce` NetVM (`xen-libs-4.21.2-6.fc44.x86_64`, Vendor: Fedora Project):
```text
=== TEST 2: LIVE NETVM SWITCH (qvm-prefs netvm while running) ===
qvm-prefs netvm rc=0 elapsed=0.21s
app1 netvm now: e2e-xl028-net2
--- net1 state after live netvm switch ---
xldevd.log:
libxl: error: libxl_xshelp.c:242:libxl__xs_rm_checked: xenstore rm failed: `libxl/923': Permission denied
vif hooks:
2026-12-21T14:50:03Z args: online vif923.0 vif 10.137.0.13
2026-12-21T14:50:10Z args: offline vif923.0 vif 10.137.0.13
nft allowed:
table ip qubes {
	set allowed {
		type ifname . ipv4_addr
	}
}
nft downstream:
table ip qubes {
	set downstream {
		type ipv4_addr
	}
}
xenstore backend/vif:
xenstore-ls: xs_directory (/local/domain/921/backend/vif): No such file or directory
=== TEST 3: BLOCK ATTACH & DETACH FROM DRIVER DOMAIN (net1 -> app1) ===
qvm-block detach rc=0 elapsed=0.12s
```
- `debian-13-xfce` NetVM (`libxenmisc4.20` `4.20.3+127-gc42374a105-0+deb13u1`, Debian trixie): client shutdown took `2.06s`, logged `offline vif920.0 vif 10.137.0.14`, emptied `nft` `allowed` and `downstream`, removed `/local/domain/919/backend/vif`, and produced zero dom0 `libxl-driver.log` timeouts.

---

### 4. Normal-use check

1. **Dom0-backed control on both `XL-028-r44` and `XL-028-r43` (`Check 0`):**
   - `client-ctrl` booted with `vif` backed by dom0 (where `/libxl/<domid>` is readable), pinged `10.137.0.1` (`2 packets transmitted, 2 received, 0% packet loss`), and `xl -vvv network-detach client-ctrl 0` succeeded with `rc=0` in `0.21s` (`r44`) and `0.17s` (`r43`), invoked `/etc/xen/scripts/vif-xl028 offline`, emptied `nft` `allowed` and `downstream`, and removed `/local/domain/0/backend/vif`.
2. **Driver-domain normal add/online path on both `XL-028-r44` and `XL-028-r43`:**
   - Before every removal (Runs 1–3 and Valgrind Runs 1–3), `xl devd` inside `drvdom` ran `vif-xl028 online`, populated `nft` `allowed` and `downstream`, brought up `vif<domid>.0`, and each client verified `ping -c 2 -W 2 10.137.0.1` with `2 packets transmitted, 2 received, 0% packet loss` (and Run 3 confirmed `/dev/xvdb` attached cleanly in `client3`).
3. **Bare-metal Qubes OS 4.3.2 (`perf2bm`):**
   - Throwaway `e2e-xl028-app1` pinged its NetVM gateway (`2 packets transmitted, 2 received, 0% packet loss`) before every shutdown and `qvm-prefs netvm` test.

---

### 5. Evidence tier and raw logs

- **Evidence tier:**
  - `r44` and `r43` defect reproduction: **live nested Xen (`xenlab`, KSM off on both host and dom0) with real C `xenstored`, real PVH driver domain (`driver_domain = 1`), unmodified `r44`/`r43` `xl` + `libxenlight`, real `nftables`, and live Valgrind 3.24.0 memory checking**.
  - Stock Qubes OS 4.3.2 scope check: **live bare-metal Qubes OS 4.3.2 (`perf2bm`, KSM off) with unmodified dom0 and `fedora-44-xfce`/`debian-13-xfce` AppVMs**, corroborated by `qubes-vmm-xen` packaging files (`.qubesbuilder`, `xen.spec.in`, `archlinux/PKGBUILD.in`, `qubes-vmm-xen-guest`).
- **Raw logs in `R/XL-028/logs/`:**
  - `XL-028-r44-v023-01.log`, `XL-028-r44-valgrind.log`, `XL-028-r44-xl-dmesg.log`, `XL-028-r44-xl-info.log`
  - `XL-028-r43-v023-01.log`, `XL-028-r43-valgrind.log`, `XL-028-r43-xl-dmesg.log`, `XL-028-r43-xl-info.log`
  - `perf2bm-stock-fedora-debian.log`, `perf2bm-stock-netvm-block.log`
- **Scripts in `R/XL-028/scripts/`:**
  - `setup_xenlab_drvdom.sh`, `run_v023_01.py`, `vg_v023_01.py`, `stock_q43_check.sh`
