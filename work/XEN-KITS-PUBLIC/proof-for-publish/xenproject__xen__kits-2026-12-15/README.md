# Five Xen bugs re-run on staging e1b61f9f54f7 (15 December 2026)

The runs below showed four bugs on unmodified Xen. A malicious HVM guest kernel crashed the host by writing to
the emulated PIC from two vCPUs. A malicious guest kernel set a far single-shot timer, and the host CPU that held
it ran no other guest in the 40 seconds the test waited. A compromised device model made Xen free a page that its guest still maps. A malicious HVM guest kernel
crashed the `xl` process in dom0 that monitors it, by writing an eject request for its CD-ROM drive.

These are the runs behind four bug reports to the Xen security team. Each report says what breaks, who can trigger
it and what a fix has to do. The runs of a fifth bug, the remote time-area update, are here too: Xen published that
bug as XSA-552 on 15 December 2026. This folder holds the logs, the XTF test sources and the run scripts. It holds
no patch.

| Bug | Who triggers it | What happened on unmodified Xen |
|---|---|---|
| vPIC poll race | HVM guest kernel, 2 vCPUs | `Xen BUG at arch/x86/hvm/vpic.c:169`, host panic (release build) |
| Far single-shot timer | guest kernel (PV tested) | a guest pinned to the CPU that held the timer got no CPU time in 40 s (release build) |
| ioreq page rollback | the device model of an HVM guest | the guest lost a page that its p2m still maps (release build) |
| Remote time-area update | HVM guest kernel, 2 vCPUs | `FATAL PAGE FAULT` in `update_secondary_system_time()` (debug build only), now XSA-552 |
| `libxl` eject watch | HVM guest kernel with a CD-ROM, under `xl` | the `xl` monitor process of that guest died with `SIGSEGV` |

