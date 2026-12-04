# Hostile Opposite-Family Security & Regression Review — Saturation Lane S3

- **Reviewer:** `gemini/gemini-4-carbon`
- **Date:** 2026-12-04
- **Target Lane:** `/srv/qubes-lab/runs/saturation-20261204/lane-s3/`
- **Verification Workspace:** `/srv/qubes-lab/runs/saturation-20261204/verify-gemini-s3/`
- **Isolation Check:** `/srv/qubes-lab/tracker/`, `/srv/qubes-lab/repos/`, `dom0`, and `lane-s3/` were strictly read-only (`sha256sum -c` verified unchanged before and after).

---

## 1. Per-Item Verdict Summary

| Item | Patch(es) | Verdict | Threat-Model / Claim Check | `git am --whitespace=error` | Kbuild `-Werror` | Hostile Edge-Case Suite |
|---|---|---|---|---|---|---|
| **S3-01** (`usbip-host` `stub_rx.c` / `stub_tx.c` unlink vs completion UAF) | `K1` (`S3-01-K1-*.patch`) | **PASS** | Genuine cross-qube (`AppVM -> sys-usb`) kernel UAF/DoS; correctly marked **Not a QSB** (no live Qubes repro in lane; public prior art by djnn.sh, 2026-05-22). | PASS (clean on `ba4fc73ae` + 14 tracker patches) | PASS (`0` warnings/errors) | PASS (`logs/S3-01-K1-hostile.log`: PRE exit `1` -> POST exit `0`, 7 hostile subtests) |
| **S3-02** (`xen-pciback` `conf_space.c` negative/OOB config-space offset) | `K2` (`S3-02-K2-*.patch`) | **PASS** *(minor text precision note on `-0xf0` vs `-0xff0` on AMD Fam10h–16h)* | Genuine upstream bug; correctly marked **Not a QSB** (blocked by uncompromised Linux stubdom sysfs `pread`/`pwrite`; requires compromised stubdom or PV driver domain). | PASS (clean on top of `K1` and `11331f`) | PASS (`0` warnings/errors) | PASS (`logs/S3-02-K2-hostile.log`: PRE exit `1` -> POST exit `0`, `int32_t` + AMD ECS sweep) |
| **S3-03** (`qubes-linux-utils` `u2mfn.ko` `__free_page` virtual-address free) | `U1` (`S3-03-U1-*.patch`) | **PASS** *(endorse dropping `u2mfn` from `stable-6.18` rather than shipping `U1` alone)* | Genuine bug in shipped `updates/u2mfn.ko`; correctly marked **Not a QSB** (module unused and not loaded by default; intra-qube). **Note:** `U1` alone leaves `/proc/u2mfn` (`0666`) leaking unzeroed kernel pages and calling `apply_to_page_range()` without `mmap_lock`/`TASK_SIZE` bounds — integrators should drop `u2mfn` from `stable-6.18` `kernel.spec.in` as recommended by `findings.md`. | PASS (clean on `qubes-linux-utils` `97271bab`) | PASS (`0` C warnings/errors) | PASS (`logs/S3-03-U1-hostile.log`: PRE exit `-6` -> POST exit `0`) |
| **S3-04** (`qubes-dummy-psu` `/dev/dummy_psu` locking, UAF, OOB, NULL, `0777`, NUL-term, `-Werror`) | `D0`–`D5` (`S3-04-D0..D5-*.patch`) | **PASS** *(with 1-line companion hardening diff `.owner = THIS_MODULE`)* | All 6 patches verified genuine and regression-free for `qubes-psu-client` on **both** `4602afb` (`main`) and `49475d8` (`stable-6.18`); correctly marked **Not a QSB** (opt-in intra-qube service). Preexisting omission of `.owner = THIS_MODULE` on `dummy_psu_fops` allows `rmmod` while `/dev/dummy_psu` is open (companion diff below). | PASS (clean on both `4602afb` and `49475d8`) | PASS (`0` warnings/errors on both `4602afb` and `49475d8`) | PASS (`logs/S3-04-D0-D5-hostile-{4602afb,49475d8}.log`: PRE exit `1` -> POST exit `0`) |
| **S3-05** (`qubes-linux-kernel` `xen-pciback-pm-suspend.patch` NULL `dev_data` deref) | `K3` (`S3-05-K3-*.patch`) | **PASS** | Reachable even with `CONFIG_XEN_PCIDEV_BACKEND=m` when loaded with `hide=(SBDF)` and `pcistub_init_device()` fails; correctly marked **No security impact demonstrated (robustness)**. | PASS (clean on top of `K2`) | PASS (`0` warnings/errors) | PASS (`logs/S3-05-K3-hostile.log`: PRE SEGV -> POST exit `0`, 6 PM cases) |

