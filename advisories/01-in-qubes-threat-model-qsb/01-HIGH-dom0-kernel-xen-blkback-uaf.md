# dom0 kernel: a qube can make the block backend use a freed device structure (XSA-544)

A compromised Linux qube can make the dom0 kernel free the structure that describes one of its virtual disks on a default Qubes OS 4.3.2 installation. Event-channel bindings in dom0 still point to that structure, and the teardown code in dom0 then uses it after the free. A live test with a delayed test disk showed two such uses of the freed pointer in dom0. The test captured no reuse of the freed memory, no overwrite with a payload and no code execution.

## What to do

Update dom0 and restart it. [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt), published on 11 December 2026, ships the fix for XSA-544 in three dom0 kernel packages:

- `7.3.7-2`
- `6.18.66-2`
- `6.12.120-2`

On 18 December 2026 the fixed kernels were still only in security-testing and current-testing. The stable current repository had affected kernels in all three series, the newest being 6.18.64-1, 7.3.5-1 and 6.12.118-1. current-testing also has the newer kernels 6.18.68-1, 7.3.9-1 and 6.12.122-1. They are built from Linux 6.18.68, 7.3.9 and 6.12.122, which contain both commits of the XSA-544 fix. To install from security-testing, run `sudo qubes-dom0-update --enablerepo=qubes-dom0-security-testing` in dom0.

To see which kernel packages are installed, run `rpm -q kernel kernel-latest kernel-612` in dom0. `uname -r` shows the kernel that dom0 runs, which changes only after the restart. A kernel older than the fixed release of its series is affected. If you use Anti Evil Maid, reseal your passphrase after the kernel update, as QSB-129 says.

No sysctl, qrexec policy or firewall rule works around the bug at runtime. A running Linux qube can always write to the state node of its own disk while disk I/O is active. Until dom0 is updated, keep block-device activity of untrusted qubes to a minimum.

No advisory in this repository is an official Qubes Security Bulletin. Nothing from this repository went to the Qubes security team before it met full verification standards. This page claims no credit for XSA-544.

| At a glance | Details |
|---|---|
| Affected | dom0 kernels older than `7.3.7-2`, `6.18.66-2` and `6.12.120-2` in their series. `kernel-6.18.64-1.qubes.fc41.x86_64` was tested live. |
| Fixed by | QSB-129 with the fix for [XSA-544][xsa544]. |
| Upstream status | [`qubes-issues#11315`][issue] was closed as completed on 10 December 2026. [`qubes-linux-kernel#1426`][pr1426] was merged the same day. |
| Rating in this repository | HIGH |

## Who is affected, and why it is in the threat model

Every running Linux qube in Qubes OS 4.3.2 uses the `xen-blkback` driver of the dom0 kernel for its virtual disks: root, private, volatile and kernel modules. It takes only one compromised PVH or HVM Linux qube of a default installation. That qube needs no special privileges, no non-default feature and no user interaction. That puts the bug inside the Qubes threat model.

QSB-129 says about XSA-544 in `xen-blkback` that it "means that any qube could attempt to attack dom0", and that "the most probable outcome is a crash".

The defect is in the Linux kernel of dom0, not in the Xen hypervisor. The Xen Project published it as XSA-544.

## What was shown, and what was not

| Claim | State of the evidence |
|---|---|
| dom0 uses the device structure after freeing it | Observed live with kprobes in dom0. One release of the structure was followed by 2 calls that used the same pointer. |
| The freed memory was reused by another object | Not observed. The decisive run counted 0 reclaims of the freed address. |
| A controlled write, a controlled instruction pointer, or code execution in dom0 from a qube | Not identified and not demonstrated. |
| This repository's patch prevents the observed use after free | Shown live on a booted kernel with the patch, `6.18.65-patched` ([Trace 34][trace34]): `W2_POINTER_MATCHES count=0`. The fixed kernel packages of QSB-129 were not tested this way. |

The live test had help from the lab. The test disk was a read-only device with a 750 ms delay (`dm-delay`), so that I/O was still in flight during teardown.