Copies of the earlier runs that the reports cite are under `logs/2026-12-12` and `logs/2026-12-13`, listed in
[Earlier runs](#earlier-runs).

## Setup

- Xen is staging `e1b61f9f54f7` (14 December 2026). Staging `63ff34b475b8` (15 December, with that day's XSA
  fixes) fixes the remote time-area update. It changes none of the functions the other four bugs go through. I
  compared those functions in the source but didn't boot that revision.
- Run names ending in `stockn` used an unmodified release build, and names ending in `stocky` an unmodified debug
  build. Names ending in `fixn` or `fixy` used a build with a small local change, to check what a fix has to do.
  The reports describe each change in words.
- Xen and an Ubuntu 24.04 dom0 ran in a QEMU/KVM virtual machine with 4 vCPUs and 4 GiB. Xen booted with
  `dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 noreboot`.
- KSM was on in the outer host. No result here is about timing or memory use.
- Each log starts with the boot ID of the outer host and a hash of the `xen.gz` it booted.
- The XTF tests are in `tests/`, and the scripts that ran them in `scripts/`. `vm_ctl.sh` starts and stops the
  virtual machine. Each `*_run.sh` script boots one build, runs one test and stops the machine.

## vPIC poll race

In `tests/xke2e-vpic-race2/main.c`, vCPU 1 turns special mask mode on and off with OCW3 writes. Meanwhile vCPU 0
polls the master PIC and acknowledges IRQ4 from the serial port. The guest config adds `serial = "pty"`.

```
$ scripts/vpic_run2.sh vpic_stockn 22721 stock-debugn runs-out/w2 6
(XEN) Xen BUG at arch/x86/hvm/vpic.c:169
(XEN) ----[ Xen-4.23-unstable  x86_64  debug=n  Not tainted ]----
(XEN) RIP:    e008:[<ffff82d040302ae0>] arch/x86/hvm/vpic.c#vpic_intack+0xc0/0xda
(XEN) Panic on CPU 3:
```

The harness saw the panic about 20 seconds after the test reported its setup ready (10:50:02 and 10:50:22 in the
dom0 log). In the `vpic_fixn` run, the poll bit was tested and cleared under the vPIC lock. That run finished:
`Success: survived 1000000 vPIC poll/SMM race iterations`.

Logs: `logs/w2/vpic_stockn-*` and `logs/w2/vpic_fixn-*`.

## Far single-shot timer

In `tests/xkp-sshot-far/main.c`, a PV guest pinned to host CPU 1 stops its periodic timer and sets one single-shot
timer 2^62 ns plus 1.5 s ahead. Then it blocks. The script `far_run.sh` pins dom0 to CPUs 0, 2 and 3. It runs the
XTF selftest on CPU 1 before and after the timer is set.

```
$ scripts/far_run.sh far_stockn 22723 stock-debugn runs-out/w2
(XEN) TSC deadline timer enabled
--- before: XTF pv64 selftest pinned to host CPU 1 (40 s limit) ---
Test result: SUCCESS
[selftest-before exit=0]
--- after: XTF pv64 selftest pinned to host CPU 1 (40 s limit) ---
[selftest-after exit=124]
test-pv64-selftest                           3   128     1     ------       0.0
--- Xen 'd' key: registers and stack of host CPU 1 ---
(XEN) CPU:    1
(XEN) RIP:    e008:[<ffff82d040203020>] __x86_return_thunk+0/0x2
(XEN)    [<ffff82d04024300a>] S common/softirq.c#__do_softirq+0x5a/0x95
(XEN)    [<ffff82d04032e996>] S arch/x86/domain.c#idle_loop+0xc6/0x123
```

After the timer was set, the selftest guest on CPU 1 got no CPU time in 40 seconds. In the `far_fixn` run, the
conversion saturated instead of wrapping. There the selftest finished in 2 seconds, and CPU 1 sat idle.

The first run didn't pin dom0, which had a vCPU on CPU 1. After the timer was set, dom0 stopped answering ssh.

Our RFC of 12 December on xen-devel, "x86/viridian: prevent overflow and zero interval in start_stimer()"
(https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00923.html), covers only the Viridian timer path.

Logs: `logs/w2/far_stockn-*`, `logs/w2/far_fixn-*` and, for the first run, `logs/w1/sshot_pv_stockn-*`.

## ioreq page rollback

In `tests/expu19v-ioreq-check/main.c`, a PV domain becomes the device model of a paused HVM guest. It creates an
ioreq server and maps the legacy ioreq page from a guest frame. Then it asks for the frames of the same server with
`XENMEM_acquire_resource`.

```
$ scripts/ioreq_run.sh ioreq_stockn 22713 stock-debugn runs-out/w1
... acq_rc=-1 pages_before=32752 pages_after=32751 delta=-1 mem_type_before=0(rc=0) mem_type_after=0(rc=0)
INVARIANT_VIOLATION: target tot_pages dropped 32752 -> 32751 (destroy rc=0, final=32751) while GFN 0xfeff0 remains mem_type=0(rc=0, HVMMEM_ram_rw=0)
```

The acquire call failed, and the page count of the guest still dropped while the frame stayed mapped as RAM. Xen
stayed up: the XTF selftest afterwards passed. In the `ioreq_fixn` run, the error path undid only what the failing
call had allocated, and the count stayed at 32752.

Logs: `logs/w1/ioreq_stockn-*` and `logs/w2/ioreq_fixn-*`.

## Remote time-area update

Xen published this race as XSA-552 on 15 December 2026, with the fix in staging commits `0f55dac2b9` and
`63ff34b475`. The runs below used the tree before that fix.

In `tests/xke2e-vcpu-time-uaf/main.c`, vCPU 1 registers and unregisters its secondary time area by physical
address, 200,000 times. Meanwhile vCPU 0 keeps registering a time area for vCPU 1 by virtual address. The script
`time_uaf.sh` runs the 64-bit guest, then the 32-bit one. In the runs ending in `_pin`, the threads of the outer QEMU
were pinned to two host CPUs.

```
$ scripts/time_uaf.sh time_stocky_pin 22731 stock-debugy 20,21 runs-out/w3 400
(XEN) ----[ Xen-4.23-unstable  x86_64  debug=y  Not tainted ]----
(XEN) RIP:    e008:[<ffff82d04037c434>] update_secondary_system_time+0x109/0x21b
(XEN)    [<ffff82d04037cbcf>] F arch/x86/time.c#__update_vcpu_system_time+0x98/0xfc
(XEN)    [<ffff82d04037d014>] F force_update_vcpu_system_time+0xe/0x14
(XEN)    [<ffff82d040348eac>] F compat_vcpu_op+0x347/0x371
```

The 32-bit guest crashed the debug build in this run. Two other runs of the same build didn't hit the window: a
second pinned run, `time_stocky_pin2`, and an unpinned one, `time_stocky`. The release build didn't fault in either the pinned or
the unpinned run, and it showed no late write in the pages of the guest (`post_unmap_writes=0`). The test only sees
a late write that lands after the guest has cleared the page again. So the clean release runs don't show that
release builds are safe. A debug build with the domain lock held around the remote update (`time_fixy_pin`) ran
both guests without a fault. Since the unmodified build doesn't fault every time, that run shows little.

Logs: `logs/w3/time_stocky_pin-*`, `logs/w3/time_stockn_pin-*`, `logs/w4/*`, `logs/w2/time_stocky-*` and
`logs/w2/time_stockn-*`.

## libxl eject watch

`scripts/libxl_run.sh` creates a paused HVM guest with a CD-ROM (`disk = [ "file:/tmp/cd1.iso,hdc:cdrom,r" ]`), so
that `xl` keeps its monitor process with the eject watch. It then writes the nodes of the guest's frontend from
dom0. The guest owns those nodes (`n1,r0` for domain 1, `n2,r0` for domain 2), so the guest can make the same writes. The first case writes only
`eject`. The second also points the `backend` node at a made-up domain first.

```
=== plain: xl create -p (domain stays paused; xl's monitor registers the eject watch) ===
/local/domain/1/device/vbd/5632/backend = "/local/domain/0/backend/qdisk/1/5632"   (n1,r0)
/libxl/1/device/vbd/5632/dev = "hdc"   (n0)
--- write device/vbd/5632/eject = eject ---
XL_MONITOR=DEAD
[   29.760553] xl[1041]: segfault at 0 ip 000070ade5b9b436 sp 00007ffd61a207c8 error 4 in libc.so.6[70ade5a28000+189000] likely on CPU 2 (core 0, socket 0)
```

Both cases killed the monitor. The frontend has no `dev` node, unlike the `/libxl` path. The libxl driver of
libvirt doesn't enable this event: at libvirt master `f7f2bbab75b9` (14 December 2026), its `src/libxl` code enables
only the domain death event. The `xl` and `libxl` in
this dom0 image were built from staging `fd1959f8f6f5`, and `libxl_disk.c` is the same at `63ff34b475b8`.

Log: `logs/w5/libxl_stockn-*`.

## Earlier runs

These files are unchanged copies of earlier runs that the reports cite. The last column gives the tracker commit
that first published each one.

| Copy | Run | First published |
|---|---|---|
| `logs/2026-12-12/vpic/stock-1-*`, `stock-2-*` | vPIC test on an unmodified release build of staging `fd1959f8f6f5`: `Xen BUG at arch/x86/hvm/vpic.c:169` in both runs | `9c59367ef779` |
| `logs/2026-12-12/vpic/fixed-*` | the same test on a build that tests and clears poll under the vPIC lock and also reads the other PIC registers with the lock held: 1,000,000 iterations without a crash | `9c59367ef779` |
| `logs/2026-12-12/vcpu-time/stock-debug-1-*`, `stock-debug-2-*` | time-area test on an unmodified debug build of `fd1959f8f6f5`, QEMU threads pinned: `FATAL PAGE FAULT` in both runs | `9c59367ef779` |
| `logs/2026-12-13/ioreq/stock-release-dom0.log` | the first ioreq run, unmodified release build of `fd1959f8f6f5` | `c40f8c49fbfd` |
| `logs/2026-12-13/stime2tsc/conversion-unit-test.log` | the conversion at 2.1 to 6.0 GHz, unmodified and saturating | `6c56d05b5e2e` |
| `logs/2026-12-13/libxl/stock-guest-writes.log` | the guest rewrites its backend node and writes `eject`, and the `xl` monitor dies | `6ff890d5daf6` |
| `logs/2026-12-13/libxl/fixed.log` | the `/libxl` path restored, with extra checks on the backend path: the monitor stays alive and the regression list passes | `6ff890d5daf6` |
| `logs/2026-12-13/libxl/fix-reverted.log` | the change reverted: the monitor dies again | `6ff890d5daf6` |
| `logs/2026-12-13/libxl/event-fields.log` | the eject event read through the libxl API: `backend_domid=99 ... vdev=(null)` unmodified, `backend_domid=0 ... vdev=hdc` fixed | `6ff890d5daf6` |

## Same code on the stable branches

On 15 December 2026 I compared the functions each report names on the xenbits stable branches with staging
`217b999d4264`. This is a source comparison only. None of the stable branches was booted.

| Bug | Functions compared | Result |
|---|---|---|
| vPIC poll race | `vpic_ioport_read()`, `vpic_intack()` | the same on stable-4.17 to stable-4.22 |
| Far single-shot timer | `stime2tsc()`, `scale_delta()` | the same on stable-4.22; stable-4.17 to stable-4.21 have older versions with the same unchecked shift |
| ioreq page rollback | `ioreq_server_alloc_pages()`, `ioreq_server_free_mfn()` | the same on stable-4.17 to stable-4.22 |
| Remote time-area update | `update_secondary_system_time()`, `map_guest_area()` | the same on stable-4.18 to stable-4.22; stable-4.17 has no mapped time area |
| `libxl` eject watch | `libxl_evenable_disk_eject()` | the same on stable-4.17 to stable-4.22 |

Branch heads compared: stable-4.17 `8c9ebf3f31`, stable-4.18 `f1e71090c5`, stable-4.19 `43da705865`, stable-4.20
`539665a2a2`, stable-4.21 `2e40b1f2c8`, stable-4.22 `1d52afd7ca`.

## When each bug was first published

| Bug | First published in this tracker | Commit |
|---|---|---|
| Remote time-area update | 2 December 2026, with a claim of host compromise that was withdrawn on 12 December | `26264db5e0ed` |
| vPIC poll race | 5 December 2026 | `d43756b8684e` |
| Far single-shot timer | 13 December 2026, with its own proof | `6c56d05b5e2e` |
| ioreq page rollback | 13 December 2026 | `c40f8c49fbfd` |
| `libxl` eject watch | 13 December 2026 | `6ff890d5daf6` |

## Not tested

All runs were nested under KVM, which emulates the TSC-deadline timer for Xen. Nothing here ran on bare metal. The
far-timer run shows one CPU that stops scheduling, not what that does to a whole host under load.

Models used: findings by Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5, tests by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5.