---

## 2. Patch Stack, `git am --whitespace=error`, & Strict Kbuild `-Werror` Verification

All verification builds were executed independently inside `/srv/qubes-lab/runs/saturation-20261204/verify-gemini-s3/`:

1. **Kernel Patch Stack (`ba4fc73ae` + 14 verified tracker patches + `K1`–`K3`):**
   - Cloned `/srv/qubes-lab/tcb/linux-6.18` at `ba4fc73ae` (`Linux 6.18.65` + all 18 Qubes `stable-6.18` patches).
   - Applied all 14 patches in `/srv/qubes-lab/tracker/patches/verified/linux-kernel/*.patch` (`11315`, `11328a`–`c`, `11329a`–`d`, `11331b`–`g`) via `git am --whitespace=error` -> tree `f697b3966da5c1b8e3d494bb65109eda1c511cd6` (exact match to `lane-s3` `s3-baseline^{tree}`).
   - Applied `S3-01-K1`, `S3-02-K2`, and `S3-05-K3` via `git am --whitespace=error` -> tree `0d40f99fde6aa79dcb22cb0139b4be328c2064df` (exact match to `lane-s3` `fix/security-hardening^{tree}`). Zero whitespace warnings or context fuzz.
2. **Out-of-Tree Module Patch Stacks (`git am --whitespace=error`):**
   - `qubes-dummy-psu`: `S3-04-D0..D5` applied cleanly with `git am --whitespace=error` on **both** `4602afb3f9ae` (`qubes-dummy-psu` `HEAD` / `qubes-linux-kernel` `main` gitlink) **and** `49475d88d94e` (`qubes-linux-kernel` `stable-6.18` gitlink shipped in `kernel-modules-6.18.65-1.qubes.fc41`).
   - `qubes-linux-utils` (`u2mfn`): `S3-03-U1` applied cleanly with `git am --whitespace=error` on `97271bab41f5` (`qubes-linux-kernel` `stable-6.18` `linux-utils` gitlink).
3. **Strict Kbuild (`KCFLAGS="-Wall -Wextra -Wno-unused-parameter -Werror"` against official `config-6.18.65-1.qubes.fc41.x86_64` + `Module.symvers`):**
   - Full log: `logs/kbuild-all-werror.log` and `logs/kbuild-builtin-tracker-compat.log`.
   - Zero warnings and zero errors across:
     - `drivers/xen/xen-pciback` (`xen-pciback.ko` — combines tracker `11331f` + `K2` + `K3`)
     - `drivers/usb/usbip` (`usbip-core.ko`, `usbip-host.ko`, `vhci-hcd.ko`, `usbip-vudc.ko` — combines tracker `11329c`, `11329d` + `K1`)
     - `drivers/block/xen-blkback`, `drivers/net/xen-netback`, `drivers/xen` (`xen-evtchn.ko`, `xen-gntdev.ko`, `xen-gntalloc.ko`, `xen-privcmd.ko`, `xen-scsiback.ko`, `xenfs.ko`, `xen-acpi-processor.ko`, `xen-front-pgdir-shbuf.ko`)
     - `drivers/block/xen-blkfront.o`, `drivers/net/xen-netfront.o`, `drivers/xen/events/events_base.o`
     - `dummy_psu.ko` (`4602afb + D0..D5` and `49475d8 + D0..D5`) and `u2mfn.ko` (`97271bab + U1`).
   - `scripts/checkpatch.pl --no-tree`: zero C style issues across all 10 patches (only expected `Missing Signed-off-by:` / `Co-authored-by:` commit-trailer notices if upstreaming to LKML).

---

## 3. Per-Item Hostile Security & Regression Analysis

### S3-01 (`K1`: `usbip-host` `stub_rx.c` / `stub_tx.c` URB unlink/completion UAF) — **PASS**

