# Guest-triggerable dom0 kernel use-after-free in `xen-blkback` and `events_base.c`

> **Fixed for users by [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt) (11 December 2026):** Qubes' bulletin "Use after free in Linux PV backends (XSA-544, XSA-546)" ships the XSA-544 fix for this bug in the `dom0` kernel packages `7.3.7-2`, `6.18.66-2` and `6.12.120-2`. In Qubes' words, XSA-544 in `xen-blkback` "means that any qube could attempt to attack dom0", and "the most probable outcome is a crash". The bulletin covers Xen's advisories; XSA-544 lists no credit. **Am I affected?** In `dom0`: `rpm -q kernel kernel-latest`; an older release in the same series is affected. **Fix:** install the update (it reaches `security-testing` first), then restart `dom0`. [`#11315`](https://github.com/QubesOS/qubes-issues/issues/11315) was closed as completed on 10 December 2026. [XSA-544](https://xenbits.xen.org/xsa/advisory-544.html) says its issue "was disclosed in public"; this page claims no credit for it.

> **10 December 2026 upstream Linux mainline update (`XSA-544`):** Linus Torvalds' mainline tree (`torvalds/linux.git` `master` `07aa4b02beee`, merged 9 December 2026 via `a05103f55401`) now fixes this defect as **XSA-544** in commits `d03e35d8317a` (`xen/events: take xenbus device reference for events`) and `9a4a429a9682` (`xen/blkback: avoid freeing xenbus-device before end of use`; [full mainline cross-check](../../verification/verified-patches/linux-upstream-mainline-2026-12-10.md)). Neither commit is yet in `v6.18.66`/`v6.18.67` (`qubes-linux-kernel` `stable-6.18`) or carried `Cc: stable` on merge; on 10 December 2026 we requested stable backports on `stable@vger.kernel.org` (confirmed queued by Greg KH the same morning) and opened PGP-signed Qubes packaging PR [`qubes-linux-kernel#1426`](https://github.com/QubesOS/qubes-linux-kernel/pull/1426), which `@marmarek` **merged** on 10 December 2026 (`7.3.7-2` on `main`, backported to `6.18.66-2` `0cc679f494` on `stable-6.18`, closing `#11315`). This page makes no claim about who reported XSA-544.

> **Scope & verification summary:** Live `dom0` kprobes observed freed `xenbus_device` pointer dereferences during delayed-VBD `XenbusStateUnknown` teardown ([Trace 17](../../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt); no slab reclaim or code execution shown). The standalone kernel fix ([`11315-linux-xen-blkback-events-uaf.patch`](../../patches/verified/linux-kernel/11315-linux-xen-blkback-events-uaf.patch), resolving `rebind_evtchn_irq()` resume and `XenbusStateUnknown` refcounts) was booted in an isolated CoW Qubes 4.3.2 `dom0` (`6.18.65-patched`) and verified live (`W2_POINTER_MATCHES count=0`, normal `qvm-block` attach/detach PASS in [Trace 34](../../traces/34-live-kernel-11315-blkback-uaf-post-fix.txt)).

Any ordinary Linux qube on a default Qubes OS 4.3.2 installation can force the dom0 Linux kernel (`6.18.64-1.qubes`) to free a virtual block device's `struct xenbus_device` (`kmalloc-1k`) while dom0's event-channel IRQ bindings still hold dangling pointers to it, leading to post-free teardown calls with the same pointer. **No slab reuse, post-free payload overwrite, or code execution was captured.**

