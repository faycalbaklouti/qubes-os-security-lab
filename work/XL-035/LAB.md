# XL-035 Lab Verification: X43-0013-01

LAB X43-0013-01: reproduced

## Where it ran

Nested `xenlab` throwaway VMs (`XL-035-r43`, `XL-035-r43-r2`, `XL-035-r43-r3`, `XL-035-r43-r4`, `XL-035-r43-pv`, `XL-035-r43-pv2`) on lab host `xenlab` (host `boot_id`: `843bd23c-1911-4b25-977e-80b053fa9928`; 4 vCPUs, 8192 MB RAM, QEMU `q35,accel=kvm,mem-merge=off`, `ICH9-LPC.noreboot=true`). No shared bare-metal host was used for crash runs.

Kit differences from a bare-metal Qubes OS 4.3.2 machine:
- Nested KVM virtualization rather than bare metal, with no IOMMU (`virt_caps: pv hvm hap gnttab-v1`).
- Debian 13 dom0 running `xl` instead of Fedora Qubes dom0 running `qubesd`/`libvirt`; compiler is Debian GCC 14.2.0 instead of Fedora GCC 14.3.1.
- `xenlab` defaults append `guest_loglvl=all` to Xen's command line, whereas Qubes OS 4.3.2 ships Xen's release (`NDEBUG`) default `guest_loglvl=none/warning` (verified via read-only `xl info` on `perf3bm`: `xen_commandline` sets no `guest_loglvl=`, and `xen/drivers/char/console.c:140-141` sets `XENLOG_GUEST_LOWER_THRESHOLD=0`, `XENLOG_GUEST_UPPER_THRESHOLD=2`). Primary reproduction runs passed `XEN_ARGS="guest_loglvl=none/warning"` to match Qubes OS 4.3.2's release guest loglevel.

## Versions

- Hypervisor image: `xen43` release build (`/boot/xen-4.19.6.gz`), `xen43.qcow2` sha512 `6cc2b0cfaabb7ea9cc74bddde5440e81f9f60d24d671984ce773722687f448a477429def91ddf524d2cd0f7807da4fc6f18e4d322248d2cd8e06e29305c907bd`.
- Source tree: `r43` (`RELEASE-4.19.6` + `qubes-vmm-xen` `release4.3` rel 9, 84 patches, Qubes `xen/.config` with `CONFIG_XENOPROF=y`, `# CONFIG_XSM is not set`, `# CONFIG_DEBUG is not set`).
- `xl info` (identical across all runs):
  - `xen_version : 4.19.6` (`debug=n`, `Not tainted`)
  - `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`
  - `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`
  - `xen_scheduler : credit2`
  - `virt_caps : pv hvm hap gnttab-v1`
  - `release : 6.12.122+deb13-amd64` (`#1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15)`)
  - `xen_commandline` (primary runs): `placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 guest_loglvl=none/warning`
- `rpm -q xen-hypervisor`: not applicable inside Debian `xenlab` dom0 (Xen is installed from source build); for reference, bare-metal Qubes OS 4.3.2 (`perf3bm`, read-only check) runs `xen-hypervisor-4.19.6-7.fc41.x86_64` with `xen_version: 4.19.6` and the same `CONFIG_XENOPROF=y` config.
- Per-run nested dom0 `boot_id`s:
  - Normal-use & Run 1 (`XL-035-r43`): `06136e20-11f1-4004-8706-2ee4e1257435`
  - Run 2 (`XL-035-r43-r2`): `8c569048-aa9f-4f5c-bc94-b154b291a0ce`
  - Run 3 (`XL-035-r43-r3`): `291e9779-192e-434b-9ade-c25e9115ce23`
  - Run 6 (`XL-035-r43-pv2`): `e7967988-24bc-45b7-bcb0-48d03325a848`

## KSM state

- Host `xenlab`: `/sys/kernel/mm/ksm/run` = `0`, QEMU `mem-merge=off`.
- Nested dom0 (every VM): `/sys/kernel/mm/ksm/run` = `0`.

## Test setup and commands to reproduce / verify a fix