This repository rates the finding HIGH. It is a confirmed use-after-free in the dom0 kernel that a qube can trigger on a default installation. Its risk is bounded memory corruption, denial of service and loss of integrity. No way to execute code was identified or demonstrated, but that doesn't rule it out.

## How the bug works

Each qube may write the state node of its own disk frontends in XenStore. The node is `/local/domain/<domid>/device/vbd/<vdev>/state`, with the permissions `n<domid>,r0`.

A compromised qube keeps disk I/O requests in flight and then writes `0` to that node. The value `0` is the state `XenbusStateUnknown`. Four things follow in dom0:

1. `frontend_changed()` reacts to this state by calling `device_unregister(&dev->dev)` at once. It does not check `xenbus_dev_is_online(dev)` first, unlike the path for `XenbusStateClosed`.
2. `xen_blkbk_remove()` calls `xen_blkif_disconnect()`. That function sees `ring->inflight > 0` and returns `-EBUSY`. So it skips `unbind_from_irqhandler()` and `xenbus_unmap_ring_vfree()`.
3. `xen_blkbk_remove()` ignores the `-EBUSY` return value. `device_unregister()` drops the last reference on `struct xenbus_device`. This runs `xenbus_dev_release()`, which calls `kfree(xendev)` synchronously. It is synchronous because `CONFIG_DEBUG_KOBJECT` is disabled in Qubes dom0 kernels.
4. Two users of the structure never called `get_device(&dev->dev)`. The event-channel IRQ bindings keep the pointer in `info->u.interdomain`, in `events_base.c`. The deferred block teardown keeps it in `blkif->be->dev`. When the in-flight I/O finishes, the deferred `xen_blkif_free()` runs. `__unbind_from_irq()` then executes `atomic_dec(&dev->event_channels)`. That is a 4-byte write at offset `960` into the `kmalloc-1k` object that is already freed. Two more functions reference the freed structure: `xenbus_unmap_ring_vfree()` and `handle_irq_for_port()`.

Stock Qubes dom0 kernels run without KASAN, so this use-after-free happens silently. Repeated triggering across the disks of a qube writes into freed or reused `kmalloc-1k` slab memory in dom0. That is a risk of kernel memory corruption and a risk to the stability and integrity of dom0.

## Checking a dom0 that is not updated

This read-only check in dom0 does not trigger the bug:

```bash
uname -r
lsmod | grep xen_blkback
grep -E 'CONFIG_DEBUG_KOBJECT|CONFIG_RANDOM_KMALLOC_CACHES' "/boot/config-$(uname -r)"
# Check guest write permissions on a running qube's VBD state node (replace 'personal' with any running qube):
DOMID=$(xl domid personal)
xenstore-ls -p "/local/domain/${DOMID}/device/vbd" | grep -E 'state =|n'"${DOMID}"
```

A dom0 is affected if all of these hold:

- it runs Qubes OS 4.3.2
- the running kernel, printed by the first line of the check, is older than the fixed release of its series: 7.3.7-2, 6.18.66-2 or 6.12.120-2
- `xen_blkback` is loaded
- the kernel configuration says `# CONFIG_DEBUG_KOBJECT is not set`
- the `state` nodes of the disks are writable by the qube (`n<domid>,r0`)

## Evidence

| Tested on | Version |
|---|---|
| Environment | Qubes OS 4.3.2 in the main lab of this audit, where Qubes runs as a KVM virtual machine. The traces do not record whether KSM was on. |
| Repositories | `latest + security-testing` |
| dom0 kernel | `kernel-6.18.64-1.qubes.fc41.x86_64` |
| Source read | Linux `6.18.63` and `6.18.64` |

### The live trace

[Trace 17](../../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt) was recorded with the live demonstrator in [`reproducers/H09-01-H10-01-live-chain/`](../../reproducers/H09-01-H10-01-live-chain/README.md), which is not weaponized. The target was a disposable, delayed, read-only test disk attached to an isolated test qube. Kprobes in dom0 recorded the release of the structure, which ends in `kfree()`. They then recorded two calls of `__unbind_from_irq()` after the free, on exactly the same address of `struct xenbus_device`:

```text
[   95031.229386] RELEASE dev=0xffff888105cb1c50 xendev=0xffff888105cb1c00
[   95031.906563] UNBIND  xendev=0xffff888105cb1c00 irq=0x107 port=0x246 (582)
[   95031.910515] UNBIND  xendev=0xffff888105cb1c00 irq=0x108 port=0x247 (583)

RELEASE_EVENTS count=1
MATCHING_POST_FREE_UNBINDS count=2
GUEST_REMOTE_PORTS p0=23 p1=25
POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS count=0
RECLAIMS_OF_FREED_ADDRESS count=0
POST_FREE_SAME_CPU_1K_ALLOCS count=332
```

The pointers match exactly through `container_of`, because `offsetof(struct xenbus_device, dev) == 0x50`:

- `dev = 0xffff888105cb1c50` gives `xendev = dev - 0x50 = 0xffff888105cb1c00`. It was freed at `ts=95031.229386`.
- About 677 ms later, `__unbind_from_irq()` ran for both queues. The timestamps are `ts=95031.906563` and `ts=95031.910515`. The IRQs were `irq=0x107` and `0x108`. They belong to the local ports 582 and 583 of dom0, `0x246` and `0x247` in hex. Both calls dereferenced the freed `xendev=0xffff888105cb1c00`. Both executed `atomic_dec(&dev->event_channels)` at offset 960.

### Corrections to earlier lab runs

[`CORRECTIONS.md`](../../reproducers/H09-01-H10-01-live-chain/CORRECTIONS.md) corrects earlier draft notes on four points:

1. Remote and local event-channel ports. Earlier logs filtered the upcalls in dom0 by the remote ports on the qube's side, 23 and 25. The right filter is the local ports of dom0, 582 and 583. Earlier counts of 2,151 to 8,426 upcalls on the target ports after the free are retracted.
2. A bounded write, not an unbounded one. The block backend stops its worker threads before the free. `info->is_active` stays set, and the port stays masked on the late-EOI path. So the decisive run observed `POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS = 0`. Earlier claims of an unbounded `+1` increment after the free are retracted.
3. The XenStore error buffer. `xenbus_vprintf()` uses `PRINTF_BUFFER_SIZE = 4096`, not 1024. So it does not allocate from `kmalloc-1k`.
4. The separate QubesDB leak finding doesn't help here. It leaks only residual bytes of a dom0 userspace process, `qubesdb-daemon`, and no kernel KASLR, direct-map or SLUB pointers.

### How far the write could reach

Can the bounded decrement at the fixed offset 960 reach a useful field of another `kmalloc-1k` object? A [defensive assessment](../../verification/adversarial-review/third-pass/assess-h10-01-rce-assessment.json) examined this question first, and live reclaim measurements followed. The decrement subtracts the number of queues, m, from `event_channels`. With multi-queue, m is in the range `1..num_online_cpus()`. That is up to 16 queues on a dom0 with 16 vCPUs, and 2 per disk in default configurations.

The freed object, on the live `6.18.64-1.qubes`:

- `sizeof(struct xenbus_device) = 984` bytes
- `kzalloc(sizeof(*xendev) + stringlen)` requests about 1006 bytes (`~1006`). That lands in `kmalloc-1k`. Its slabs have `object_size = 1024` and `objs_per_slab = 32`.
- `event_channels` is at offset 960, and `events` is at offset 964.

What could reclaim the slot, in the strongest reading for an attacker:

- The normal `kmalloc-1k` caches (`KMALLOC_NORMAL`) hold allocations that a qube can trigger. Those of `gntdev` are an example. Its arrays `map->pages[120]` and `map_ops[30]` reach offsets near 960. They hold page pointers and `host_addr` values.
- Allocations of the storage stack are in the same size class.
- `CONFIG_CFI_CLANG` is not enabled on the stock dom0.

What stands in the way, as observed on the live dom0:

- `CONFIG_RANDOM_KMALLOC_CACHES=y` with `RANDOM_KMALLOC_CACHES_NR=15`. That gives 16 buckets for 1 KiB objects, randomized per boot. The victim object is allocated in `xenbus_probe_node()`. An allocation from another call site hits its bucket with probability `1/16`. Repeating the same call site does not re-roll the bucket.
- `CONFIG_SLAB_FREELIST_RANDOM=y`
- `CONFIG_SLAB_FREELIST_HARDENED=y`
- `CONFIG_INIT_ON_FREE_DEFAULT_ON=y`
- `CONFIG_HARDENED_USERCOPY=y`
- `CONFIG_RANDOMIZE_BASE=y` (KASLR)
- Default qubes have only 3 to 4 disks, and fewer than 8 active queues (`<8`) in typical configurations.
- The attacker has blind SLUB timing and no way to read kernel memory.
- No indirect call through a function pointer happens after the free, because `dev->release` runs before it.
- In the decisive live run, `RECLAIMS_OF_FREED_ADDRESS = 0`. The 332 allocations of 1 KiB on the same CPU after the free had requested sizes of 544, 576, 616 and 728 bytes. For those sizes the offsets 960 and 964 lie in the trailing slab padding, not in live fields.

### The model under sanitizers

The standalone C model fails under ASan and UBSan before the fix and passes after it:

```bash
# Pre-fix (triggers ASan heap-use-after-free 4-byte WRITE in both modes):
clang -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined \
  reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_01_blkback_xendev_uaf.c \
  -o /tmp/test_h10_01_pre
/tmp/test_h10_01_pre        # fails with ASan heap-use-after-free (unbind_from_irqhandler)
/tmp/test_h10_01_pre irq    # fails with ASan heap-use-after-free (handle_irq_for_port)

# Post-fix (-DFIX_APPLIED):
clang -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -DFIX_APPLIED \
  reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_01_blkback_xendev_uaf.c \
  -o /tmp/test_h10_01_post
/tmp/test_h10_01_post
# Expected: PASS: FIX_APPLIED prevented all UAFs in both online=1 and online=0 paths.
```

## The fix

### In Linux and in Qubes OS

Mainline Linux fixes the defect as XSA-544 in two commits:

- `d03e35d8317a`, "xen/events: take xenbus device reference for events"
- `9a4a429a9682`, "xen/blkback: avoid freeing xenbus-device before end of use"

They are in the mainline tree of Linus Torvalds (`torvalds/linux.git`). Its `master` was at `07aa4b02beee` when checked. The merge of 9 December 2026 is `a05103f55401`. The [mainline cross-check](../../verification/verified-patches/linux-upstream-mainline-2026-12-10.md) has the details.

In Qubes OS the fix is in the kernel packages named under "What to do". `7.3.7-2` is on `main`. On the `stable-6.18` branch, commit `0cc679f494` backports it for 6.18.66-2.

### The patch in this repository

[`11315-linux-xen-blkback-events-uaf.patch`](../../patches/verified/linux-kernel/11315-linux-xen-blkback-events-uaf.patch) is a standalone fix for Linux 6.18.65. It predates the official fix. It changes two files:

1. Event channels, in `drivers/xen/events/events_base.c`. `xen_irq_info_evtchn_setup()` now takes `get_device(&dev->dev)` when it binds an interdomain event channel. `delayed_free_irq()` releases it with `put_device(&dev->dev)` after the teardown.
2. The block backend, in `drivers/block/xen-blkback/xenbus.c`. It takes `get_device(&dev->dev)` for `be->dev`. It releases that reference at the end of `xen_blkif_free()`. Under `XenbusStateUnknown`, it now requires `!xenbus_dev_is_online(dev)` before it unregisters the device.

The patch also handles `rebind_evtchn_irq()` on resume, which the earlier draft got wrong.