| | |
|---|---|
| **Finding ID** | `H10-01` |
| **Severity** | **HIGH** |
| **Packages / Versions tested** | `kernel-6.18.64-1.qubes.fc41.x86_64` on live Qubes OS 4.3.2 (`latest + security-testing`); Linux `6.18.63`/`6.18.64` (`drivers/block/xen-blkback/xenbus.c`, `drivers/xen/events/events_base.c`) |
| **Threat-model placement** | **Inside the Qubes threat model (QSB candidate)** — any single compromised default PVH/HVM Linux qube has write permission (`n<domid>,r0`) to its own XenStore `device/vbd/*/state` node and can trigger this dom0 kernel memory-lifetime defect without special privileges, non-default features, or user interaction. |
| **Reporting posture** | **Guest-triggerable dom0 kernel use-after-free with bounded memory-corruption and denial-of-service / integrity risk.** No controlled write, no controlled instruction pointer, and no guest-to-dom0 remote code execution (RCE) were identified or demonstrated. *(We do not claim RCE is impossible; only that no RCE primitive was identified or demonstrated.)* |
| **Proof method** | **Live Qubes OS 4.3.2 dom0 kprobe/ftrace pointer-matched UAF proof** on `kernel-6.18.64-1.qubes.fc41.x86_64` (`xenbus_dev_release` freeing `xendev=0xffff888105cb1c00`, followed by 2 pointer-matched `__unbind_from_irq` calls on dom0 local ports `582`/`583` (`0x246`/`0x247`), `POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS=0`, `RECLAIMS=0`), plus **ASan/UBSan pre-fix FAIL -> post-fix PASS** C harness ([Trace 17](../../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt)), and **live booted CoW `dom0` `6.18.65-patched` post-fix verification** (`W2_POINTER_MATCHES count=0`, `DOM0_DMESG_WARNINGS=0`, normal `qvm-block` I/O PASS in [Trace 34](../../traces/34-live-kernel-11315-blkback-uaf-post-fix.txt)). |
| **Independent reviewers** | Hunter [`h10-xen-kernel-tcb`](../../verification/adversarial-review/third-pass/h10-xen-kernel-tcb-result.json) -> Opposite-family verifier [`v10-xen-kernel-tcb`](../../verification/adversarial-review/third-pass/v10-xen-kernel-tcb-verdict.json) (`CONFIRMED_QSB`, `HIGH`) -> Defensive exploitability review [`assess-h10-01-rce`](../../verification/adversarial-review/third-pass/assess-h10-01-rce-assessment.json) -> Live demonstrator [`h09h10-chain`](../../verification/adversarial-review/third-pass/h09h10-chain-result.json) |
| **Reproducers** | [`reproducers/H09-01-H10-01-live-chain/`](../../reproducers/H09-01-H10-01-live-chain/README.md) (live AWS lab kprobe demonstrator + [`CORRECTIONS.md`](../../reproducers/H09-01-H10-01-live-chain/CORRECTIONS.md)) and [`reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_01_blkback_xendev_uaf.c`](../../reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_01_blkback_xendev_uaf.c) |
| **Traces** | [`17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt`](../../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt) ([`.cast`](../../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.cast)) & [`34-live-kernel-11315-blkback-uaf-post-fix.txt`](../../traces/34-live-kernel-11315-blkback-uaf-post-fix.txt) |
| **Booted, Kbuild & sanitizer-verified Linux 6.18.65 fix** | [`11315-linux-xen-blkback-events-uaf.patch`](../../patches/verified/linux-kernel/11315-linux-xen-blkback-events-uaf.patch) (resolves `rebind_evtchn_irq()` resume ref-leak & `XenbusStateUnknown` teardown; Kbuild `-Werror` + ASan `exit=1 -> 0` + live booted CoW `dom0` `6.18.65-patched` [Trace 34](../../traces/34-live-kernel-11315-blkback-uaf-post-fix.txt) + hostile review PASS: [Kbuild](../../verification/verified-patches/linux-kernel/kbuild-all-modules.log), [ASan](../../verification/verified-patches/linux-kernel/11315-asan-pre-post.log); earlier draft [`01-linux-xen-blkback`](../../patches/third-pass/01-linux-xen-blkback-and-events-uaf.patch) & [`verification.log`](../../patches/third-pass/verification.log)) |
| **Master ledger** | [`08-third-pass-deep-hunt-ledger.md`](../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md) |