Two minimal XTF test domains under `scripts/xtf/`:
- `xenoprof-share` (1-vCPU PV64, pinned to pCPU 2): calls `XENOPROF_get_buffer(max_samples=260)` (allocates 2 xenheap rawbuf pages, `nbuf=1 bufsize=4208 npages=2`), drops leading rawbuf pages (`0 .. tidx-1`) with `XENMEM_decrease_reservation`, grants rawbuf page `mfn0 + tidx` read-only via grant ref 9 to the peer, drops the page's allocation reference via `XENMEM_decrease_reservation`, and in `mode=1` calls `XENOPROF_get_buffer` in a loop while the peer unmaps grant ref 9 (`mode=0` waits for the peer unmap to complete before calling `XENOPROF_get_buffer`).
- `xenoprof-peer` (1-vCPU HVM64 or PV64, pinned to pCPU 3): maps grant ref 8 (`SYNC_MAGIC`) for synchronization and maps/unmaps grant ref 9 (`GNTMAP_host_map | GNTMAP_readonly`) on request, with a short pause sweep `(iter & 63) * 8` in `mode=1`.

Commands on `aws` (run as `ubuntu`; pass a patched hypervisor in the VM or boot with `CONFIG_XENOPROF=n` to test a fix):

```bash
R=/srv/qubes-lab/runs/completion-20261212/XL-035
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 8
XEN_ARGS="guest_loglvl=none/warning" xenlab start FIX-X43-0013-01 xen43 release

xenlab copy FIX-X43-0013-01 "$R/scripts/xtf/xenoprof-share" /opt/xtf/tests/
xenlab copy FIX-X43-0013-01 "$R/scripts/xtf/xenoprof-peer" /opt/xtf/tests/
xenlab copy FIX-X43-0013-01 "$R/scripts/run_dom0_check.sh" /root/run_dom0_check.sh
xenlab ssh FIX-X43-0013-01 "chmod +x /root/run_dom0_check.sh && make -C /opt/xtf -j4" < /dev/null

# Normal-use sequential check (should succeed with zero faults):
xenlab ssh FIX-X43-0013-01 "/root/run_dom0_check.sh 0 1 100 hvm64" < /dev/null

# Defect reproduction (unpatched Xen panics in <= 1 s; patched Xen should complete 10000 iters or return -ENOSYS):
xenlab ssh FIX-X43-0013-01 "/root/run_dom0_check.sh 1 1 10000 hvm64" < /dev/null

# Optional PV64-peer variant (tidx=0, P1 stays allocated):
xenlab ssh FIX-X43-0013-01 "/root/run_dom0_check.sh 1 0 100000 pv64" < /dev/null

xenlab dmesg FIX-X43-0013-01
xenlab stop FIX-X43-0013-01
```

## Summary of runs

| Run | VM | Xen args | Peer | Args (`mode tidx iters`) | Result | Log |
|---|---|---|---|---|---|---|
| Normal-use | `XL-035-r43` | `guest_loglvl=none/warning` | `pv64`, `hvm64` | `0 1 100`, `0 0 100` + XTF examples | All passed cleanly (`SUCCESS`) | `logs/normal-use.log` |
| Run 1 | `XL-035-r43` | `guest_loglvl=none/warning` | `hvm64` | `1 1 10000` | Reproduced: Xen `FATAL PAGE FAULT` at `0x24` on CPU 3 | `logs/run1-tidx1-hvm64.log`, `logs/run1-serial.log` |
| Run 2 | `XL-035-r43-r2` | `guest_loglvl=none/warning` | `hvm64` | `1 1 10000` | Reproduced in <= 1.0 s: Xen `FATAL PAGE FAULT` at `0x24` on CPU 3 | `logs/run2-tidx1-hvm64.log`, `logs/run2-serial.log` |
| Run 3 | `XL-035-r43-r3` | `guest_loglvl=none/warning` | `hvm64` | `1 1 10000` | Reproduced in <= 1.0 s: Xen `FATAL PAGE FAULT` at `0x24` on CPU 3 | `logs/run3-tidx1-hvm64.log`, `logs/run3-serial.log` |
| Run 4 | `XL-035-r43-r4` | default (`guest_loglvl=all`) | `pv64` | `1 1 10000` | No panic: `guest_loglvl=all` printed 10,009 synchronous serial `XENLOG_G_INFO` lines (~1.15 ms/call), masking the race | `logs/run4-defaultargs-pv64.log`, `logs/run4-serial.log` |
| Run 5 | `XL-035-r43-pv` | `guest_loglvl=none/warning` | `pv64` | `1 1 10000` | No panic in 10,000 iters (<1 s) under `tidx=1` | `logs/run5-tidx1-pv64.log`, `logs/run5-serial.log` |
| Run 6 | `XL-035-r43-pv2` | `guest_loglvl=none/warning` | `pv64` | `1 0 100000` | Reproduced in <= 1.5 s: Xen `FATAL PAGE FAULT` at `0x24` on CPU 3 via `pv_hypercall` | `logs/run6-tidx0-pv64.log`, `logs/run6-serial.log` |

