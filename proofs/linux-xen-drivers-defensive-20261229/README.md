# Four defensive fixes for Linux `drivers/xen/` device drivers

Four bugs in the Linux Xen drivers let a local process free kernel objects that another user still holds. Each has a small patch here. The process needs access to the evtchn, gntalloc or gntdev device. The bugs are present in Linux 6.18.71 and in current mainline. None of them is a security bulletin candidate on a default Qubes OS 4.3.2 install. The patches are held for a human to review before they go to the Xen and Linux lists.

## Why this is not a Qubes OS security issue

The attacker would have to be a local process that already runs in the qube or in dom0 that owns the device. That crosses no boundary between qubes.

| Device | Who can open it on Qubes OS 4.3.2 | What the bug needs |
| --- | --- | --- |
| `/dev/xen/evtchn` | `root` and group `qubes` | Patch 1 matters beyond that only for a program that restricts itself with `IOCTL_EVTCHN_RESTRICT_DOMID`. No Qubes OS component does that, because Qubes OS runs device models in Linux stubdomains. |
| `/dev/xen/gntalloc` | `root` and group `qubes` | A process that allocates grants one at a time and maps several. The libxengnttab helpers do not do that. |
| `/dev/xen/gntdev` | `root` and group `qubes` | A process that splits a mapping, or exports a dma-buf. Qubes OS maps and unmaps whole ranges, and a PV dom0 rejects dma-buf export. |

Upstream, patch 1 does break the sandbox that `dm_restrict` device models rely on, and patches 2 to 4 are kernel memory bugs. That is why they are worth sending to the Linux and Xen lists.

## The patches

| Patch | Files | What breaks | Change |
| --- | --- | --- | --- |
| [0001](0001-xen-evtchn-enforce-restrict_domid-and-irq-ownership-in-bind_static.patch) | `evtchn.c`, `events/events_base.c` | `IOCTL_EVTCHN_BIND_STATIC` ignores the domain restriction, can bind a port a kernel driver owns, and the failed bind then frees that driver's IRQ. A shared IRQ also has its reference count reset to 1. | Return `-EACCES` for a restricted descriptor. Return `-EBUSY` when the IRQ is not a shared event channel IRQ with a reference count, or when that count is already `SHRT_MAX`. Set the count only on an IRQ that has none, and do it under `irq_mapping_update_lock`. |
| [0002](0002-xen-gntalloc-track-vma-grefs-explicitly-and-fix-add_grefs-undo.patch) | `gntalloc.c` | `munmap` walks the global gref list and can free grefs of another file. A failed `mmap` leaks its data, a failed allocation leaves `gref_size` one too low, and a page leaks when the grant fails. | Store the grefs of a mapping in its private data. Take the use counts after all pages are inserted. Count the queued grefs in the undo path and free the page. |
| [0003](0003-xen-gntdev-allocate-per-range-unmap_data-in-unmap_grant_pages.patch) | `gntdev.c`, `gntdev-common.h` | One embedded work item serves every unmap range, and `INIT_DELAYED_WORK()` runs on it while it can still be armed. | One work item per page of the map, allocated with the map, indexed by the first page of the range. |
| [0004](0004-xen-gntdev-dmabuf-prevent-premature-ioctl-unmap-of-exported-map.patch) | `gntdev-dmabuf.c` | `IOCTL_GNTDEV_UNMAP_GRANT_REF` frees the map of an exported dma-buf, and the dma-buf release uses and frees it again. | Keep the map off the per-file map list. The dma-buf holds the only reference. |

The patches have no `Signed-off-by:` line. A human who reviews them adds their own. `trees.json` records the base commit and the tree of each patch. I could not add `Fixes:` tags because the checkout has no history for these files.

## What was checked

<details><summary><strong>Testing and verification</strong></summary>

**Style.** `scripts/checkpatch.pl --no-tree --strict` reports only the missing `Signed-off-by:` on each patch.

**Review.** The caller check for patch 1 found that xenbus binds the xenstore port again, without sharing, after `free_irq()`. A first draft that refused every non-shared rebind would have broken that, so the final patch refuses only a non-shared bind of an IRQ that already has a reference count.