*(None of the advisories in this repository is an official Qubes Security Bulletin, and nothing here has been submitted to the Qubes security team without meeting full verification standards. Note that this is a Linux kernel dom0-side defect — Linux kernel security + Qubes dom0 kernel — not a Xen hypervisor XSA.)*

## How a Qubes OS user is affected

Every running Linux qube in Qubes OS 4.3.2 uses dom0's `xen-blkback` kernel driver to serve its virtual disks (root, private, volatile, and kernel modules). Each guest is allowed to write its own XenStore frontend state node (`/local/domain/<domid>/device/vbd/<vdev>/state`, permissions `n<domid>,r0`).

If a compromised qube keeps disk I/O requests in flight and then writes `0` (`XenbusStateUnknown`) to its own VBD `state` node:

1. dom0's `frontend_changed()` handles `XenbusStateUnknown` by immediately calling `device_unregister(&dev->dev)` **without** checking `xenbus_dev_is_online(dev)` (unlike the `XenbusStateClosed` path).
2. `xen_blkbk_remove()` calls `xen_blkif_disconnect()`, which sees `ring->inflight > 0`, returns `-EBUSY`, and **skips** `unbind_from_irqhandler()` and `xenbus_unmap_ring_vfree()`.
3. `xen_blkbk_remove()` ignores the `-EBUSY` return value, and `device_unregister()` drops the last reference on `struct xenbus_device`, calling `xenbus_dev_release()` -> `kfree(xendev)` synchronously (because `CONFIG_DEBUG_KOBJECT` is disabled in Qubes dom0 kernels).
4. dom0's event-channel IRQ bindings (`events_base.c` `info->u.interdomain`) and deferred block teardown (`blkif->be->dev`) **never called `get_device(&dev->dev)`**. When the in-flight I/O finishes and deferred `xen_blkif_free()` runs, `__unbind_from_irq()` executes `atomic_dec(&dev->event_channels)` (a 4-byte write at offset `960`) on the **already-freed `kmalloc-1k` object** (and `xenbus_unmap_ring_vfree()` / `handle_irq_for_port()` also reference the freed `struct xenbus_device`).

Because stock Qubes dom0 kernels run without KASAN, this use-after-free happens silently. Repeated triggering across a qube's VBDs corrupts freed/reused `kmalloc-1k` slab memory in dom0, creating dom0 kernel memory-corruption and stability/integrity risk.

## Am I affected?

Run this read-only check in `dom0` (does not trigger the bug or modify anything):

```bash
uname -r
lsmod | grep xen_blkback
grep -E 'CONFIG_DEBUG_KOBJECT|CONFIG_RANDOM_KMALLOC_CACHES' "/boot/config-$(uname -r)"
# Check guest write permissions on a running qube's VBD state node (replace 'personal' with any running qube):
DOMID=$(xl domid personal)
xenstore-ls -p "/local/domain/${DOMID}/device/vbd" | grep -E 'state =|n'"${DOMID}"
```

A Qubes OS 4.3.2 dom0 running `kernel-6.18.64-1.qubes.fc41.x86_64` (or earlier `6.18.x`) with `xen_blkback` loaded, `# CONFIG_DEBUG_KOBJECT is not set`, and guest-writable `n<domid>,r0` VBD `state` nodes is affected.

## Reproducer & Verification

### 1. Live Qubes OS 4.3.2 dom0 kprobe/ftrace verification (`Trace 17`)

Using the non-weaponized live demonstrator in [`reproducers/H09-01-H10-01-live-chain/`](../../reproducers/H09-01-H10-01-live-chain/README.md) against a disposable delayed read-only test VBD attached to an isolated `h10-lab` AppVM on `kernel-6.18.64-1.qubes.fc41.x86_64`, dom0 kprobes directly recorded the `kfree()` (`xenbus_dev_release`) followed by two pointer-matched post-free `__unbind_from_irq()` calls on the exact same `struct xenbus_device` address:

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