- **Attempted Refutation:**
  - Verified Qubes R4.3 `qubes-app-linux-usb-proxy` (`src/usb-export`, `qubes-rpc/qubes.USB`): `sys-usb` binds attached USB devices to `usbip-host.ko` (`CONFIG_USBIP_HOST=m`, `CONFIG_PANIC_ON_OOPS=y` in `config-6.18.65-1.qubes.fc41.x86_64`) and passes the bidirectional `qrexec` `SOCK_STREAM` FD directly to `/sys/bus/usb/devices/$busid/usbip_sockfd`. An attached client qube controls the USB/IP byte stream (`USBIP_CMD_SUBMIT` + `USBIP_CMD_UNLINK`).
  - Verified Linux `6.18.65` (`stub_rx.c:234-268`, `stub_tx.c:95-97`, `stub_main.c:288-322`): once `stub_recv_cmd_unlink()` sets `priv->unlinking = 1` and drops `sdev->priv_lock`, `stub_complete()` (either on another CPU immediately after unlock, or synchronously from `usb_unlink_urb()` on non-`HCD_BH` controllers) sees `priv->unlinking` and calls `stub_free_priv_and_urb(priv)`, freeing `priv`, `priv->urbs[]`, and `priv`'s URB reference before `stub_recv_cmd_unlink()` reads `priv->completed_urbs`, `priv->num_urbs`, `priv->urbs[i]`, and `priv->seqnum`.
  - Also verified the informational SG-split note in `findings.md`: every x86 PCI/virtual HCD enabled in Qubes R4.3 (`xhci`, `ehci`, `ohci`, `uhci`, `vhci_hcd`, `dummy_hcd`) sets `hcd->self.sg_tablesize = ~0` (`localmem_pool == NULL` on x86 PCI); only `xen-hcd` (pvUSB, unused by Qubes) and `sl811-hcd` (legacy embedded ISA/platform) leave `sg_tablesize == 0`.
- **Hostile Regression Audit of `K1`:**
  - **Spinlock / sleep safety:** `kmalloc_array(nr_urbs, sizeof(*urbs), GFP_ATOMIC)` uses `GFP_ATOMIC` under `spin_lock_irqsave(&sdev->priv_lock, flags)`. On `-ENOMEM`, `sdev->priv_lock` is properly unlocked before `usbip_event_add(&sdev->ud, SDEV_EVENT_ERROR_MALLOC)` (verified in `hostile_k1.c` Subtest 5). `usb_unlink_urb()` and `usb_put_urb()` run strictly outside `priv_lock`.
  - **Disassembly check (`stub_recv_cmd_unlink.isra.0` in `usbip-host.ko`):** Confirmed `priv->num_urbs` (`0x30(%r15)`) and `priv->completed_urbs` (`0x34(%r15)`) are each loaded once into registers under `priv_lock`, and `%r15` (`priv`) is never dereferenced by any instruction after `_raw_spin_unlock_irqrestore`.
  - **No `URB_FREE_BUFFER` double-free:** `masking_bogus_flags()` permits `URB_FREE_BUFFER`, and `urb_destroy()` (`drivers/usb/core/urb.c:24-25`) calls `kfree(urb->transfer_buffer)` if set. Because `stub_free_priv_and_urb()` frees `urb->transfer_buffer` and sets `urb->transfer_buffer = NULL` before dropping its URB ref, `K1`'s final `usb_put_urb(urbs[i])` sees `transfer_buffer == NULL` (verified under ASan in `hostile_k1.c` Subtests 1 & 2).
  - **No `ZERO_SIZE_PTR` dereference when `nr_urbs == 0`:** If `completed_urbs == num_urbs` (`nr_urbs == 0`), `kmalloc_array(0, ...)` returns `ZERO_SIZE_PTR` (`(void *)16`), both `0..nr_urbs` loops execute 0 iterations without dereferencing `urbs`, and `kfree(ZERO_SIZE_PTR)` is a no-op (verified in `hostile_k1.c` Subtest 4).
  - **No `udev` UAF in `dev_err(&urbs[i]->dev->dev, ...)`:** `sdev->udev` is pinned by `usb_get_dev()` in `stub_device_alloc()`, and `stub_disconnect()` -> `stub_shutdown_connection()` stops `ud->tcp_rx` synchronously via `kthread_stop_put()` before `usb_put_dev(sdev->udev)`.
  - **Minor non-blocking observation (preexisting, not a regression):** Because `priv` remains on `sdev->priv_init` with `priv->unlinking = 1` and `priv->seqnum = pdu->base.seqnum` until `stub_complete()` runs, a malicious client sending a second `CMD_UNLINK` targeting that new `pdu->base.seqnum` matches the already-unlinking `priv`, overwriting `priv->seqnum` and logging `-EBUSY` via `dev_err`. `K1` handles this with balanced refcounts and zero memory/list corruption (`hostile_k1.c` Subtest 6); optionally changing `if (priv->seqnum != pdu->u.cmd_unlink.seqnum)` to `if (priv->seqnum != pdu->u.cmd_unlink.seqnum || priv->unlinking)` avoids the `seqnum` clobber if desired upstream.