All three identical primary reproduction runs (Runs 1, 2, 3 — matching the verifier's 5-step sequence and Qubes's 1-vCPU PV64 stubdom + HVM64 peer topology) hit the exact NULL-owner hypervisor page fault in `free_domheap_pages()` -> `_rspin_lock()` in <= 1 second. Run 6 confirmed the same fault with a PV64 peer (`pv_hypercall`) when `P1` stays allocated (`tidx=0`), leaving `P0`'s owner permanently `NULL` while `P0` is in `put_page()` -> `free_domheap_pages()`.

## Decisive lines verbatim

### Run 1 (`logs/run1-tidx1-hvm64.log`, HVM64 peer d13 on CPU 3, PV64 share d14 on CPU 2)

```text
Created xl035-peer (hvm64) domid=13 on pCPU 3
Waiting for domain xl035-share (domid 14) to die [pid 2006]
...
xen43 login: (XEN) [  836.306340] ----[ Xen-4.19.6  x86_64  debug=n  Not tainted ]----
(XEN) [  836.307530] CPU:    3
(XEN) [  836.308022] RIP:    e008:[<ffff82d040237e73>] _rspin_lock+0x3/0x60
(XEN) [  836.309217] RFLAGS: 0000000000010246   CONTEXT: hypervisor (d13v0)
(XEN) [  836.310405] rax: 4000000000000000   rbx: 0000000000000000   rcx: ffff83027dc10000
(XEN) [  836.311833] rdx: ffff830278e0f538   rsi: 0000000000000000   rdi: 0000000000000020
...
(XEN) [  836.318946] cr3: 0000000202da7000   cr2: 0000000000000024
...
(XEN) [  836.322757] Xen code around <ffff82d040237e73> (_rspin_lock+0x3/0x60):
(XEN) [  836.324006]  b1 fc ff 66 90 48 89 e2 <0f> b7 47 04 48 81 ca ff 7f 00 00 8b 4a c1 39 c8
...
(XEN) [  836.355063] Xen call trace:
(XEN) [  836.355666]    [<ffff82d040237e73>] R _rspin_lock+0x3/0x60
(XEN) [  836.356722]    [<ffff82d04023496c>] S free_domheap_pages+0x2ac/0x440
(XEN) [  836.357918]    [<ffff82d040220e2b>] S grant_table.c#unmap_common_complete+0x1cb/0x420
(XEN) [  836.359372]    [<ffff82d040221389>] S grant_table.c#gnttab_unmap_grant_ref+0x309/0x410
...
(XEN) [  836.383706]    [<ffff82d040225b80>] S do_grant_table_op+0xa70/0x17c0
...
(XEN) [  836.389837]    [<ffff82d0402bd649>] S hvm_hypercall+0x569/0x800
...
(XEN) [  836.402418] Pagetable walk from 0000000000000024:
(XEN) [  836.403336]  L4[0x000] = 0000000000000000 ffffffffffffffff
(XEN) [  836.404387] 
(XEN) [  836.404746] ****************************************
(XEN) [  836.405694] Panic on CPU 3:
(XEN) [  836.406265] FATAL PAGE FAULT
(XEN) [  836.406861] [error_code=0000]
(XEN) [  836.407473] Faulting linear address: 0000000000000024
(XEN) [  836.408431] ****************************************
(XEN) [  836.409392] 
(XEN) [  836.409729] Manual reset required ('noreboot' specified)
```

### Run 2 (`logs/run2-tidx1-hvm64.log`, fresh boot `8c569048-aa9f-4f5c-bc94-b154b291a0ce`)

```text
DETECTED_PANIC=1 after 2 half-seconds
(XEN) [   15.389487] ----[ Xen-4.19.6  x86_64  debug=n  Not tainted ]----
(XEN) [   15.390654] CPU:    3
(XEN) [   15.391150] RIP:    e008:[<ffff82d040237e73>] _rspin_lock+0x3/0x60
(XEN) [   15.392361] RFLAGS: 0000000000010246   CONTEXT: hypervisor (d1v0)
(XEN) [   15.393537] rax: 4000000000000000   rbx: 0000000000000000   rcx: ffff830265607000
(XEN) [   15.394965] rdx: ffff830278e0f538   rsi: 0000000000000000   rdi: 0000000000000020
(XEN) [   15.402068] cr3: 000000027dc89000   cr2: 0000000000000024
(XEN) [   15.438757]    [<ffff82d040237e73>] R _rspin_lock+0x3/0x60
(XEN) [   15.439796]    [<ffff82d04023496c>] S free_domheap_pages+0x2ac/0x440
(XEN) [   15.440964]    [<ffff82d040220e2b>] S grant_table.c#unmap_common_complete+0x1cb/0x420
(XEN) [   15.483392] Panic on CPU 3:
(XEN) [   15.483985] FATAL PAGE FAULT
(XEN) [   15.484564] [error_code=0000]
(XEN) [   15.485191] Faulting linear address: 0000000000000024
(XEN) [   15.487464] Manual reset required ('noreboot' specified)
```