Notice the exact `container_of` pointer match (`offsetof(struct xenbus_device, dev) == 0x50`) in [Trace 17](../../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt) (assisted by a 750 ms `dm-delay` test VBD):
- `dev = 0xffff888105cb1c50` -> `xendev = dev - 0x50 = 0xffff888105cb1c00` (freed at `ts=95031.229386`).
- ~677 ms later (`ts=95031.906563` and `ts=95031.910515`), both queues' `__unbind_from_irq()` (`irq=0x107` and `0x108`, local ports `582` and `583`) dereferenced the freed `xendev=0xffff888105cb1c00` and executed `atomic_dec(&dev->event_channels)` at offset `960`.

### 2. Explicit retractions & corrections from earlier lab runs

See [`reproducers/H09-01-H10-01-live-chain/CORRECTIONS.md`](../../reproducers/H09-01-H10-01-live-chain/CORRECTIONS.md). Earlier draft notes are explicitly corrected as follows:

- **Remote vs. local event-channel ports:** Earlier logs filtered dom0 upcalls using guest-side remote ports (`23`, `25`) instead of dom0's local ports (`582`, `583`). Earlier counts claiming 2,151–8,426 post-free target-port upcalls are **retracted**.
- **Bounded write primitive (not unbounded W1 in the decisive run):** Because blkback stops its worker threads before free while `info->is_active` remains set and the port masked on the late-EOI path, the decisive run observed **`POST_FREE_LATEEOI_ACKS_ON_TARGET_IRQS = 0`**. Earlier claims of an unbounded post-free `+1` increment primitive are **retracted**.
- **XenStore error buffer:** `xenbus_vprintf()` uses `PRINTF_BUFFER_SIZE = 4096` (not `1024`), so it does not allocate from `kmalloc-1k`.
- **No synergy with `H09-01`:** `H09-01` leaks dom0 **userspace** (`qubesdb-daemon`) residual bytes only — not kernel KASLR, direct-map, or SLUB pointers.

### 3. Second-order exploitability assessment (defensive analysis)

A dedicated defensive assessment ([`assess-h10-01-rce-assessment.json`](../../verification/adversarial-review/third-pass/assess-h10-01-rce-assessment.json)) and follow-up live reclaim measurements examined whether the bounded fixed-offset `-m` decrement at offset `960` (`event_channels`, where multi-queue count `m = 1..num_online_cpus()`, up to `16` queues on a 16-vCPU dom0, or `2` per VBD in default configs) can reach useful `kmalloc-1k` victim fields:

- **Victim object geometry on live `6.18.64-1.qubes`:** `sizeof(struct xenbus_device) = 984` bytes; `kzalloc(sizeof(*xendev) + stringlen)` requests `~1006` bytes -> `kmalloc-1k` (`object_size = 1024`, `objs_per_slab = 32`), with `event_channels` at offset `960` and `events` at offset `964`.
- **Steelmanned candidate reclaim surface:** In `KMALLOC_NORMAL` `kmalloc-1k`, guest-driven allocations such as `gntdev` (`map->pages[120]` / `map_ops[30]` where `host_addr` / page pointers span offsets near `960`) or storage-stack allocations exist in the same size class, and `CONFIG_CFI_CLANG` is not enabled on stock dom0.
- **Live dom0 mitigations & obstacles observed:**
  - `CONFIG_RANDOM_KMALLOC_CACHES=y` (`RANDOM_KMALLOC_CACHES_NR=15`, 16 per-boot randomized `kmalloc-1k` buckets): any cross-callsite allocation hits the victim `xenbus_probe_node()` bucket with probability `1/16`, and repeating the same callsite does not re-roll the bucket.
  - `CONFIG_SLAB_FREELIST_RANDOM=y`, `CONFIG_SLAB_FREELIST_HARDENED=y`, `CONFIG_INIT_ON_FREE_DEFAULT_ON=y`, `CONFIG_HARDENED_USERCOPY=y`, and `CONFIG_RANDOMIZE_BASE=y` (KASLR).
  - Default qubes have only 3–4 VBDs (and `<8` active queues in typical configurations), blind SLUB timing with zero kernel memory-read oracle, and **no post-free indirect function-pointer call** (`dev->release` runs before the free).
  - In the decisive live run (`RECLAIMS_OF_FREED_ADDRESS = 0`), the 332 post-free same-CPU 1 KiB allocations had requested sizes `544`, `576`, `616`, and `728` bytes — placing offsets `960`/`964` inside trailing slab padding rather than live fields.
