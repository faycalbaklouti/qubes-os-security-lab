> **Published research & Stage-1 prototype artifacts:** Verbatim booted nested-Xen `4.19.6` + Linux `6.18.66` PVH logs are in [`../traces/53-nested-xen-issue-9717-dev-xen-privcmd-evtchn-status-and-bind-static.txt`](../traces/53-nested-xen-issue-9717-dev-xen-privcmd-evtchn-status-and-bind-static.txt), and the 5-patch Stage-1 prototype diffs (`09`–`13`) are in [`../patches/verified/full-tcb-20261210/`](../patches/verified/full-tcb-20261210/README.md).

# Empirical Kernel and Hypervisor Security Impact of `/dev/xen/*` Permissions (`QubesOS/qubes-issues#9717`)

In Qubes OS 4.3.2 (`Linux 6.18.66` + `Xen 4.19.6-7`), any unprivileged process in the `qubes` group (`uid=1000`, `gid=qubes`, `CapEff=0`, no `sudo`, as in `user-sysmaint-split` or Kicksecure qubes) has read/write access to all six character devices under `/dev/xen` (`0660 root:qubes`), combined with the default VM kernel parameter `xen_privcmd.unrestricted`. Together, those settings allow an unprivileged `qubes`-group user to issue raw Ring-0 guest hypercalls straight to Xen through `/dev/xen/privcmd` and `/dev/xen/hypercall`, tear down live guest kernel event channels through an unguarded upstream `IOCTL_EVTCHN_BIND_STATIC` ioctl on `/dev/xen/evtchn`, write arbitrary keys under the qube's writable XenStore subtrees (`data/*`, `memory/meminfo`, `device/*`, `control/*`) through `/dev/xen/xenbus`, and alias writable `dom0`-targeted kernel grants or multi-map `dom0`-to-guest vchan grants through `/dev/xen/gntdev` and `/dev/xen/gntalloc`.

Adding `IOCTL_EVTCHN_STATUS` to `drivers/xen/evtchn.c` (as `@marmarek` suggested on `#9717`) and updating `qubes-core-vchan-xen` removes `libvchan`'s only need for `/dev/xen/privcmd` and `/dev/xen/hypercall`. We built and tested this Stage 1 hardening stack in booted nested-Xen 4.19.6 PVH guests running Linux 6.18.66: with `xen_privcmd.unrestricted` removed and `/dev/xen/privcmd` plus `/dev/xen/hypercall` locked to `0600 root:root`, unprivileged `uid=1000, gid=qubes` `libvchan` clients and servers connect, transfer data bidirectionally, and detect abrupt peer-domain destruction (`xl destroy`) in under a second with zero `privcmd` or `hypercall` file descriptors. Full `qubes`-group-to-root isolation inside a qube still requires Stage 2 (moving vchan and grant setup behind a kernel transport such as `AF_VSOCK` or a root broker daemon) because `/dev/xen/gntdev`, `/dev/xen/gntalloc`, and `/dev/xen/xenbus` remain `0660 root:qubes` in Stage 1.

---

## 1. Where `/dev/xen/*` Permissions and `xen_privcmd.unrestricted` Are Configured

1. `qubes-linux-utils/udev/udev-qubes-misc.rules` (installed as `/usr/lib/udev/rules.d/99-qubes-misc.rules`) and `qubes-linux-utils/udev/xen-devices-qubes.conf` (installed in `/usr/lib/tmpfiles.d/`) set `0660 root:qubes` on all six device nodes:
   - `/dev/xen/evtchn`
   - `/dev/xen/gntdev`
   - `/dev/xen/gntalloc`
   - `/dev/xen/privcmd`
   - `/dev/xen/xenbus`
   - `/dev/xen/hypercall`
2. Both files belong to the `qubes-utils` package (`qubes-linux-utils/rpm_spec/qubes-utils.spec.in:138-139`, `Summary: Common Linux files for Qubes Dom0 and VM`), so `0660 root:qubes` is applied in **both `dom0` and guest VMs**.
3. `xen_privcmd.unrestricted` is an upstream Linux `drivers/xen/privcmd.c` module parameter (`privcmd.c:76-79`), enabled by Qubes in two places:
   - `qubes-linux-utils/grub/grub.qubes-kernel-vm-support:9`: `GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX xen_privcmd.unrestricted"` (for in-VM GRUB kernels).
   - `qubes-linux-kernel/kernel.spec.in:476` on upstream `main` (`e5a69ec`, kernel 7.3.7): `def_kernelopts="$def_kernelopts xen_privcmd.unrestricted"` (for dom0-supplied PVH VM kernels).
4. Legacy `/proc/xen/privcmd` and `/proc/xen/xenbus` in `xenfs` (`drivers/xen/xenfs/super.c:50-59`) are created with `S_IRUSR | S_IWUSR` (`0600 root:root`), so `xenfs` does not re-expose `privcmd` or `xenbus` once `/dev/xen/*` permissions are tightened.

---

## 2. Per-Device Source Audit and Empirical Capabilities (`Linux 6.18.66` + `Xen 4.19.6-7`)

### 2.1 `/dev/xen/privcmd` and `/dev/xen/hypercall`

`drivers/xen/privcmd.c` and `drivers/xen/privcmd-buf.c` contain **zero** `capable(CAP_SYS_ADMIN)` checks anywhere in the driver (`grep -rn capable drivers/xen/` hits only `xen-balloon.c`, `pcpu.c`, `mcelog.c`, and `xenbus_dev_backend.c`).

In upstream Linux, guest kernels (`!xen_initial_domain()`) are protected by `restrict_driver()` (`drivers/xen/privcmd.c:1725-1737`), which runs `init_restrict()` (`lines 1693-1719`). In a normal guest without a stubdomain `target` XenStore key, `init_restrict()` sets `target_domain = DOMID_IDLE` and logs `"xen:xen_privcmd: No target domain found, blocking all hypercalls"` (`lines 1701-1706`). Every `privcmd_open()` then sets `data->domid = DOMID_IDLE` (`line 1593`), and `privcmd_ioctl_hypercall()` (`lines 101-103`) rejects all raw hypercalls with `-EPERM`:

```c
/* Disallow arbitrary hypercalls if restricted */
if (data->domid != DOMID_INVALID)
    return -EPERM;
```

When Qubes passes `xen_privcmd.unrestricted` (and kernel lockdown `LOCKDOWN_XEN_USER_ACTIONS` is inactive), `restrict_driver()` returns early at `drivers/xen/privcmd.c:1727-1732`:

```c
if (unrestricted) {
    if (security_locked_down(LOCKDOWN_XEN_USER_ACTIONS))
        pr_warn("Kernel is locked down, parameter \"unrestricted\" ignored\n");
    else
        return;
}
```