| Check of the patch | Result |
|---|---|
| Build | Kbuild with `-Werror` ([log][kbuild]). |
| Sanitizers on the real source | ASan and UBSan, `exit=1 -> 0` ([log][asanlog]). |
| Hostile review | PASS. |
| Live boot test | The kernel `6.18.65-patched` booted as dom0 in an isolated copy-on-write clone of the KVM virtual machine with Qubes OS 4.3.2. `W2_POINTER_MATCHES count=0` and `DOM0_DMESG_WARNINGS=0`. A normal `qvm-block` attach and detach with I/O passed ([Trace 34][trace34]). |

Do not deploy the earlier draft [`01-linux-xen-blkback-and-events-uaf.patch`](../../patches/third-pass/01-linux-xen-blkback-and-events-uaf.patch) ([`verification.log`](../../patches/third-pass/verification.log)) as it is. It was never compiled with Kbuild or boot-tested. It also leaks a reference on suspend and resume. The call `rebind_evtchn_irq(..., NULL)` is at `events_base.c:1763`. It overwrites the pointer with `info->u.interdomain = NULL` and never calls `put_device()`. That leaks the `struct device` reference.

<details>
<summary>Where the defect is in the source, file by file</summary>

- `drivers/block/xen-blkback/xenbus.c`: the `case XenbusStateUnknown:` of `frontend_changed()` unregisters the device without the online check. `xen_blkbk_remove()` ignores `-EBUSY` from `xen_blkif_disconnect()`. It drops `xen_blkif_put()` without pinning `be->dev` through `get_device()`.
- `drivers/xen/events/events_base.c`: `xen_irq_info_evtchn_setup()` stores the raw pointer `info->u.interdomain = dev` without `get_device(&dev->dev)`. `__unbind_from_irq()` and `handle_irq_for_port()` dereference that pointer with no guarantee that the object still lives.
- `drivers/xen/xenbus/xenbus_probe.c`: `xenbus_dev_release()` calls `kfree()` immediately when the `kref` drops to `0`.

</details>

## Upstream history