---

### S3-02 (`K2`: `xen-pciback` `conf_space.c` negative config-space offset) — **PASS**

- **Attempted Refutation:**
  - Checked `include/xen/interface/io/pciif.h:65-66` (`int32_t offset; int32_t size;` in shared grant page `struct xen_pci_sharedinfo`), `drivers/xen/xen-pciback/pciback_ops.c:333-350`, `drivers/pci/pci-sysfs.c:726,807`, `qemu-9.0.2/hw/xen/xen-host-pci-device.c`, `arch/x86/pci/{common.c,direct.c,mmconfig_64.c}`, and Xen `4.19.6` hypervisor (`xen/arch/x86/pv/emul-priv-op.c:224-261`, `xen/arch/x86/pci.c:72-100`).
  - **Caller reachability:** In Qubes R4.3 default HVM driver domains (`sys-net`/`sys-usb`), QEMU in the Linux stubdomain accesses config space through `/sys/bus/pci/devices/.../config`, where VFS `pread`/`pwrite` and `pci-sysfs.c` reject negative offsets. Reaching `xen-pciback` with a negative `op->offset` therefore requires either compromising the stubdomain kernel or running a PV driver domain (`virt_mode=pv`, where the driver domain owns `xen_pci_sharedinfo` directly). `lane-s3`'s **Not a QSB** classification is completely accurate.
  - **Xen 4.19.6 hypervisor check:** Confirmed in `xen/arch/x86/pci.c:88` (`pci_conf_write_intercept`: `if ( reg < 64 || reg >= 256 ) return 0;`) that Xen does **not** intercept PV dom0 config writes to registers `0x00..0x3f` (BARs `0x10..0x24`, ROM BAR `0x30`, `PCI_COMMAND` `0x04`), relying on `xen-pciback` to block guest BAR/command writes in `permissive` mode.
  - **Hardware precision note for advisory/commit wording:** `PCI_CONF1_ADDRESS(bus, devfn, reg)` (`arch/x86/pci/direct.c:17-19`) computes `((reg & 0xF00) << 16) | ... | (reg & 0xFC)`. For `offset = -0xf0` (`0xffffff10`), `(reg & 0xF00)` is `0xF00` (port `0xCF8` bits 27:24 = `0xf`). On Intel CPUs and on AMD Zen (`x86 >= 0x17`) under Xen PV dom0 (`emul-priv-op.c:28`), bits 27:24 are ignored so `-0xf0` hits BAR0 (`0x10`); on AMD Fam10h–16h (`0x10 <= x86 < 0x17`) with `MSR_AMD64_NB_CFG` `CF8_EXT_ENABLE` set, `-0xf0` hits extended register `0xf10`, whereas **`offset = -0xff0` (`0xfffff010`, `(reg & 0xF00) == 0`)** aliases BAR0 (`0x10`) universally on all x86 CPUs. In addition, on `segment != 0` (`pci_mmcfg_read`/`write`), `offset = -4096` (`-0x1000`) indexes into the adjacent PCI function's ECAM page (`devfn - 1`) even in non-permissive mode (for reads), and large negative offsets (e.g., `-0x40000000`) fault dom0's vmalloc guard space (`CONFIG_PANIC_ON_OOPS=y`).
- **Hostile Regression Audit of `K2`:**
  - `valid_request(int offset, int size)` checks `(size == 1 || size == 2 || size == 4)` before `(offset % size) == 0` (preventing `% 0` and `INT_MIN % -1` UB), and checks `offset >= 0 && offset <= PCI_CFG_SPACE_EXP_SIZE - size` (preventing `offset + size` signed overflow near `INT_MAX` while preserving full `0..4095` PCIe extended config access). Verified across full `int32_t` boundary matrix in `hostile_k2.c`.