As a result, `target_domain` stays `DOMID_INVALID`, and any `uid=1000, gid=qubes` process with `CapEff = 0` can open `/dev/xen/hypercall` (`privcmd_buf_mmap()` at `drivers/xen/privcmd-buf.c:133-178`, which allocates pinned `GFP_KERNEL | __GFP_ZERO` pages mapped into user space) and invoke `privcmd_call(hypercall.op, arg[0..4])` (`privcmd.c:109-112`) directly into Xen as the guest domain (`current->domain`).

In Xen 4.19.6-7, hypercalls targeting `DOMID_SELF` (`src == target`) pass `xsm_default_action(XSM_TARGET, current->domain, d)` (`xen/include/xsm/dummy.h:84-86`) without `XSM_PRIV`. That exposes guest Ring-0 operations directly to unprivileged userspace:

| Hypercall | Xen 4.19.6-7 Source Anchor | Effect Available to `uid=1000, gid=qubes` (`CapEff=0`) |
|---|---|---|
| `HYPERVISOR_memory_op(XENMEM_add_to_physmap)` / `_batch` | `xen/common/memory.c:1093-1107, 1520-1599`; `xen/arch/x86/mm/p2m.c:1985-2104` | Passes `xatp_permission_check(DOMID_SELF)` in every PVH/HVM qube (`paging_mode_translate(d)`). With `XENMAPSPACE_gmfn`, `XENMAPSPACE_shared_info`, or `XENMAPSPACE_grant_table`, unhooks or frees (`guest_remove_page`) any `p2m_ram_rw` guest physical frame and maps another GFN over it in the EPT/NPT p2m (`p2m_add_page`), completely bypassing guest kernel page tables (`CR0.WP` / SMEP / SMAP). |
| `HYPERVISOR_memory_op(XENMEM_decrease_reservation)` / `XENMEM_remove_from_physmap` | `xen/common/memory.c:1422, 1440, 1601` | Unmaps arbitrary guest physical RAM pages out from under the running guest Linux kernel. |
| `HYPERVISOR_hvm_op(HVMOP_set_param)` / `HVMOP_set_evtchn_upcall_vector` | `xen/arch/x86/hvm/hvm.c:5101-5109` | Modifies guest HVM parameters and event-channel callback delivery vectors for `DOMID_SELF`. |
| `HYPERVISOR_event_channel_op(EVTCHNOP_close)` / `EVTCHNOP_reset` | `xen/common/event_channel.c:1339-1345, 1381-1403` | Closes individual kernel event channels (`xenstore`, `blkfront`, `netfront`, timers, IPIs) or resets the domain's entire event-channel table, bypassing `/dev/xen/evtchn` fd ownership. |
| `HYPERVISOR_sched_op(SCHEDOP_shutdown)` | `xen/common/sched/core.c:1892-1905` | Immediately halts, reboots, or crashes the entire qube (`domain_shutdown(current->domain, reason)`). |