- 9 December 2026: the two fix commits were merged into mainline Linux.
- 10 December 2026: neither commit was in `v6.18.66` or `v6.18.67` yet. Those tags are the base of the Qubes kernel branch `stable-6.18`. Neither carried `Cc: stable` on merge. This audit requested stable backports on `stable@vger.kernel.org`. Greg KH confirmed the same morning that they were queued.
- 10 December 2026: this audit opened the PGP-signed packaging PR [`qubes-linux-kernel#1426`](https://github.com/QubesOS/qubes-linux-kernel/pull/1426). marmarek merged it the same day, which closed `qubes-issues#11315`.
- 11 December 2026: Qubes published QSB-129, "Use after free in Linux PV backends (XSA-544, XSA-546)". It covers those two Xen Security Advisories.

[XSA-544][xsa544] says that its issue "was disclosed in public" and lists no credit. This page makes no claim about who reported it.

## Code execution: what was checked

The analysis observed no direct control of the instruction pointer after the free, on the tested paths and binaries. The block driver in dom0 touched two 4-byte counters of the freed structure, at offsets `+960` and `+964`, not a function pointer. The analysis classifies the bug as Class C, with `PC_CONTROLLED = 0`. With the patch there is `0` access after the free.

<details>
<summary>What the analysis checked</summary>

`elf_cfg_check.py` disassembled `events_base.o` and `xen-blkback.ko`. It found `0` dynamic indirect calls or jumps across all 109 functions of `xen-blkback.ko`, and in `__unbind_from_irq` and `handle_irq_for_port`. `dev.release` at `+816` runs before `kfree()`.

The checks `M4b` and `M5` of [Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md) cover unusual mechanisms:

- The hardened freelist pointer of SLUB in Linux 6.18 sits at `+512`, so it does not overlap the written bytes: `[960..967] ∩ [512..519] = ∅`.
- All 7 callbacks embedded in `xenbus_device` sit below `+960`. One of them is `work.func` at `+928`, which is uninitialized on dom0 backends.
- The decrement at `+960` is bounded by the number of queues that the frontend requests. In dom0 that is `<= xenblk_max_queues == num_online_cpus()`.
- Across all `2^32 - 1` non-zero 32-bit increments at `+964` from `0xffffffff`, `0` produce an address in the `.text` of the kernel or of a module.

One limit applies to the last point. A Qubes dom0 is a 64-bit Xen PV guest without hardware `CR4.SMEP`. So targets in the lower half of the address space fault only when they are unmapped or NX in the active page tables. Non-canonical targets raise `#GP(0)`.

Poisoning all 1,024 bytes of the freed slot with `pc_canary_observer` gives `canary_hits = 0, PC_CONTROLLED = 0` before the fix. With `11315-linux-xen-blkback-events-uaf.patch` applied (`-DFIX_APPLIED`), `0` writes after the free and `0` use-after-free events occur (`PC_CONTROLLED = 0`).

A [further proof](../../verification/pc-control-proofs/proofs/lane-20-chain-blkback-slub-reclaim-dom0.md) looks at reclaim of the `kmalloc-1k` slot in several steps ([Trace 47](../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt)):

- It scans the DWARF layouts of 12 compiled `.ko` modules and of `events_base.o`. `0` of 44 `kmalloc-1k` structures place a function pointer or a `refcount_t` at `[960..967]`.
- The main kernel image `vmlinux` was not scanned. An object with a plain integer counter at `+960` would change the result.
- It verifies that `refcount_sub_and_test()` of Linux 6.18 saturates on underflow (`0xc0000000`).
- It models the isolation of kthread and process address spaces in a PV dom0 without `SMEP` (`PC_CONTROLLED = 0`).

</details>

The [proof notes](../../verification/pc-control-proofs/proofs/lane-01-11315-blkback.md) come with a [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-01-11315-blkback.json). The [proof index](../../verification/pc-control-proofs/README.md) has the matrix of unusual mechanisms `M1` to `M12`. [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run.

To run the proof from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-01-11315-blkback/tests/run_test.py
```

## References

| Item | Where |
|---|---|
| Live run and sanitizer run | [Trace 17][trace17] ([`.cast`][cast17]) |
| Test of the patch | [Trace 34][trace34] |
| Live demonstrator | [README][demo], [corrections][corrections] |
| C model | [source file][cmodel] |
| First report of the finding | [hunt result][hunt] |
| Verifier from the opposite model family | [verdict][verdict]: `CONFIRMED_QSB`, `HIGH` |
| Defensive exploitability review | [assessment][assess] |
| Live demonstrator result | [result][chain] |
| Ledger | [third-pass ledger][ledger] |

[xsa544]: https://xenbits.xen.org/xsa/advisory-544.html
[issue]: https://github.com/QubesOS/qubes-issues/issues/11315
[pr1426]: https://github.com/QubesOS/qubes-linux-kernel/pull/1426
[kbuild]: ../../verification/verified-patches/linux-kernel/kbuild-all-modules.log
[asanlog]: ../../verification/verified-patches/linux-kernel/11315-asan-pre-post.log
[trace17]: ../../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt
[cast17]: ../../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.cast
[trace34]: ../../traces/34-live-kernel-11315-blkback-uaf-post-fix.txt
[demo]: ../../reproducers/H09-01-H10-01-live-chain/README.md
[corrections]: ../../reproducers/H09-01-H10-01-live-chain/CORRECTIONS.md
[cmodel]: ../../reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_01_blkback_xendev_uaf.c
[hunt]: ../../verification/adversarial-review/third-pass/h10-xen-kernel-tcb-result.json
[verdict]: ../../verification/adversarial-review/third-pass/v10-xen-kernel-tcb-verdict.json
[assess]: ../../verification/adversarial-review/third-pass/assess-h10-01-rce-assessment.json
[chain]: ../../verification/adversarial-review/third-pass/h09h10-chain-result.json
[ledger]: ../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md

Models used: finding and verification by one Claude model and one Gemini model, one as hunter and one as verifier. The [third-pass ledger](../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md) records this pairing, with Claude Fable 5.2 or Opus 5.5 on one side and Gemini 4 Carbon or 4 Neon on the other. The ledger does not record which model did which step. Text by Claude Fable 5.2, with edits by Claude Fable 5.1 and Claude Opus 5.5. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the text.