**Second review.** A review by a model of another family found two defects in the first version of patch 1. `refcnt` is a 16-bit `short`, and a shared bind at `SHRT_MAX` wrapped it to a negative value, so the next unbind freed an IRQ that other descriptors still used. `evtchn_get()` already refuses that case, and the bind path now does too. The same review noted that `evtchn_make_refcounted()` read and set `refcnt` without `irq_mapping_update_lock`. Its only caller, `evtchn_bind_to_user()`, holds just the per-file `bind_mutex`, so taking the lock there cannot deadlock. Patches 2 to 4 passed that review unchanged.

**Kernel objects.** All four patches were built one after the other, against the Linux 6.18.71 `drivers/xen/` sources, with the kernel headers and `.config` of the Qubes OS 4.3.2 kernel (6.18.51) and gcc 14.3.1, the compiler named in that `.config`. The build covers `xen-evtchn.ko`, `xen-gntalloc.ko`, `xen-gntdev.ko` (with `gntdev-dmabuf.o`) and `events/events_base.o`, at the default warning level and with `W=1`. Every build has 0 warnings and 0 errors, the original sources included. See [`kernel-compile.log`](kernel-compile.log).

**Regression model.** [`test_linux_xen_fixes.c`](test_linux_xen_fixes.c) copies the old and the new statements of each change and models only the services around them (IRQ table, grant table, delayed work, dma-buf core). It builds with `gcc -Wall -Wextra -Werror -fsanitize=address,undefined`. `refcnt` has the kernel's 16-bit type, and one scenario holds the lock count of `irq_mapping_update_lock`. Each of the 19 scenarios runs against the old and the new logic. For the old code, 14 scenarios reproduce the defect, and 5 are normal-use regression cases that pass on both. They include the xenstore port rebind that xenbus relies on. In 8 of the 14, the old code turns into an AddressSanitizer or LeakSanitizer report when the model touches the freed object. The new code passes everything and produces no sanitizer report. See [`test_linux_xen_fixes.log`](test_linux_xen_fixes.log).

**Not done.** No patched kernel was booted, and no ioctl ran on a live Xen guest, because these paths are local `/dev/xen/*` interfaces that no Qubes OS component drives in the failing way. The model shows the logic of the fix, not the kernel code. The headers are 6.18.51 and the sources 6.18.71 (`include/xen/*.h` compared equal). The mail is held for a human reporter and was not sent.

</details>

<details><summary>Decisive lines</summary>

```
evtchn-b BIND_STATIC on a kernel-owned port
    pre-fix : FAIL (defect reproduced): the kernel driver's IRQ was freed by BIND_STATIC
    post-fix: PASS
gntalloc-a munmap walks the global gref list
    pre-fix : FAIL (defect reproduced): close freed a gref that is still in use
    post-fix: PASS
evtchn-h shared bind at refcnt SHRT_MAX wraps refcnt
    pre-fix : FAIL (defect reproduced): shared bind at refcnt SHRT_MAX did not fail with -EBUSY
    post-fix: PASS
evtchn-i evtchn_make_refcounted() holds irq_mapping_update_lock
    pre-fix : FAIL (defect reproduced): evtchn_make_refcounted() used refcnt without irq_mapping_update_lock
    post-fix: PASS
dmabuf-a pre-fix : exit 1, ERROR: AddressSanitizer: heap-use-after-free
dmabuf-a post-fix: exit 0, no sanitizer report
PASS: 0 unexpected result(s)
```

</details>

<details><summary>Models used</summary>

| Step | Model |
| --- | --- |
| Patches, model, build checks, this page | `claude-sonnet-5-6` |
| Patch style review, and the check that the mm core does not call `close` after a failed `mmap` | `gpt-6.3-astra` |
| Caller, lifetime and ownership review of all four patches | `claude-sonnet-5-6` (the second model declined this part) |
| Cross-family review of all four patches. It found the `SHRT_MAX` wrap and the missing lock in patch 1 | `gemini-4-carbon` |
| Fixes for those two findings, the rebuilt objects and the updated model | `claude-sonnet-5-6` |

</details>

Files: [`held-linux-xen-mail.txt`](held-linux-xen-mail.txt) is the held mail to the Xen and Linux lists, [`style-check-r2.log`](style-check-r2.log) holds the text checks.

Written with AI assistance: the AI wrote the patches and this page, `gemini-4-carbon` reviewed the patches, and a human reviews them before anything is sent.