- **Conclusion:** Rated **HIGH** as a confirmed default-install guest-triggerable dom0 kernel UAF with bounded memory-corruption and DoS/integrity risk. No controlled write, controlled PC, or guest-to-dom0 RCE primitive was identified or demonstrated.

### 4. Standalone ASan/UBSan pre-fix -> post-fix verification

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

## Immediate Workaround

There is **no runtime sysctl, qrexec policy, or firewall workaround** that prevents a running Linux qube from writing to its own VBD `state` node while disk I/O is active. A reviewed and boot-tested `dom0` kernel update is required (**do not deploy [`01-linux-xen-blkback-and-events-uaf.patch`](../../patches/third-pass/01-linux-xen-blkback-and-events-uaf.patch) as-is**: it has not been Kbuild-compiled or boot-tested, and `rebind_evtchn_irq(..., NULL)` at `events_base.c:1763` overwrites `info->u.interdomain = NULL` without `put_device()`, leaking the `struct device` reference on suspend/resume). The standalone replacement [`11315-linux-xen-blkback-events-uaf.patch`](../../patches/verified/linux-kernel/11315-linux-xen-blkback-events-uaf.patch) resolves the `rebind_evtchn_irq()` ref-leak and `XenbusStateUnknown` ordering, compiles cleanly under Kbuild `-Werror`, and passed live booted-`dom0` verification (`W2_POINTER_MATCHES count=0`, [Trace 34](../../traces/34-live-kernel-11315-blkback-uaf-post-fix.txt)). Until an official Qubes kernel update ships, minimize untrusted block-device activity.

## Technical Details

### Upstream locations

- `drivers/block/xen-blkback/xenbus.c` (`frontend_changed()` `case XenbusStateUnknown:` calls `device_unregister(&dev->dev)` without checking `xenbus_dev_is_online(dev)`; `xen_blkbk_remove()` ignores `-EBUSY` from `xen_blkif_disconnect()` and drops `xen_blkif_put()` without pinning `be->dev` via `get_device()`)
- `drivers/xen/events/events_base.c` (`xen_irq_info_evtchn_setup()` stores raw `info->u.interdomain = dev` without `get_device(&dev->dev)`, while `__unbind_from_irq()` and `handle_irq_for_port()` dereference `info->u.interdomain` without a guaranteed lifetime pin)
- `drivers/xen/xenbus/xenbus_probe.c` (`xenbus_dev_release()` calls `kfree()` immediately when `kref` drops to `0`)

### Verified kernel patch (`11315`) vs. earlier draft `01`