---

### S3-03 (`U1`: `qubes-linux-kernel` `u2mfn.ko`) — **PASS** *(drop module on `stable-6.18`)*

- **Attempted Refutation:**
  - Verified across all Qubes repositories (`qubes-core-agent-linux`, `qubes-gui-agent-linux`, `qubes-core-vchan-xen`, `qubes-linux-utils`, `qubes-linux-kernel`): `u2mfn` has no users in R4.3 and was already removed from `qubes-linux-utils` `HEAD` and `qubes-linux-kernel` `main`, but `qubes-linux-kernel` `stable-6.18` (`kernel.spec.in:138,276-277,300-303,369-371`) still builds and packages `/lib/modules/6.18.65-1.qubes.fc41.x86_64/updates/u2mfn.ko` from `qubes-linux-utils` `97271bab`.
  - Confirmed the defect in `u2mfn.c:126,148`: `__get_free_page(GFP_KERNEL)` returns a direct-map virtual address stored in `f->private_data`, which `u2mfn_release()` passes to `__free_page()` (`struct page *`). Because `/proc/u2mfn` is mode `0666`, if root loads `u2mfn`, any local user can trigger kernel memory corruption on `close()`.
- **Hostile Audit of `U1` & Residual Surface:**
  - `U1` (`free_page((unsigned long)f->private_data)`) fixes the `u2mfn_release()` type confusion and passes all `mmap`/`release` error-path tests in `hostile_u2mfn.c`.
  - **Critical integrator guidance:** Shipping `u2mfn.ko` with `U1` alone is **not** sufficient to make `u2mfn.ko` safe if loaded, because `/proc/u2mfn` remains `0666` while:
    1. `u2mfn_mmap()` (`u2mfn.c:126,132`) maps an **unzeroed** `__get_free_page(GFP_KERNEL)` page into unprivileged userspace (4 KiB kernel memory disclosure per `open`+`mmap`, demonstrated in `logs/S3-03-U1-hostile.log`),
    2. `u2mfn_ioctl(U2MFN_GET_MFN_FOR_PAGE)` (`u2mfn.c:89`) calls `apply_to_page_range(current->mm, data, PAGE_SIZE, ...)` (`create=true`) on an unchecked user `unsigned long data` without `mmap_lock` or `data < TASK_SIZE` validation, and
    3. `u2mfn_mmap()` checks/sets `f->private_data` without per-file locking across processes sharing `struct file *`.
  - We therefore strongly endorse `findings.md`'s primary recommendation: **remove the `linux-utils`/`u2mfn` build from `qubes-linux-kernel` `stable-6.18` `kernel.spec.in` (matching `main`)** rather than shipping `u2mfn.ko` with `U1` alone.

---

### S3-04 (`D0`–`D5`: `qubes-dummy-psu` `/dev/dummy_psu`) — **PASS** *(with 1-line companion hardening diff)*

- **Attempted Refutation & Consumer Compatibility Check:**
  - Verified all defects (`D0` `-Wmissing-prototypes`/`-Waddress` build failure under `-Werror`, `D1` concurrent `IOCTL_PSU_REGISTER` UAF + post-register `psy->drv_data` NULL window during `power_supply_uevent()`, `D2` `i <= pobj->num_properties` off-by-one OOB past `props[MAX_PSU_PROPS]`, `D3` `IS_ERR(kzalloc())` NULL deref, `D4` `.mode = S_IRWXUGO` `0777`, `D5` unterminated 256-byte user buffers passed to `strtoenum()`, `%s`, and `strscpy()`).
  - Checked `D5`'s concurrency claim against `dummy_get_psp()`: because `D5` forces `propval.val[MAX_KEYLENGTH - 1] = '\0'` before `strscpy()`, `pobj->psp_val[psp].strval[MAX_KEYLENGTH - 1]` (zero-initialized by `kzalloc`) never receives a non-NUL byte even during concurrent lockless `sysfs_emit("%s\n", value.strval)` reads.
  - Checked all userspace consumers across all Qubes repos (`receiver/qubes-psu-client.c`, `qubes-psu-client@.service`, `module-load-dummy-psu.service`, `qubes-mgmt-salt-dom0-virtual-machines/qvm/sys-gui*.sls`): `qubes-psu-client` runs as `root` (`uid 0`), opens `/dev/dummy_psu` `O_RDWR`, and passes NUL-terminated `<256`-byte strings. Full `BAT0` + `AC0` consumer replay and 8-thread concurrent ioctl + sysfs reader stress tests pass with zero ASan/UBSan/LSan issues on **both** `4602afb + D0..D5` and `49475d8 + D0..D5` (`logs/S3-04-D0-D5-hostile-{4602afb,49475d8}.log`).