### Run 3 (`logs/run3-tidx1-hvm64.log`, fresh boot `291e9779-192e-434b-9ade-c25e9115ce23`)

```text
DETECTED_PANIC=1 after 2 half-seconds
(XEN) [   14.734410] ----[ Xen-4.19.6  x86_64  debug=n  Not tainted ]----
(XEN) [   14.735557] CPU:    3
(XEN) [   14.736040] RIP:    e008:[<ffff82d040237e73>] _rspin_lock+0x3/0x60
(XEN) [   14.737205] RFLAGS: 0000000000010246   CONTEXT: hypervisor (d1v0)
(XEN) [   14.738354] rax: 4000000000000000   rbx: 0000000000000000   rcx: 1bfffffffffffffe
(XEN) [   14.739741] rdx: ffff830278e0f538   rsi: 0000000000000000   rdi: 0000000000000020
(XEN) [   14.746679] cr3: 000000027dc89000   cr2: 0000000000000024
(XEN) [   14.782749]    [<ffff82d040237e73>] R _rspin_lock+0x3/0x60
(XEN) [   14.783791]    [<ffff82d04023496c>] S free_domheap_pages+0x2ac/0x440
(XEN) [   14.784990]    [<ffff82d040220e2b>] S grant_table.c#unmap_common_complete+0x1cb/0x420
(XEN) [   14.831021] Panic on CPU 3:
(XEN) [   14.831593] FATAL PAGE FAULT
(XEN) [   14.832181] [error_code=0000]
(XEN) [   14.832780] Faulting linear address: 0000000000000024
(XEN) [   14.835035] Manual reset required ('noreboot' specified)
```

### Run 6 (`logs/run6-tidx0-pv64.log`, PV64 peer d1 on CPU 3, PV64 share d2 on CPU 2, `tidx=0`)

```text
DETECTED_PANIC=1 after 3 half-seconds
(XEN) [   14.863534] ----[ Xen-4.19.6  x86_64  debug=n  Not tainted ]----
(XEN) [   14.864559] CPU:    3
(XEN) [   14.864995] RIP:    e008:[<ffff82d040237e73>] _rspin_lock+0x3/0x60
(XEN) [   14.866047] RFLAGS: 0000000000010246   CONTEXT: hypervisor (d1v0)
(XEN) [   14.867084] rax: 4000000000000000   rbx: 0000000000000000   rcx: ffff830266884000
(XEN) [   14.868340] rdx: ffff830278e0f5c0   rsi: 0000000000000000   rdi: 0000000000000020
(XEN) [   14.874609] cr3: 000000027db34000   cr2: 0000000000000024
(XEN) [   14.907230]    [<ffff82d040237e73>] R _rspin_lock+0x3/0x60
(XEN) [   14.908176]    [<ffff82d04023496c>] S free_domheap_pages+0x2ac/0x440
(XEN) [   14.910523]    [<ffff82d040220e2b>] S grant_table.c#unmap_common_complete+0x1cb/0x420
(XEN) [   14.939178]    [<ffff82d0402ee5f3>] S pv_hypercall+0x2e3/0x400
(XEN) [   14.949498] Panic on CPU 3:
(XEN) [   14.950019] dom2 mfn 0x202f43 page->count_info 0xc000000000000001
(XEN) [   14.951078] FATAL PAGE FAULT
(XEN) [   14.951614] [error_code=0000]
(XEN) [   14.952159] Faulting linear address: 0000000000000024
(XEN) [   14.956329] Manual reset required ('noreboot' specified)
```

### Symbol resolution (`logs/symbols.log`, `/usr/lib/debug/xen-syms-4.19.6`)