The verified replacement [`11315-linux-xen-blkback-events-uaf.patch`](../../patches/verified/linux-kernel/11315-linux-xen-blkback-events-uaf.patch) (replacing unbuilt draft [`01-linux-xen-blkback-and-events-uaf.patch`](../../patches/third-pass/01-linux-xen-blkback-and-events-uaf.patch), which lacked the `rebind_evtchn_irq(..., NULL)` reference release) resolves both `rebind_evtchn_irq()` resume handling and `XenbusStateUnknown` teardown, builds cleanly under Kbuild `-Werror`, passes real-source ASan/UBSan (`exit=1 -> 0`), and passed live booted CoW `dom0` `6.18.65-patched` verification in [Trace 34](../../traces/34-live-kernel-11315-blkback-uaf-post-fix.txt) (`W2_POINTER_MATCHES count=0`, `DOM0_DMESG_WARNINGS=0`, normal `qvm-block` attach/detach PASS):
1. In `drivers/xen/events/events_base.c`: acquire `get_device(&dev->dev)` when binding an interdomain event channel in `xen_irq_info_evtchn_setup()` and release `put_device(&dev->dev)` after teardown in `delayed_free_irq()`.
2. In `drivers/block/xen-blkback/xenbus.c`: acquire `get_device(&dev->dev)` for `be->dev` (released at the end of `xen_blkif_free()`) and require `!xenbus_dev_is_online(dev)` before `device_unregister(&dev->dev)` under `XenbusStateUnknown`.

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class C (direct post-free `PC` control not observed on the tested paths and binaries, `PC_CONTROLLED = 0`; `0` post-free access post-fix)
- **What the proof shows:** In plain English: the `dom0` block driver touched two 4-byte counters (`+960` and `+964`) on a freed `xenbus_device` structure, not a function pointer. Disassembly of `events_base.o` and `xen-blkback.ko` (`elf_cfg_check.py`) shows **`0` dynamic indirect calls or jumps** across all 109 functions in `xen-blkback.ko` and in `__unbind_from_irq` / `handle_irq_for_port` (`dev.release` at `+816` runs *before* `kfree()`). Obscure-mechanism checks (`M4b` & `M5` in [Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md)) verify that Linux 6.18 SLUB's hardened freelist pointer sits at `+512` (`[960..967] ∩ [512..519] = ∅`), all 7 embedded callbacks in `xenbus_device` (`work.func` at `+928`, uninitialized on `dom0` backends) sit below `+960`, the `+960` decrement is bounded by the number of queues requested by the frontend (`<= xenblk_max_queues == num_online_cpus()` in `dom0`), and across all `2^32 - 1` non-zero 32-bit increments at `+964` from `0xffffffff`, **`0`** produce a kernel or module `.text` address *(note: Qubes `dom0` is a 64-bit Xen PV guest without hardware `CR4.SMEP`, so lower-half virtual targets fault only when unmapped or NX in the active page tables, while non-canonical targets raise `#GP(0)`)*. Poisoning all 1,024 bytes of the freed slot with `pc_canary_observer` gives `canary_hits = 0, PC_CONTROLLED = 0` pre-fix, and with `11315-linux-xen-blkback-events-uaf.patch` applied (`-DFIX_APPLIED`), `0` post-free writes and `0` UAFs occur (`PC_CONTROLLED = 0`).
- **Proof artifacts & recorded trace:** [`lane-01-11315-blkback.md`](../../verification/pc-control-proofs/proofs/lane-01-11315-blkback.md) (JSON verdict: [`lane-01-11315-blkback.json`](../../verification/pc-control-proofs/verdicts/lane-01-11315-blkback.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Multi-step `kmalloc-1k` slab-reclaim verification:** [`lane-20-chain-blkback-slub-reclaim-dom0.md`](../../verification/pc-control-proofs/proofs/lane-20-chain-blkback-slub-reclaim-dom0.md) ([Trace 47](../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt)) scans DWARF layouts across 12 compiled `.ko` modules and `events_base.o` (`0` of 44 `kmalloc-1k` structs place a function pointer or `refcount_t` at `[960..967]`; the main kernel image `vmlinux` was not scanned, and an object with a plain integer counter at `+960` would change the result), verifies Linux 6.18 `refcount_sub_and_test()` underflow saturation (`0xc0000000`), and models PV-`dom0` non-`SMEP` kthread/process address-space isolation (`PC_CONTROLLED = 0`).
- **Reproduce from a clone of this repository:**
  ```bash
  PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-01-11315-blkback/tests/run_test.py
  ```