- **Additional Preexisting Defect Found During Hostile Review (Companion Hardening):**
  - `dummy_psu_fops` (`module/dummy_psu.c:724-730`) omits `.owner = THIS_MODULE`. In Linux `6.18.65` (`drivers/char/misc.c:131,161`, `include/linux/fs.h:2829`), `misc_open()` calls `fops_get(iter->fops)` (`try_module_get(fops->owner)`), which is a no-op when `.owner == NULL`.
  - Because `module-load-dummy-psu.service` defines `ExecStop=/sbin/rmmod dummy-psu` while `qubes-psu-client@.service` only has `After=module-load-dummy-psu.service` (no `BindsTo=`/`Requires=`), stopping `module-load-dummy-psu.service` or running `rmmod dummy_psu` while `qubes-psu-client` holds `/dev/dummy_psu` open succeeds with module refcount `0`, unmapping `dummy_psu.ko` while `file->f_op` and `psy->desc->get_property` (`dummy_get_psp`) are still live.
  - **Kbuild-verified (`-Werror`) surgical companion diff** (optional `D6` or squash into `D0`/`D4`):

```diff
--- a/module/dummy_psu.c
+++ b/module/dummy_psu.c
@@ -729,6 +729,7 @@ static long dummy_psu_ioctl(struct file *filep, unsigned int cmd,
 }
 
 static struct file_operations dummy_psu_fops = {
+	.owner = THIS_MODULE,
 	read: dummy_psu_read,
 	write: dummy_psu_write,
 	open: dummy_psu_open,
```

---

### S3-05 (`K3`: `qubes-linux-kernel` `xen-pciback-pm-suspend.patch` NULL deref) — **PASS**

- **Attempted Refutation:**
  - Tested whether `CONFIG_XEN_PCIDEV_BACKEND=m` in Qubes R4.3 makes `pcistub_init_devices_late()` unreachable. In `drivers/xen/xen-pciback/pci_stub.c:1708-1726`, `xen_pcibk_init()` under `#ifdef MODULE` still calls `pcistub_init()` while `initialize_devices == 0` *before* calling `pcistub_init_devices_late()`. Thus `modprobe xen-pciback hide='(SBDF)'` (or `xen-pciback.hide=(SBDF)`) binds matching devices onto `seized_devices`, and if `pcistub_init_device()` fails inside `pcistub_init_devices_late()`, `pci_set_drvdata(dev, NULL)` runs without unbinding the driver, causing `xen_pcibk_suspend_noirq()` to dereference `NULL` `dev_data` on suspend.
  - Default Qubes R4.3 (`startup-misc.sh`, `qubes/ext/pci.py`) binds devices via sysfs `new_slot` + `bind` after `initialize_devices == 1`, where `pcistub_probe()` propagates errors and does not leave an unbound `dev_data == NULL` device attached. `lane-s3` already classified `S3-05` as **"No security impact demonstrated (robustness)"**, which is completely accurate.
- **Hostile Regression Audit of `K3`:**
  - `if (dev_data && dev_data->pm_suspend)` matches `permissive_show()` and `qubes_exp_pm_suspend*_show()` in `pci_stub.c`, preserves `pci_save_state(pci_dev)`, and passes all 6 suspend/force/error combinations in `hostile_k3.c`.

*(Note on `S3-06`: Confirmed `lane-s3`'s rebase observation — Linux `6.18.66`'s `xen/gntdev` deadlock fix `7620a997e4` touches the `copy_to_user()` / `priv->lock` region in `gntdev_ioctl_map_grant_ref()` modified by tracker patch `11331c-linux-xen-gntdev.patch`, and `K1`–`K3` do not touch `gntdev.c`.)*

---

## 4. Reproduce Verification Suite

```sh
cd /srv/qubes-lab/runs/saturation-20261204/verify-gemini-s3
python3 run_hostile_tests.py
cat logs/hostile-summary.log
grep -E "^=== make|LD \[M\]|warning:|error:" logs/kbuild-all-werror.log
```