```text
$1 = 32
$2 = 4
Line 513 of "/usr/src/xen-4.19.6/xen/common/spinlock.c" starts at address 0xffff82d040237e73 <_rspin_lock+3> and ends at 0xffff82d040237e77 <_rspin_lock+7>.
Line 67 of "/usr/src/xen-4.19.6/xen/arch/x86/include/asm/nospec.h" starts at address 0xffff82d04023496c <free_domheap_pages+684> and ends at 0xffff82d04023496f <free_domheap_pages+687>.
Line 1663 of "/usr/src/xen-4.19.6/xen/common/grant_table.c" starts at address 0xffff82d040220e2b <unmap_common_complete+459> and ends at 0xffff82d040220e30 <unmap_common_complete+464>.
Line 1723 of "/usr/src/xen-4.19.6/xen/common/grant_table.c" starts at address 0xffff82d040221389 <gnttab_unmap_grant_ref+777> and ends at 0xffff82d040221391 <gnttab_unmap_grant_ref+785>.
   0xffff82d040237e70 <_rspin_lock>:	mov    %rsp,%rdx
   0xffff82d040237e73 <_rspin_lock+3>:	movzwl 0x4(%rdi),%eax
```

`offsetof(struct domain, page_alloc_lock)` is `32` (`0x20`) and `offsetof(rspinlock_t, recurse_cpu)` is `4`, so with `d == NULL` (`rbx = 0`, `rdi = 0x20`), `movzwl 0x4(%rdi), %eax` faults at `0x24`, confirming `free_domheap_pages()` (`xen/common/page_alloc.c:2505`) read `d = NULL` after `share_xenoprof_page_with_guest()` (`xen/common/xenoprof.c:199`) cleared `page_set_owner(page, NULL)`.

## Normal-use check (`logs/normal-use.log`)

Ran on `XL-035-r43` before Run 1, on the same `xen43` release hypervisor:
1. Standard XTF guest boot checks: `test-pv64-example` (`SUCCESS`) and `test-hvm64-example` (`SUCCESS`).
2. Serialized normal path of the same two-domain harness (`mode=0`, where `xenoprof-share` waits for `xenoprof-peer` to finish `GNTTABOP_unmap_grant_ref` before calling `XENOPROF_get_buffer`), 100 iterations each across PV64 peer (`tidx=1`), HVM64 peer (`tidx=1`), and HVM64 peer (`tidx=0`):

```text
test-pv64-example                        SUCCESS
test-hvm64-example                       SUCCESS
...
[2026-12-22 03:12:48] INFO peer=7 mode=0 tidx=1 iters=100 nbuf=1 bufsize=4208 npages=2 mfn0=0x278f02
[2026-12-22 03:12:48] Completed 100 iteration(s) in mode=0 without hypervisor fault
[2026-12-22 03:12:48] Test result: SUCCESS
[2026-12-22 03:12:48] INFO connected to share_dom=8 (self=7 mode=0)
[2026-12-22 03:12:48] Peer completed 100 iteration(s)
[2026-12-22 03:12:48] Test result: SUCCESS
...
[2026-12-22 03:12:48] INFO peer=9 mode=0 tidx=1 iters=100 nbuf=1 bufsize=4208 npages=2 mfn0=0x2655d6
[2026-12-22 03:12:48] Completed 100 iteration(s) in mode=0 without hypervisor fault
[2026-12-22 03:12:48] Test result: SUCCESS
[2026-12-22 03:12:48] Environment: HVM 64bit (Long mode 4 levels)
[2026-12-22 03:12:48] INFO connected to share_dom=10 (self=9 mode=0)
[2026-12-22 03:12:48] Peer completed 100 iteration(s)
[2026-12-22 03:12:48] Test result: SUCCESS
...
[2026-12-22 03:12:48] INFO peer=11 mode=0 tidx=0 iters=100 nbuf=1 bufsize=4208 npages=2 mfn0=0x2655d6
[2026-12-22 03:12:48] Completed 100 iteration(s) in mode=0 without hypervisor fault
[2026-12-22 03:12:48] Test result: SUCCESS
```

## Evidence tier

Live pre-fix effect on an unpatched release (`debug=n`) Xen 4.19.6 (`r43`) hypervisor built with the Qubes OS 4.3 `xen/.config` (`CONFIG_XENOPROF=y`, `# CONFIG_XSM is not set`) in nested KVM (`xenlab`), KSM off (`ksm/run = 0`, `mem-merge=off`), with no hypervisor instrumentation or lab assistance. No fix was written or tested in this lane.

## Cleanup

All six `xenlab` VMs started by this lane (`XL-035-r43`, `XL-035-r43-r2`, `XL-035-r43-r3`, `XL-035-r43-r4`, `XL-035-r43-pv`, `XL-035-r43-pv2`) were stopped with `xenlab stop` and their disk overlays removed (`xenlab list --running` confirmed zero `XL-035*` VMs remaining).