(Note: Qubes's custom `XENMEM_get_mfn_from_pfn` hypercall in `qubes-vmm-xen/1200-hypercall-XENMEM_get_mfn_from_pfn.patch` checks `if (!is_hardware_domain(current->domain)) return -EPERM;` and is unreachable from a `domU`. `qubes-utils` also installs `99-qubes-misc.rules` in `dom0`, so `/dev/xen/privcmd` is `0660 root:qubes` there too. That is not a trust boundary: `qubes`-group users in `dom0` are the administrators and already have passwordless `sudo`. The reviewed Stage 1 patch therefore leaves `dom0` permissions unchanged.)

In our booted nested-Xen 4.19.6 + stock Linux 6.18.66 PVH probe (`logs/01-stock-qubes-pvh-probe.log`), a process that dropped all privileges to `uid=1000, gid=98 (qubes), CapEff=0000000000000000` opened `/dev/xen/privcmd` and `/dev/xen/hypercall`, mapped a hypercall buffer page, and executed both `HYPERVISOR_xen_version` (`0x40013` = Xen 4.19) and `HYPERVISOR_memory_op(XENMEM_current_reservation, DOMID_SELF)` (`49102` pages) directly through `IOCTL_PRIVCMD_HYPERCALL`.

### 2.2 `/dev/xen/xenbus`

`xenbus_file_write()` (`drivers/xen/xenbus/xenbus_dev_frontend.c:550-647`) performs no UID, group, capability, or path check. Every `XS_*` message written to `/dev/xen/xenbus` is forwarded over the guest kernel's single XenStore ring (`xenbus_dev_request_and_reply()`, `line 486`). Because `xenstored` authenticates requests solely by domain ID, `uid=1000, gid=qubes` inherits the entire domain's XenStore permissions (`tools/libs/light/libxl_create.c:881-979`, `libxl_device.c:188-196`, `qubes-core-admin/qubes/vm/qubesvm.py:3159-3163`):

- **Writable by `uid=1000, gid=qubes`:**
  - `data/*` (`libxl_create.c:962`, `rwperm` owned by `domid`): includes `data/vchan/<peer>/<port>/{ring-ref,event-channel}` used by root-owned `qrexec-agent` (port `512` and dynamic data vchans), `qubesdb-daemon` (port `111`), and `qubes-gui` (port `6000`). An unprivileged local process can pre-create, overwrite, watch, or change `XS_SET_PERMISSIONS` on any `data/vchan/*` node.
  - `memory/meminfo` and `memory/swapinfo` (`qubesvm.py:3159-3163`): allows `uid=1000` to spoof memory usage to `dom0`'s `qmemman` (normally written by root `meminfo-writer`).
  - `device/vif/<id>/*` and `device/vbd/<id>/*` (`libxl_device.c:188-192`, `frontend_perms` owned by `device->domid`): allows tampering with PV frontend `ring-ref`, `event-channel`, and `state` values.
  - `control/{shutdown,sysrq,feature-*}` (`libxl_create.c:937-959`).
- **Read-only to the guest (`roperm` owned by `dom0`, `XS_PERM_READ` for `domid`):** `/local/domain/<domid>`, `vm`, `cpu`, `memory` parent directory (`libxl_create.c:881-914`), empirically confirmed in `logs/01-stock-qubes-pvh-probe.log` (`write(data/track14-probe)=1`, `write(ro key "vm")_denied=1 EACCES`).

### 2.3 `/dev/xen/gntdev` and `/dev/xen/gntalloc` (Testing `@ArrayBolt3`'s Grant-Guessing Hypothesis)

`drivers/xen/gntalloc.c` (`gntalloc_ioctl_alloc`, `lines 269-339`) allows any opener to allocate up to `limit` (`1024` default, `line 73`) kernel pages and grant foreign access to any `domid`. `drivers/xen/gntdev.c` (`gntdev_ioctl_map_grant_ref` `lines 652-693`, `gntdev_mmap` `lines 1068-1174`, `gntdev_ioctl_grant_copy` `lines 971-1022`) allows mapping or copying foreign grant references with zero capability checks.

Checking `@ArrayBolt3`'s `#9717` hypothesis against `xen/common/grant_table.c` separates what Xen blocks from what Xen permits. Only point 1 was tested live (`logs/01`, check `[3]`); points 2 and 3 are source analysis and were not reproduced:

1. **Direct self-mapping of `blkfront` grants (`DOMID_SELF` mapping a grant targeted at `dom0`) is blocked by Xen:**
   In `_set_status_v1()` (`xen/common/grant_table.c:789-797`), `_set_status_v2()` (`lines 853-863`), and `acquire_grant_for_copy()` (`lines 2643-2645, 2803`), Xen checks `scombo.domid != ldomid` (and if already mapped, `map_grant_ref()` at `lines 1093-1097` checks `act->pin && act->domid != ld->domain_id`). When `blkfront` grants a page to `dom0` (`scombo.domid = 0`), an unprivileged process in `domU` (`ldomid != 0`) cannot map or `GNTTABOP_copy` that grant reference itself. Our live probe (`logs/01-stock-qubes-pvh-probe.log`, check `[3]`) confirmed that self-mapping a `dom0`-targeted grant via `/dev/xen/gntdev` fails with `EINVAL` (`GNTST_general_error`).
2. **Confused-deputy grant aliasing through `dom0` (`@ArrayBolt3`'s second scenario) IS permitted by Xen:**
   Look at `map_grant_ref()` in `xen/common/grant_table.c:1092-1140`:
   ```c
   /* If already pinned, check the active domid and avoid refcnt overflow. */
   if ( act->pin &&
        ((act->domid != ld->domain_id) ||
         (act->pin & GNTPIN_incr2oflow_mask(pin_incr)) ||
         (act->is_sub_page)) )
   {
       rc = GNTST_general_error;
       goto act_release_out;
   }
   ...
   act->pin += pin_incr;
   ```
   Xen explicitly allows **multiple concurrent writable mappings of the same grant reference by the same target domain** (`act->domid == ld->domain_id`). Grant references in Linux start at `GNTTAB_NR_RESERVED_ENTRIES = 8` and are allocated from a small dense integer pool. When `blkfront` grants a writable guest kernel page to `dom0` (`scombo.domid = 0`, `GTF_permit_access` without `GTF_readonly`, as used for every `BLKIF_OP_READ` destination page-cache page and for the `blkif` ring page itself), an unprivileged `uid=1000` user can advertise that `ring-ref = N` in `data/vchan/0/<port>/ring-ref` (via `/dev/xen/xenbus`, e.g. when `dom0` connects as a vchan client). Because `dom0` has `ld->domain_id == 0 == scombo.domid` (even while `blkback` in `dom0` already has `act->pin > 0` with `act->domid == 0`), Xen permits `dom0`'s `libxenvchan_client_init()` (`tools/libs/vchan/init.c:144-146, 465-466`) to map `gref = N` `PROT_READ | PROT_WRITE` and write `cli_live = 1`, `srv_notify`, and vchan stream bytes over the guest kernel's live `blkfront` ring or page-cache buffer.
3. **Intra-VM multi-mapping of grants shared TO the guest by `dom0` or peer VMs IS also permitted by Xen:**
   By the exact same `act->domid == ld->domain_id` rule (`grant_table.c:1093`), whenever `dom0` or another VM acts as vchan **server** and grants ring pages **to `domU`** (`scombo.domid == domU`) for a root daemon inside `domU` (for example, `qrexec-agent` connecting as data vchan client to `dom0`'s `qrexec-client`, or `qubesdb-daemon` in client mode), any `uid=1000, gid=qubes` process in `domU` can scan small `ref` IDs via `IOCTL_GNTDEV_MAP_GRANT_REF` on `/dev/xen/gntdev` (`dom = 0`) and map the live root-owned vchan pages `PROT_READ | PROT_WRITE` concurrently into its own address space.

### 2.4 `/dev/xen/evtchn` (Including Newly Found `IOCTL_EVTCHN_BIND_STATIC` Kernel IRQ Teardown Bug)

Standard `/dev/xen/evtchn` operations (`IOCTL_EVTCHN_UNBIND` at `drivers/xen/evtchn.c:522-543`, `IOCTL_EVTCHN_NOTIFY` at `lines 562-577`, and `evtchn_write()` unmasking at `lines 298-307`) look up `find_evtchn(u, port)` in the per-file-descriptor red-black tree (`u->evtchns`), preventing a caller from unbinding or notifying event channels owned by the kernel or other processes.

However, our line-by-line audit of `drivers/xen/evtchn.c` found a missing privilege check in `IOCTL_EVTCHN_BIND_STATIC` (`drivers/xen/evtchn.c:545-560`). The code below is identical in Qubes Linux 6.18.66 and in mainline Linux 7.4-rc6 (checked 2026-12-10).

**Evidence tier:** Point 1 (tearing down a live kernel event channel such as `xenbus` port 1 as `uid=1000, gid=qubes, CapEff=0`) is **reproduced live** pre-fix and post-fix in nested Xen 4.19.6 + Linux 6.18.66 PVH guests (`logs/06-live-evtchn-bind-static-pre-and-post.log`, excerpted in Section 4.3); point 2 (attaching to another userspace process's `/dev/xen/evtchn` port) is source analysis. This issue matters only where a `qubes`-group user is not already root-equivalent (for example `user-sysmaint-split`), and the fix belongs upstream (xen-devel / LKML), not in a QSB. A different lab fix for the same code path exists in `<lab>/tcb/linux-6.18` commit `11c76c1a8`; only one of the two should go upstream.

```c
case IOCTL_EVTCHN_BIND_STATIC: {
    struct ioctl_evtchn_bind bind;
    struct user_evtchn *evtchn;

    rc = -EFAULT;
    if (copy_from_user(&bind, uarg, sizeof(bind)))
        break;

    rc = -EISCONN;
    evtchn = find_evtchn(u, bind.port);
    if (evtchn)
        break;

    rc = evtchn_bind_to_user(u, bind.port, true);
    break;
}
```

Tracing `evtchn_bind_to_user(u, bind.port, true)` (`evtchn.c:405`) -> `bind_evtchn_to_irqhandler_lateeoi(..., IRQF_SHARED, ...)` (`drivers/xen/events/events_base.c:1448-1456`) -> `bind_evtchn_to_irq_chip(evtchn, chip, NULL, true)` (`events_base.c:1206-1235`) reveals two distinct bugs when `/dev/xen/evtchn` is `0660 root:qubes`:

1. **Closing live kernel event channels (`xenbus`, `blkfront`, `netfront`, `VIRQ_TIMER`, `IPI`):**
   Kernel IRQs are initialized by `xen_irq_init()` (`events_base.c:722-739`) with `info->refcnt = -1` and `info->is_static = false`, and registered without `IRQF_SHARED`. When `uid=1000` calls `IOCTL_EVTCHN_BIND_STATIC` on a live kernel `port`, `bind_evtchn_to_irq_chip()` (`lines 1229-1234`) hits `WARN_ON(info->type != IRQT_EVTCHN)` or `WARN_ON(info->refcnt < 0)`, leaves `info->refcnt == -1`, and **still returns `ret = info->irq`**. Next, `request_irq(irq, ..., IRQF_SHARED, ...)` (`line 1452`) fails with `-EBUSY` and calls `unbind_from_irq(irq)` -> `__unbind_from_irq()` (`lines 959-1008`). Because `info->refcnt` is `-1` (`<= 0`) and `info->is_static` is `false`, `__unbind_from_irq()` executes `xen_evtchn_close(evtchn)` and `xen_free_irq(info)`, permanently closing the running kernel driver's live Xen event channel and freeing its `irq_info`.
2. **Attaching to another userspace process's `/dev/xen/evtchn` port (such as root `qrexec-agent` or `qubes-gui`):**
   Ports bound through `/dev/xen/evtchn` have `info->type == IRQT_EVTCHN`, `info->refcnt == 1`, and `IRQF_SHARED`. Calling `IOCTL_EVTCHN_BIND_STATIC` from `uid=1000` on root's vchan port increments `info->refcnt` to `2`, succeeds in `request_irq(..., IRQF_SHARED, ...)`, and then calls `evtchn_make_refcounted(port, true)` (`events_base.c:1587-1600`), which overwrites `info->refcnt` back to `1` and sets `info->is_static = true`, letting `uid=1000` steal/notify root's event channel and corrupting the IRQ refcount on close.

Our Stage 1 kernel patch (`patches/0001-linux-xen-evtchn-add-IOCTL_EVTCHN_STATUS-and-harden-BIND_STATIC.patch`) gates `IOCTL_EVTCHN_BIND_STATIC` on `capable(CAP_SYS_ADMIN)` and makes `bind_evtchn_to_irq_chip()` return `-EINVAL` / `-EBUSY` instead of `info->irq` whenever `info->type != IRQT_EVTCHN` or `info->refcnt < 0`.

---

## 3. Complete Inventory of `/dev/xen/*` Callers Across All 206 Qubes and Whonix Repositories

Auditing every caller of `/dev/xen/*`, `libvchan_*`, `libxenvchan_*`, `xc_interface_open`, `xengnttab_open`, `xengntshr_open`, `xenevtchn_open`, and `xs_open` across all 206 repositories shows the exact split between root daemons and non-root `qubes`-group callers:

| Component & File | Runs Where / User | API Called | `/dev/xen/*` Nodes Actually Needed |
|---|---|---|---|
| `qubes-core-qrexec` `agent/qrexec-agent.c:411`, `qrexec-agent-data.c:226` | Guest VM, `uid=0` (`root`) | `libvchan_server_init`, `libvchan_client_init_async` | `evtchn`, `gntalloc`, `gntdev`, `xenbus` *(previously opened `privcmd` + `hypercall` only via `libvchan`)* |
| `qubes-core-qrexec` `agent/qrexec-fork-server.c:100` -> `qrexec-agent-data.c:226` | Guest VM, **`uid=1000` (`user`, `gid=qubes`)** | `libvchan_client_init_async` (data vchan per user qrexec service call) | `evtchn`, `gntdev`, `xenbus` *(no `privcmd`/`hypercall` once `libvchan` uses `IOCTL_EVTCHN_STATUS`)* |
| `qubes-core-qrexec` `agent/qrexec-client-vm.c:337,341` -> `qrexec-agent-data.c:367` | Guest VM, **`uid=1000` (`user`, `gid=qubes`)** (or caller UID) | `libvchan_server_init` (outbound qrexec data vchan, e.g. `qfile-agent`, split-GPG, browser open) | `evtchn`, `gntalloc`, `xenbus` *(no `privcmd`/`hypercall`)* |
| `qubes-gui-agent-linux` `pipewire/qubes-pw-module.c:673-675` & `pulse/module-vchan-sink.c:520-525` | Guest VM, **`uid=1000` (`user`, `gid=qubes`)** | `libvchan_server_init` (audio playback/capture vchans) | `evtchn`, `gntalloc`, `xenbus` *(no `privcmd`/`hypercall`)* |
| `qubes-gui-agent-linux` `xf86-video-dummy/src/dummy_driver.c:1060` | Guest VM `Xorg`, **`uid=1000` (`user`, `gid=qubes`)** | `xengntshr_open()` (shares window BackingStore/pixmap pages with GUI domain) | `gntalloc` only *(never opens `privcmd` or `hypercall`)* |
| `qubes-gui-agent-linux` `gui-agent/vmside.c:2877,3130` | Guest VM `/usr/bin/qubes-gui`, `uid=0` (`root`) | `libvchan_server_init(domid, 6000)` | `evtchn`, `gntalloc`, `xenbus` |
| `qubes-core-qubesdb` `daemon/db-daemon.c:716,728` | Guest VM & `dom0`, `uid=0` (`root`, `Group=qubes`) | `libvchan_server_init` / `libvchan_client_init` | `evtchn`, `gntalloc`/`gntdev`, `xenbus` |
| `qubes-linux-utils` `qmemman/meminfo-writer.c:239` & `not-script/not-script.c:395` | Guest VM & `dom0`, `uid=0` (`root`) | `xs_domain_open()` / `xs_open(0)` | `xenbus` |
| `qubes-core-qrexec` `daemon/qrexec-daemon.c:395` & `daemon/qrexec-client.c:398` | `dom0`, `uid=0` (`qrexec-daemon`) / `uid=1000` or `0` (`qrexec-client`) | `libvchan_client_init_async`, `libvchan_server_init` | `evtchn`, `gntdev`/`gntalloc`, `xenbus` (`dom0` `root` optionally uses `privcmd` for `XEN_DOMINF_dying`) |
| `qubes-gui-daemon` `gui-daemon/xside.c:690,5279` | `dom0` or `GuiVM`; `/usr/bin/qubes-guid` is **setuid root** (`%attr(4750,root,qubes)`), calls `libvchan_client_init()` as `euid=0` and drops to the caller's uid afterwards (`xside.c:5279-5293`) | `open("/dev/xen/gntdev")` + `libvchan_client_init` | `evtchn`, `gntdev`, `xenbus` |
| `qubes-gui-daemon` `pulse/pacat-simple-vchan.c:1310` | `dom0` or `AudioVM`, **`uid=1000` (`gid=qubes`)** | `libvchan_client_init_async` | `evtchn`, `gntdev`, `xenbus` *(no `privcmd`/`hypercall` outside `dom0`)* |
| `qubes-gui-daemon` `shmoverride/shmoverride.c:501,512,522` | `Xorg` LD_PRELOAD: `uid=0` in `dom0`; **`uid=1000` (`gid=qubes`) in `GuiVM`** | `open("/dev/xen/gntdev")`, `xengnttab_open()`, and **`xc_interface_open()` at line 512** | `gntdev` in `GuiVM`; `privcmd` **only** in `dom0` (`SHM_ARGS_TYPE_MFNS`, already rejected outside `dom0` at `xside.c:4005`) |

**Non-obvious `GuiVM` catch (`shmoverride.c:512-520`):** `qubes-guid` already rejects legacy `MSG_MFNDUMP` outside `dom0` (`xside.c:4005`), so a `GuiVM` (`sys-gui`) where `Xorg` runs as non-root `user` only ever uses `SHM_ARGS_TYPE_GRANT_REFS` (`mmap_grant_refs()` on `/dev/xen/gntdev`). However, `shmoverride.c:512-520` currently aborts `try_init()` (`goto cleanup`, disabling `shmoverride` entirely, with an inverted `if (!xc_hnd)` bug at line 575) if `xc_interface_open()` fails. Making `xc_hnd` optional in `try_init()` and checking `xc_hnd` only inside `mmap_mfns()` (`patches/0004-qubes-gui-daemon-shmoverride-optional-privcmd.patch`) keeps non-root `GuiVM` `Xorg` working when `/dev/xen/privcmd` is `0600 root:root`.

---

## 4. Stage 1 Working Hardening Solution and Live Nested-Xen 4.19.6 Verification

### 4.1 Why `qubes-core-vchan-xen` Needed `/dev/xen/privcmd` (and Why Removing `xen_privcmd.unrestricted` Also Affects Root Daemons in a VM)

`qubes-core-vchan-xen` (`vchan/init.c:61,88` and `vchan/io.c:34-72, 269-279`) opened `xc_interface_open()` for two operations, neither of which exists in upstream Xen's `libxenvchan`:

1. **Connected peer-crash / `xl destroy` detection (`vchan/io.c:269-279`):** When a remote domain is destroyed abruptly, it cannot clear `srv_live` or `cli_live` in the shared ring, and Linux's `UNMAP_NOTIFY_CLEAR_BYTE` does not run inside the dead guest's kernel. However, Xen's `evtchn_destroy()` (`xen/common/event_channel.c:1583-1607`) calls `evtchn_close()` (`lines 774-786`), which transitions the surviving peer's local event channel from `ECS_INTERDOMAIN` (`EVTCHNSTAT_interdomain`) to `ECS_UNBOUND` (`EVTCHNSTAT_unbound`). `libvchan_is_open()` polled `xc_evtchn_status(DOMID_SELF, event_port)` via `/dev/xen/privcmd` to detect `evst.status != EVTCHNSTAT_interdomain`.
2. **Pre-connection `VCHAN_WAITING` peer-death detection (`vchan/io.c:34-72`, `libvchan__check_domain_alive`):** While a vchan server is waiting for a client (`cli_live == 2`) or an async client is waiting for the server's XenStore node after `@releaseDomain` fires, `libvchan` checks whether `remote_domain` still exists. In `dom0`, it uses `xc_domain_getinfo_single()` (`XEN_DOMCTL_getdomaininfo`); in a `domU` (where `domctl` fails with `EPERM`), it fell back to `xc_evtchn_status(dom = remote_domain, port = -1)`.

   Why the server cannot simply look at its own port while waiting: the port was allocated with `EVTCHNOP_alloc_unbound(remote_dom = R)` and stays `ECS_UNBOUND`. When `R` dies, `evtchn_destroy()` only closes `R`'s own ports, so the waiting server's port still reads `EVTCHNSTAT_unbound` with `u.unbound.dom = R`. Nothing changes on the local side, hence the separate domain-existence probe.

   Exact Xen 4.19.6 behaviour of that probe (`xen/common/event_channel.c:1047-1070`, `xen/include/xsm/dummy.h:78-105, 329-334`):
   - `rcu_lock_domain_by_any_id(R)` returns `NULL` once `R` has left the domain hash. That happens in `domain_destroy()`, i.e. when the last reference is dropped, so the call returns `-ESRCH` ("dead").
   - If `R` still exists, `_evtchn_from_port(d, -1)` fails first and the call returns `-EINVAL` ("alive"). `xsm_evtchn_status(XSM_TARGET, d, chn)` is only reached after that check, so the dummy XSM policy (Qubes R4.3 builds Xen with `# CONFIG_XSM is not set`) never returns `-EPERM` for this probe. For a valid port of another domain it would: `XSM_TARGET` allows only `src == target`, `src->target == target` (stubdomain) or the control domain.
   - A dying domain that still holds references (a zombie, for example while another domain keeps its grants mapped) is still in the hash and counts as alive until it is fully destroyed. That was already true for the old `domU` fallback; only `dom0`'s `XEN_DOMINF_dying` check sees it earlier, and the reviewed patch keeps that check in `dom0`.
   - Once connected, the check is different: `evtchn_close()` on the destroyed peer's interdomain port turns the surviving local port into `ECS_UNBOUND`, which `EVTCHNOP_status(DOMID_SELF, port)` reports immediately, zombie or not.

Crucially, once `xen_privcmd.unrestricted` is removed from the VM kernel command line, `restrict_driver()` in `drivers/xen/privcmd.c` blocks `IOCTL_PRIVCMD_HYPERCALL` (`-EPERM`) **even for `uid=0` (`root`) inside the guest VM**. Therefore, `libvchan` inside a guest VM must perform both checks through `/dev/xen/evtchn` for root daemons (`qrexec-agent`, `qubesdb-daemon`, `qubes-gui`) as well as `uid=1000` processes.

### 4.2 Stage 1 Prototype Patches (`track-14/patches/`)

1. `0001-linux-xen-evtchn-add-IOCTL_EVTCHN_STATUS-and-harden-BIND_STATIC.patch`:
   - Adds `IOCTL_EVTCHN_STATUS` (`_IOC(_IOC_READ | _IOC_WRITE, 'E', 8, sizeof(struct ioctl_evtchn_status))`) to `include/uapi/xen/evtchn.h` and `drivers/xen/evtchn.c`.
   - When `st.dom == DOMID_SELF`, enforces `find_evtchn(u, st.port) != NULL` (`-ENOTCONN` otherwise, so processes cannot probe kernel or other-process ports) and queries `EVTCHNOP_status(DOMID_SELF, st.port)`.
   - When `st.dom != DOMID_SELF`, requires `st.port == ~0U`, `st.dom < DOMID_FIRST_RESERVED`, and `u->restrict_domid` compatibility, querying `EVTCHNOP_status(st.dom, ~0U)` (`-ESRCH` if dead, `0` if alive).
   - Hardens `IOCTL_EVTCHN_BIND_STATIC` with `capable(CAP_SYS_ADMIN)` and fixes `bind_evtchn_to_irq_chip()` error handling.
2. `0002-qubes-core-vchan-xen-use-IOCTL_EVTCHN_STATUS.patch` (revised in review, applies to upstream `main` `6a629c8`):
   - Outside `dom0`, `libvchan_is_open()` and `libvchan__check_domain_alive()` use `IOCTL_EVTCHN_STATUS` on `/dev/xen/evtchn`. In `dom0` (`/proc/xen/capabilities` contains `control_d`, any uid) `xc_interface_open()` is still called at init, so `dom0` behaviour, including the `XEN_DOMINF_dying` check, is unchanged.
   - On kernels without the ioctl (`ENOSYS` from `drivers/xen/evtchn.c`'s default ioctl case, or `ENOTTY`), libxenctrl is opened lazily on first use (`logs/05-revised-0002-stock-kernel-fallback.log`). If that is not possible either (old kernel and no usable privcmd), `libvchan_is_open()` trusts the ring flags instead of reporting every connected vchan as disconnected. The first version of this patch returned `VCHAN_DISCONNECTED` in that case, which would have broken every vchan in a VM running a kernel without the ioctl (`opus-review/logs/R1-vchan-unit-track0002.log`).
3. `0003-qubes-linux-utils-restrict-privcmd-and-hypercall.patch` (revised in review):
   - Sets `/dev/xen/privcmd` and `/dev/xen/hypercall` to `0600 root:root` only in VMs (`TEST=="/usr/share/qubes/marker-vm"`, a file shipped by `qubes-core-agent`) and keeps `0660 root:qubes` in `dom0`. The `tmpfiles.d` lines for these two nodes are dropped, since `tmpfiles.d` cannot tell `dom0` from a VM; the kernel default for both misc devices is already `0600 root:root`.
   - Keeps `xen_privcmd.unrestricted` in `grub.qubes-kernel-vm-support`. Kernels booted from inside a VM usually lack the new ioctl, and root daemons there still need `EVTCHNOP_status` through privcmd.
4. `0004-qubes-gui-daemon-shmoverride-optional-privcmd.patch`:
   - Keeps `shmoverride.so` active for `SHM_ARGS_TYPE_GRANT_REFS` when `xc_interface_open()` returns `EACCES` in a non-root `GuiVM` `Xorg`, and fixes the inverted `if (!xc_hnd)` cleanup check.
5. `0005-qubes-linux-kernel-drop-unrestricted-cmdline.patch`:
   - Removes `xen_privcmd.unrestricted` (and its comment) from `def_kernelopts` in `qubes-linux-kernel/kernel.spec.in`. This is the last step, not part of a first deployment: the dom0-provided kernel is shared by every template, and an old `libvchan-xen` in any template reports every vchan as disconnected once hypercalls return `EPERM` (`logs/R0`, "restricted privcmd root" case). It must ship only in a kernel package that carries `0001`, and only after all supported templates have the new `libvchan-xen`.

**Rollout order.** `0001` in the Qubes kernel, then `0002` in `libvchan-xen` (with `qubes-utils` declaring a `Conflicts:` on older `libvchan-xen`, because old libvchan fails `xc_interface_open()` as a normal user once privcmd is `0600`), then `0003`, and `0005` last. `0004` is independent. It is only needed if a GuiVM runs Xorg as a normal user; that was not checked in this lab.

### 4.3 Verbatim Nested-Xen 4.19.6 + Linux 6.18.66 PVH Test Results

All kernels and userspace binaries compiled cleanly with `-Wall -Wextra -Werror` (`CONFIG_WERROR=y`, zero warnings). `bins/hardened/libvchan-xen.so.1` (`sha256=ae9b1daf21aa6f9193f166c73cc93ba42ffc940c6244b9c550d74d6b0842e921`, packed into `initrd/track14-initrd.gz`) was built from clean upstream `qubes-core-vchan-xen` `main` (`6a629c8`) plus the revised `patches/0002-qubes-core-vchan-xen-use-IOCTL_EVTCHN_STATUS.patch` inside `localhost/live-r43-fc41:latest`. The isolated nested-Xen 4.19.6 QEMU verification suite is reproducible via `track-14/run_nested_xen_suite.sh` (using a fresh COW overlay in `track-14/bed/`).

In addition to the live nested-Xen PVH runs below, `opus-review/vchan_status_test.c` exercises all 15 `dom0`/`domU`, `WAITING`/`CONNECTED`, `IOCTL_EVTCHN_STATUS`/`ENOTTY`/`ENOSYS`, and restricted-`privcmd` combinations against the real `vchan/init.c` and `vchan/io.c` under `-Wall -Wextra -Werror -fsanitize=address,undefined`:

| Unit test (15 cases) | Result |
|---|---|
| upstream `main` `6a629c8` (`opus-review/logs/R0-vchan-unit-upstream.log`) | 10 fail (`privcmd` `0600` breaks init; restricted hypercalls report disconnect) |
| first `0002` (`opus-review/logs/R1-vchan-unit-track0002.log`) | 6 fail (old kernel: connected vchans reported disconnected; `dom0`: dying peer seen as alive) |
| revised `0002` (`opus-review/logs/R2-vchan-unit-reviewed.log`) | 0 fail |

*(Historical note: `logs/03a-vchan-peer-server.log` and `logs/03b-vchan-hardened-client.log` recorded the earlier run against the first `0002`; `logs/04`, `logs/05`, and `logs/06` below run the rebuilt revised `0002` and live pre/post `IOCTL_EVTCHN_BIND_STATIC` harness.)*

**1. Stock Qubes 4.3.2 `/dev/xen/*` audit probe (`logs/01-stock-qubes-pvh-probe.log`):**
```text
=== GUEST BOOTED: 6.18.66-g02513eea264f cmdline=[console=hvc0 earlyprintk=xen xen_scrub_pages=0 xen_privcmd.unrestricted t14mode=stock-probe] ===
=== TRACK 14 /dev/xen AUDIT PROBE (mode=STOCK-QUBES) ===
  node /dev/xen/evtchn      mode=0660 uid=0 gid=98
  node /dev/xen/gntdev      mode=0660 uid=0 gid=98
  node /dev/xen/gntalloc    mode=0660 uid=0 gid=98
  node /dev/xen/privcmd     mode=0660 uid=0 gid=98
  node /dev/xen/xenbus      mode=0660 uid=0 gid=98
  node /dev/xen/hypercall   mode=0660 uid=0 gid=98
  node /proc/xen/privcmd    mode=0600 uid=0 gid=0
  node /proc/xen/xenbus     mode=0600 uid=0 gid=0
[root-check] uid=0 IOCTL_PRIVCMD_HYPERCALL(XENVER_version): rc=0x40013 errno=0 (Success)
[uid1000-qubes] identity:
  Uid:	1000	1000	1000	1000
  Gid:	98	98	98	98
  Groups:	98
  CapPrm:	0000000000000000
  CapEff:	0000000000000000
[1a] uid=1000 open(/dev/xen/privcmd): ALLOWED fd=3; IOCTL_PRIVCMD_HYPERCALL(XENVER_version) -> rc=0x40013 (Xen 4.19) errno=0
[1b] uid=1000 /dev/xen/hypercall mmap + HYPERVISOR_memory_op(XENMEM_current_reservation, DOMID_SELF) -> 49102 pages (191 MiB) errno=0
[1c] uid=1000 open(/dev/xen/hypercall): ALLOWED fd=3
[1d] uid=1000 open(/proc/xen/privcmd): BLOCKED errno=13 (Permission denied)
[2] uid=1000 /dev/xen/xenbus: domid=1 write(data/track14-probe)=1 readback="uid1000-xenstore-ok" write(ro key "vm")_denied=1 (errno=13 Permission denied)
[3] uid=1000 gntalloc(dom0) gref=0; self-map via gntdev(dom=1,ref=0): REJECTED_BY_XEN_DOMID_CHECK (errno=22 Invalid argument)
```

**2. Stage 1 Hardened PVH `/dev/xen/*` audit probe (`logs/02-hardened-pvh-probe.log`):**
```text
[   42.834574] xen:xen_privcmd: No target domain found, blocking all hypercalls
=== GUEST BOOTED: 6.18.66-gc5211ddb6879 cmdline=[console=hvc0 earlyprintk=xen xen_scrub_pages=0 t14mode=hardened-probe] ===
=== TRACK 14 /dev/xen AUDIT PROBE (mode=HARDENED) ===
  node /dev/xen/evtchn      mode=0660 uid=0 gid=98
  node /dev/xen/gntdev      mode=0660 uid=0 gid=98
  node /dev/xen/gntalloc    mode=0660 uid=0 gid=98
  node /dev/xen/privcmd     mode=0600 uid=0 gid=0
  node /dev/xen/xenbus      mode=0660 uid=0 gid=98
  node /dev/xen/hypercall   mode=0600 uid=0 gid=0
  node /proc/xen/privcmd    mode=0600 uid=0 gid=0
  node /proc/xen/xenbus     mode=0600 uid=0 gid=0
[root-check] uid=0 IOCTL_PRIVCMD_HYPERCALL(XENVER_version): rc=0xffffffffffffffff errno=1 (Operation not permitted)
[1a] uid=1000 open(/dev/xen/privcmd): BLOCKED errno=13 (Permission denied)
[1c] uid=1000 open(/dev/xen/hypercall): BLOCKED errno=13 (Permission denied)
[1d] uid=1000 open(/proc/xen/privcmd): BLOCKED errno=13 (Permission denied)
[4a] uid=1000 /dev/xen/evtchn: alloc_port=7; IOCTL_EVTCHN_STATUS(owned) -> rc=0 status=1 errno=0; IOCTL_EVTCHN_STATUS(unowned port=1) -> rc=-1 errno=107 (Transport endpoint is not connected)
[4b] uid=1000 IOCTL_EVTCHN_BIND_STATIC(port=1): rc=-1 errno=1 (Operation not permitted)
```

**3. Revised `0002` `libvchan-xen.so.1` on Hardened `6.18.66` (`0001` applied, no `xen_privcmd.unrestricted`, `/dev/xen/{privcmd,hypercall}` `0600 root:root`, two PVH domains as `uid=1000, gid=qubes, CapEff=0`, `logs/04-revised-0002-hardened-kernel-vchan.log`):**
```text
[   34.013444] xen:xen_privcmd: No target domain found, blocking all hypercalls
=== GUEST BOOTED: 6.18.66-gc5211ddb6879 cmdline=[console=hvc0 earlyprintk=xen xen_scrub_pages=0 t14mode=peer-server peerdom=3 vport=5432] ===
[init] libvchan-xen.so.1 sha256=ae9b1daf21aa6f9193f166c73cc93ba42ffc940c6244b9c550d74d6b0842e921
[server-after-init] privcmd_fd_present=0 hypercall_fd_present=0
[peer-server] pre-connect libvchan_is_open(srv)=2 (expected VCHAN_WAITING=2)
[server-after-waiting-check] privcmd_fd_present=0 hypercall_fd_present=0
[peer-server] READY waiting for dom3 on port 5432
[peer-server] received(52): "HELLO-FROM-REVISED-0002-HARDENED-UID1000-NO-PRIVCMD"

=== GUEST BOOTED: 6.18.66-gc5211ddb6879 cmdline=[console=hvc0 earlyprintk=xen xen_scrub_pages=0 t14mode=hardened-client peerdom=2 vport=5432] ===
[init] libvchan-xen.so.1 sha256=ae9b1daf21aa6f9193f166c73cc93ba42ffc940c6244b9c550d74d6b0842e921
[hardened-client] uid=1000 gid=98 direct_privcmd_open=-1(Permission denied) direct_hypercall_open=-1(Permission denied)
[client-before-is_open] open /dev/xen/* file descriptors:
  fd 5 -> /dev/xen/gntdev
  fd 6 -> /dev/xen/evtchn
[client-before-is_open] privcmd_fd_present=0 hypercall_fd_present=0
[hardened-client] libvchan_is_open(cli)=1 (expected VCHAN_CONNECTED=1)
[client-after-is_open] privcmd_fd_present=0 hypercall_fd_present=0
[hardened-client] rx(38)="HELLO-FROM-HARDENED-PEER-REVISED-0002" tx(52)="HELLO-FROM-REVISED-0002-HARDENED-UID1000-NO-PRIVCMD"
[hardened-client] READY_FOR_PEER_DESTROY dom=2
[hardened-client] PEER_DEATH_DETECTED: libvchan_is_open() == 0 (VCHAN_DISCONNECTED) after 0.7s!
[waiting-server-dead-peer] privcmd_fd_present=0 hypercall_fd_present=0
[hardened-client] waiting-server targeting dead dom2: libvchan_is_open() == 0 (expected VCHAN_DISCONNECTED=0)
=== ALL REVISED-0002-HARDENED LIBVCHAN CHECKS PASSED ===
```

**4. Revised `0002` `libvchan-xen.so.1` backward-compatibility fallback on Stock `6.18.66` without `0001` (`ENOSYS` on `IOCTL_EVTCHN_STATUS` -> lazy `privcmd` fallback, `logs/05-revised-0002-stock-kernel-fallback.log`):**
```text
=== GUEST BOOTED: 6.18.66-g02513eea264f cmdline=[console=hvc0 earlyprintk=xen xen_scrub_pages=0 xen_privcmd.unrestricted t14mode=stock-fallback-client peerdom=5 vport=5432] ===
[init] libvchan-xen.so.1 sha256=ae9b1daf21aa6f9193f166c73cc93ba42ffc940c6244b9c550d74d6b0842e921
[stock-fallback-client] probe IOCTL_EVTCHN_STATUS(DOMID_SELF, port=7): rc=-1 status=0 errno=38 (Function not implemented)
[client-before-is_open] privcmd_fd_present=0 hypercall_fd_present=0
[stock-fallback-client] libvchan_is_open(cli)=1 (expected VCHAN_CONNECTED=1)
[client-after-is_open] privcmd_fd_present=1 hypercall_fd_present=1
[stock-fallback-client] rx(42)="HELLO-FROM-STOCK-KERNEL-PEER-REVISED-0002" tx(46)="HELLO-FROM-REVISED-0002-STOCK-ENOTTY-FALLBACK"
[stock-fallback-client] READY_FOR_PEER_DESTROY dom=5
[stock-fallback-client] PEER_DEATH_DETECTED: libvchan_is_open() == 0 (VCHAN_DISCONNECTED) after 1.6s!
[stock-fallback-client] waiting-server targeting dead dom5: libvchan_is_open() == 0 (expected VCHAN_DISCONNECTED=0)
=== ALL REVISED-0002-STOCK-FALLBACK LIBVCHAN CHECKS PASSED ===
```

**5. Live `IOCTL_EVTCHN_BIND_STATIC` pre-fix kernel `xenbus` teardown vs post-fix `-EPERM` as `uid=1000, gid=qubes, CapEff=0` (`logs/06-live-evtchn-bind-static-pre-and-post.log`):**
```text
=== [1. PRE-FIX: Stock Linux 6.18.66 (unpatched drivers/xen/evtchn.c & events_base.c)] ===
=== LIVE IOCTL_EVTCHN_BIND_STATIC CHECK (mode=PRE-FIX-STOCK-6.18.66, target_port=1) ===
[BEFORE] /proc/interrupts xenbus line:  20:         21  xen-dyn    -event     xenbus
[BEFORE] xenstore xs_read("domid") roundtrip: OK (domid=7)
[   31.666540] WARNING: CPU: 0 PID: 71 at drivers/xen/events/events_base.c:1230 bind_evtchn_to_irq_chip+0x108/0x130
[   31.716454] CPU: 0 UID: 1000 PID: 71 Comm: track14-bind-st Not tainted 6.18.66-g02513eea264f #1 PREEMPT(voluntary)
[   32.289953] genirq: Flags mismatch irq 20. 00200080 (evtchn:track14-bind-st) vs. 00200000 (xenbus)
[IOCTL] uid=1000 ioctl(/dev/xen/evtchn, IOCTL_EVTCHN_BIND_STATIC, port=1) -> rc=-1 errno=16 (Device or resource busy)
[   32.305839] remove_proc_entry: removing non-empty directory 'irq/20', leaking at least 'xenbus'
[   32.307513] WARNING: CPU: 0 PID: 12 at fs/proc/generic.c:744 remove_proc_entry+0x18c/0x1a0
[   32.339068] Workqueue: events delayed_free_irq
[AFTER] xenstore xs_read("domid") roundtrip: HUNG_TIMEOUT_2000MS (child pid=73 stuck in kernel wchan="0")
=== PRE-FIX VERDICT: IOCTL_EVTCHN_BIND_STATIC returned -EBUSY AND tore down live kernel xenbus port 1! ===

=== [2. POST-FIX: Hardened Linux 6.18.66 (0001 applied: CAP_SYS_ADMIN + bind_evtchn_to_irq_chip fix)] ===
=== LIVE IOCTL_EVTCHN_BIND_STATIC CHECK (mode=POST-FIX-0001, target_port=1) ===
[BEFORE] /proc/interrupts xenbus line:  20:         25  xen-dyn    -event     xenbus
[BEFORE] xenstore xs_read("domid") roundtrip: OK (domid=8)
[IOCTL] uid=1000 ioctl(/dev/xen/evtchn, IOCTL_EVTCHN_BIND_STATIC, port=1) -> rc=-1 errno=1 (Operation not permitted)
[AFTER] /proc/interrupts xenbus line:  20:         26  xen-dyn    -event     xenbus
[AFTER] xenstore xs_read("domid") roundtrip: OK (domid=8)
=== POST-FIX VERDICT: IOCTL_EVTCHN_BIND_STATIC rejected immediately with -EPERM; kernel xenbus port 1 intact! ===
```

---

## 5. Stage 2 Architectural Requirement: Eliminating `0660 root:qubes` on `gntdev`, `gntalloc`, and `xenbus`

Stage 1 is small, low-risk, and worth deploying immediately: it eliminates raw Ring-0 hypercall passthrough (`privcmd` + `hypercall`) for both `uid=1000` and `domU` `root` (supporting SecureBoot/kernel-lockdown inside VMs as well) and closes the `IOCTL_EVTCHN_BIND_STATIC` kernel IRQ teardown bug on `/dev/xen/evtchn`.

However, Stage 1 alone **does not** establish a `qubes`-group-to-root security boundary inside a qube, because `qrexec-fork-server`, `qrexec-client-vm`, PipeWire/PulseAudio vchan modules, and `Xorg` (`xf86-video-dummy`) still run as `uid=1000, gid=qubes` and open `/dev/xen/{gntdev,gntalloc,evtchn,xenbus}`:

1. As proven in Section 2.3, `0660` `/dev/xen/xenbus` + `/dev/xen/gntdev` still permits `uid=1000` to alias a writable `dom0`-targeted `blkfront` grant ref into a `data/vchan/0/<port>/ring-ref` handshake (causing `dom0` to map and overwrite guest kernel pages) and to multi-map grants shared by `dom0` to root processes inside the VM.
2. As proven in Section 2.2, `0660` `/dev/xen/xenbus` still permits `uid=1000` to write `data/vchan/*`, `memory/meminfo`, `device/{vif,vbd}/*`, and `control/*`.

To lock `/dev/xen/{gntdev,gntalloc,evtchn,xenbus}` to `0600 root:root` in Stage 2:

- **Vchan users (`qrexec-fork-server`, `qrexec-client-vm`, PipeWire/PulseAudio, `qubes-guid`, `pacat-simple-vchan`):** Move vchan ring allocation, grant mapping, event-channel binding, and `data/vchan/*` XenStore signaling into a kernel driver (either a Xen `AF_VSOCK` transport as `@DemiMarie` proposed or a dedicated `/dev/xen/vchan` character driver), so the kernel allocates its own fresh pages and never exposes raw grant references or `/dev/xen/xenbus` to userspace.
- **GUI framebuffer sharing (`xf86-video-dummy` in guest `Xorg` and `shmoverride.so` / `qubes-guid` in `GuiVM`):** `xf86-video-dummy` only uses `xengntshr_open()` (`/dev/xen/gntalloc`), which allocates fresh zeroed pages and cannot alias `blkfront` grants, though it still pins kernel memory up to `gntalloc.limit`. Once Wayland or a `dmabuf` / `AF_VSOCK` SCM_RIGHTS grant-export helper replaces raw `gntalloc` / `gntdev` in `Xorg`, `/dev/xen/gntalloc` and `/dev/xen/gntdev` can become `0600 root:root` as well.
