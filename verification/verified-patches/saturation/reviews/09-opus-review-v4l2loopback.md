# Review: `v4l2loopback-security-hardening.gemini-wip-1558.patch`

Reviewer: anthropic/claude-opus-5-5 (skeptical kernel-maintainer review), 2026-12-04.
Patch SHA-256: `68b1c62d0c3ba52bcd2c42bc79065c9ad1ccf7b93e8cf10697856ca2fc072f94` (matches `patches/SHA256SUMS.txt`).
All work: `/srv/qubes-lab/runs/saturation-20261204/verify-opus-v4l2/review/` (sources, build logs, hunk matrix).

## Bottom line (plain English)

- Qubes R4.3 ships **v4l2loopback 0.15.3** with both the `stable-6.18` kernel (6.18.65) and the `main` / kernel-latest branch (7.3.6). It is **not** 0.13.2. The older `stable-6.12` branch ships **0.13.1** (also not 0.13.2).
- The patch applies cleanly to exactly that 0.15.3 source and builds with **zero warnings** under `-Werror` and `W=1 -Werror` against the Qubes `stable-6.18` kernel config.
- About a third of the patch **is already fixed upstream** in v0.15.4 (June 2026) or upstream `main`. Qubes should get those by **bumping the submodule to v0.15.4** (or backporting the upstream commits), not by carrying a private rewrite.
- The rest is new hardening. Most of it is correct. Two parts are real memory-safety fixes that upstream does not have yet: clamping `bytesused`, and clamping `count` under the lock in `write()`. One part is **incomplete**: the open-vs-remove race fix leaves a close-vs-remove race (fix diff below).
- Demonstrated in a throwaway KASAN test guest (not on Qubes), pre-fix vs post-fix:
  - Shipped 0.15.3, v0.15.4 and upstream main all hit a kernel usercopy BUG when a writer queues an oversized `bytesused` and a reader calls `read()`. The patch stops it.
  - Shipped 0.15.3 accepts an out-of-bounds buffer index (UBSAN + KASAN reports). The patch and v0.15.4 both stop it.
- Normal `v4l2sink` streaming and all 14 VMA/fork/munmap/close checks behave the same before and after the patch, with no sanitizer or lockdep reports.
- The patch does **not** change VMA reference counting: `mmap()` +1, `vm_open` +1, `vm_close` -1. This is the same as v0.15.3 and identical to upstream v0.15.4.
- Every bug here needs local access to `/dev/videoN` inside one VM, and some need root access to `/dev/v4l2loopback`. In Qubes, the VM user already has root, so **none of this is a cross-VM (QSB) issue**. It belongs in "outside threat model, worth fixing".

## 1. Which v4l2loopback does Qubes R4.3 ship?

Source: `/srv/qubes-lab/repos/qubes-linux-kernel` (`git ls-tree <branch> v4l2loopback`). Branch tips match GitHub:
`main`=`3510738`, `stable-6.18`=`c809a72` (checked with `git ls-remote`).

| qubes-linux-kernel branch | kernel | v4l2loopback submodule commit | tag |
|---|---|---|---|
| `main` (kernel-latest) | 7.3.6 | `a7e4a4dea361` | **v0.15.3** |
| `stable-6.18` | 6.18.65 | `a7e4a4dea361` | **v0.15.3** |
| `stable-6.12` | 6.12.119 | `4f99388d491c` | v0.13.1 |
| `stable-6.6`, `stable-6.1`, `stable-5.15` | — | `1ecf810f0d68` | v0.12.7 |

- `a7e4a4de` = upstream "Release v0.15.3" (2025-11-24). It was pinned by Qubes commit `a860bcf` "Update to kernel 6.18.1" (2025-12-22).
- No branch pins 0.13.2.
- The patch header `index 22e2707..5368879` matches: `git rev-parse v0.15.3:v4l2loopback.c` = `22e2707…`. Applying the patch to v0.15.3 gives blob `5368879…`, exactly as the header says.
- Upstream (`github.com/v4l2loopback/v4l2loopback`, checked with `git ls-remote`): latest release **v0.15.4** (`ccc8292`); `main` = `1023148` (2026-12-03).
- Not verified here: which packages are installed in the live Qubes 4.3.2 lab VM. This subagent was not allowed to use the dom0 transport. Live package freshness is **unverified**.

## 2. Kbuild / `-Werror`

Built against Linux 6.18.65 configured with the exact Qubes `stable-6.18` config (`kbuild/obj-qubes-6.18.65`, gcc 13.3.0). Logs are in `review/logs/build/`.
I checked the compiler command lines: `-Werror` really was passed, and the `W=1` build really added `-Wmissing-format-attribute -Wmissing-include-dirs -Wunused-const-variable`.

| tree | `KCFLAGS=-Werror` | `W=1 KCFLAGS=-Werror` | KASAN guest kernel `-Werror` |
|---|---|---|---|
| v0.15.3 (shipped) | PASS, 0 warnings | PASS, 0 warnings | PASS |
| v0.15.3 + patch | **PASS, 0 warnings** | **PASS, 0 warnings** | PASS |
| v0.15.4 | PASS, 0 warnings | PASS, 0 warnings | PASS |
| upstream main `1023148` | PASS, 0 warnings | PASS, 0 warnings | PASS |

Not done: a build against the 7.3.6 `main` kernel (no 7.3.6 tree in this run dir), and a `sparse` (`C=1`) pass (`sparse` is not installed on the host).
The patch adds no new kernel APIs beyond `strscpy`, `div_u64`, `clamp_val`, `atomic_read`, `mutex_lock_killable` and `video_set_drvdata`. All of these have existed for years.

## 3. Hunk-by-hunk verdicts (39 hunks, against shipped v0.15.3)

How it was checked:
1. Each hunk was split out (`review/out/hunks/hunk-NN.patch`) and dry-run forward/reverse against v0.15.3, v0.15.4 and main (`review/logs/hunk-matrix.tsv`). "Reverse applies" means the change is already upstream.
2. A full semantic diff of patched-0.15.3 against upstream main was read line by line.
3. Each original code path was read in context.

"Upstream" below means github.com/v4l2loopback/v4l2loopback.

| Hunks | Change | Bug in shipped 0.15.3? | Upstream | Verdict |
|---|---|---|---|---|
| 11, 12, 13 | Clamp `req_count` before the timeout-buffer shortcut in `REQBUFS` | **Yes.** A timeout-buffer opener can set `opener->buffer_count` to any u32. `QBUF` then reads `dev->buffers[index]` out of bounds (syzkaller KASAN slab-out-of-bounds) | v0.15.4, `3c7ad2d` (hunks byte-identical) | **ALREADY FIXED UPSTREAM** |
| 31 (max_buffers part) | Clamp `CTL_ADD` `max_buffers` to `MAX_BUFFERS` (32) | **Yes**, root-only. `max_buffers > 32` makes `v4l2_loopback_add()` run `INIT_LIST_HEAD` past `dev->buffers[32]` (heap overflow at device creation) | v0.15.4, `2d85b8b` (upper bound) | **ALREADY FIXED UPSTREAM**. The extra lower clamp to `>= 1` is new: PASS |
| 14 | `buffer_written()` under `image_mutex` | Yes (race with buffer re-allocation) | v0.15.4, `94d18a5` (identical except one blank line) | **ALREADY FIXED UPSTREAM** |
| 16, 17 | `get_capture_buffer()` takes `image_mutex` and checks `!image` / `used_buffer_count == 0` | Yes (timeout `memcpy` into a freed `dev->image`; `% 0` if `used_buffer_count == 0`) | v0.15.4, `94d18a5` | **ALREADY FIXED UPSTREAM** (core). The patch's extras are all PASS: `-ERESTARTSYS` on signal (see note A); `memcpy` under the mutex; index check restored; timeout-image NULL/size guard (defensive, no reachable path found) |
| 23, 24 / 25, 26 | `read()`/`write()` take `image_mutex` and pin the buffer with `get_buffer()` | Yes (`syzkaller`: usercopy into a vfree'd image) | v0.15.4, `94d18a5` | **ALREADY FIXED UPSTREAM** (core). Patch extras: see the `write()` and `bytesused` rows |
| 07 (decls), 09, 10 (get/put), 18, 20, 27, 28 | Rename `any_buffers_mapped` to `any_mapped_buffer`; add `get_buffer()`/`put_buffer()`; `vm_open`/`vm_close`/`mmap` use them | No bug by itself (refactor) | v0.15.4, `3914d19` (identical; hunk 20 differs by one blank line) | **ALREADY FIXED UPSTREAM** |
| 03 | `V4L2LOOPBACK_FRAME_INTERVAL_MAX` from `__UINT32_MAX__` to `__INT32_MAX__` | Functional only (GStreamer uses signed fractions) | main `ca27f99` + `ad2abe8` (2026-11-22, not yet released) | **ALREADY FIXED UPSTREAM** (main only) |
| 29 | `vmalloc` to `vzalloc` for frame buffers | Not reachable on stock Qubes: `CONFIG_INIT_ON_ALLOC_DEFAULT_ON=y` already zeroes these pages | main `d4af902` (2026-12-01, not yet released) | **ALREADY FIXED UPSTREAM** (main only) |
| 15 | `QBUF(OUTPUT)`: `bytesused = min(bytesused, length)` when the format has no fixed size | **Yes**, and still present in v0.15.4 and main. For compressed formats (MJPEG, H264…), and for the default format until the first `S_FMT` (see row 32), user `bytesused` is stored unclamped. `read()` then copies that many bytes past the frame buffer: an out-of-bounds vmalloc read. **Demonstrated** in the test guest: `usercopy: Kernel memory exposure attempt` and `kernel BUG at mm/usercopy.c:102` (section 6a). With Qubes' `PANIC_ON_OOPS=y` this would panic the VM (not run on Qubes). `DQBUF` also reports `bytesused > length` to the consumer | not upstream | **PASS** (real fix) |
| 32 | Initialise `pix_format_has_valid_sizeimage` in `v4l2_loopback_add()` | Yes: the flag stays `false` for the default format, so row 15's clamp to `sizeimage` is skipped until the first `S_FMT` | not upstream | **PASS** |
| 26 (count clamp moved) | `write()`: clamp `count` to `buffer_size` **under** `image_mutex` | **Yes, also in v0.15.4 and main.** Upstream clamps against the old `buffer_size` before taking the mutex. A second thread on the same fd can run `REQBUFS(0)`, `S_FMT(smaller)`, `REQBUFS(n)` in between, so `copy_from_user()` writes past the new, smaller buffer (vmalloc OOB write) | not upstream | **PASS** (real fix; found by review, not run as a PoC) |
| 24 (count clamp) | `read()`: also clamp `count` to `buffer_size` | Second line of defence for row 15 | not upstream | **PASS** |
| 10 (use_count), 30 | `any_mapped_buffer()` and `allocate_timeout_buffer()` also treat `use_count > 0` as busy | Yes, narrow race: `buffer.flags` is updated with plain read-modify-write from several unlocked paths (`set_queued`/`set_done`/`unset_flags`), so the MAPPED bit can be lost while a buffer is still pinned. v0.15.4 decides "busy" from that bit alone | not upstream | **PASS** (stronger than upstream) |
| 19 | `mmap()` of the timeout buffer: reject if `!timeout_image` or `size > timeout_buffer_size` | No reachable path found: the timeout image is allocated at the current `buffer_size` before the TIMEOUT token can be held, and `buffer_size` cannot change while any token is held | not upstream | **PASS** (defensive) |
| 21, 22, 07 (NULL-safe lookups), 33, 35 | Serialise `open()` against `CTL_REMOVE` with `v4l2loopback_ctl_mutex`; NULL-safe drvdata lookups; `remove()` clears drvdata and IDR first and frees private data last | Yes, root-only. v0.15.3 `remove()` kfree()s drvdata **before** `video_unregister_device()`, so a racing `open()` reads freed memory and can attach to a device that is about to be freed. `/dev/v4l2loopback` has no `.mode`, so it is 0600 root by default | not upstream | **PASS but INCOMPLETE**: `close()` can still race `CTL_REMOVE`. See fix diff in section 5 |
| 02, 31 (width/height), 39 | New hard cap 16384 for `max_width`/`max_height` (`CTL_ADD` and module params) | Root-only configuration. Default limit 8192 cannot overflow u32 size math | not upstream | **PASS** (optional hardening). Behaviour change: root-created devices with limits > 16384 are now silently clamped |
| 04, 05 | `pix_format_set_size()` in u64 and `-EINVAL` on overflow | Not reachable with default limits (8192²×32 bits = 2^31). `allocate_buffers()` already rejects a `PAGE_ALIGN` wrap (`buffer_size < sizeimage`) | not upstream | **PASS** (defence in depth; the new checks are dead code under the 16384 cap; `sizeimage == 0` is impossible because every format has `depth >= 4`) |
| 06, 01 | `set_timeperframe()` u64 comparisons and `div_u64()` | No divide-by-zero is reachable: a zero denominator is already rewritten to 1. On x86_64 only the clamping of extreme fractions was wrong (u32 wrap) | not upstream | **PASS** (correctness only) |
| 38 | Module param `max_buffers <= 0` falls back to default | Root-only (`modprobe` parameter) | not upstream | **PASS** |
| 34, 36 | `CTL_ADD`/`CTL_QUERY` return `-EFAULT` when `copy_from_user()` fails | Correctness only: `copy_from_user()` returns bytes-not-copied (never `< 0`) and zero-fills, so no uninitialised data was used | not upstream | **PASS** |
| 08 | `snprintf(desc, fmt->name)` to `strscpy()` | No bug: names are constant table strings with no `%` | not upstream | **PASS** (hygiene) |
| 37 | `CTL_QUERY` sets `conf.unused = 0` | No leak: `conf` was copied from the caller | not upstream | **PASS** (unneeded; changes what QUERY echoes back) |

Note A: after `-ERESTARTSYS`, a signal during a blocking `read()`/`DQBUF` now restarts or returns `EINTR` instead of silently returning a stale frame. This matches normal V4L2 behaviour. GStreamer `v4l2src` polls before `DQBUF`, so it is unaffected.

## 4. VMA reference counting (`vm_ops->open` / `->close`) across fork, munmap and close

Code facts (v0.15.3, patched, v0.15.4 and main are equivalent here):

- `mmap()` inserts the vmalloc pages with `vm_insert_page()` (each insert takes a page reference). It sets `vma->vm_private_data = buffer` and does **+1** (`vm_open(vma)` in 0.15.3, `get_buffer(buffer)` in the patch and upstream). Same body, same effect.
- The kernel calls `->open` (**+1**) for every new VMA copy: `fork()` (`dup_mmap`), VMA split (partial `munmap`/`mprotect`), `mremap` move and `MREMAP_DONTUNMAP`. It calls `->close` (**-1**) for every VMA that goes away. The count stays balanced.
- `close(fd)` while a mapping is alive does not reach the driver: each VMA holds a reference to the `struct file`, so `v4l2_loopback_close()` runs only after the last mapping is gone. `open_count` therefore stays above 0 and `CTL_REMOVE` returns `-EBUSY` (tested: R10 below).
- `vfree()` of a buffer that is still mapped does not free the pages, because `vm_insert_page()` holds page references. Mapped pages are never a kernel use-after-free. The dangerous accesses are kernel-side copies through `dev->image` (`read`/`write`/timeout `memcpy`), and those are what `get_buffer()`/`image_mutex` protect.
- The patch adds `get_buffer()`/`put_buffer()` around `read()`/`write()` copies. This also sets `V4L2_BUF_FLAG_MAPPED` briefly while a copy runs (same as upstream v0.15.4). It is balanced on every return path, including the `-EFAULT` paths.

Pre-existing issue in **all** versions, not changed by the patch: `init_buffers()` runs `dev->timeout_buffer = dev->buffers[0]`. This struct copy overwrites `timeout_buffer.use_count` and its `MAPPED` flag even while a timeout-image VMA is alive, so the timeout buffer's count can drift (test R12). It is a correctness problem only, because the pages stay referenced by the VMA. A follow-up upstream fix should copy only the `struct v4l2_buffer` part (`dev->timeout_buffer.buffer = dev->buffers[0].buffer`).

## 5. Fix diff for the incomplete part (close vs. `CTL_REMOVE`)

The patch makes `open()` take `v4l2loopback_ctl_mutex`, so `CTL_REMOVE` (which checks `open_count == 0` under the same mutex) cannot free a device that is being opened.

`close()` is still unprotected. It decrements `open_count` to 0 and **then** keeps using `dev`: `timer_delete_sync(&dev->…_timer)`, `image_mutex`, `free_buffers(dev)`, and `v4l2_fh_exit()` (which reaches `dev->ctrl_handler` through control events). A `CTL_REMOVE` that runs in that window frees `dev` under it (use-after-free).

Like the open race, this needs root (`/dev/v4l2loopback` is 0600). The minimal fix serialises `close()` the same way `open()` now is. Lock order stays `ctl_mutex` then `image_mutex`, the same as `CTL_REMOVE`.

File: `review/out/followup-close-vs-remove.patch` (apply on top of the reviewed patch):

```diff
--- a/v4l2loopback.c
+++ b/v4l2loopback.c
@@ -2410,10 +2410,15 @@
 
 static int v4l2_loopback_close(struct file *file)
 {
-	struct v4l2_loopback_device *dev = v4l2loopback_getdevice(file);
+	struct v4l2_loopback_device *dev;
 	struct v4l2_loopback_opener *opener =
 		v4l2l_f_to_opener(file, file->private_data);
 	int result = 0;
+
+	/* CTL_REMOVE frees dev once open_count is 0, but dev is still used
+	 * below after the decrement: serialise with it like open() does */
+	mutex_lock(&v4l2loopback_ctl_mutex);
+	dev = v4l2loopback_getdevice(file);
 	dprintk("close() -> dev@%p with image@%p\n", dev,
 		dev ? dev->image : NULL);
 
@@ -2454,6 +2459,7 @@
 
 	v4l2_fh_del(&opener->fh, file);
 	v4l2_fh_exit(&opener->fh);
+	mutex_unlock(&v4l2loopback_ctl_mutex);
 
 	kfree(opener);
 	return 0;
```

Build check: `W=1 KCFLAGS=-Werror` passes with 0 warnings against both the Qubes `stable-6.18` config and the KASAN guest config (`review/logs/build/*-closefix.log`).

## 6. Runtime tests (throwaway QEMU/KVM guest, not a Qubes VM)

What this is, so the evidence tier is clear:

- Every test ran in a throwaway QEMU guest (2 vCPU, 1.5 GiB, no network) on the AWS host.
- The guest kernel is the same Linux 6.18.65 source, but built with KASAN, UBSAN, lockdep, `DEBUG_LIST` and `HARDENED_USERCOPY` (`kbuild/obj-kasan-6.18.65`). It is **not** the Qubes kernel config, and nothing ran inside the Qubes 4.3.2 lab.
- Each module variant was loaded in its own fresh boot.
- These are **source-bound pre-fix/post-fix sanitizer tests**, not live Qubes reproductions.

Files:
- Test programs: `review/guest/poc.c`, `review/guest/cap.c`, and the existing harness `tests/v4l2l-test.c`.
- Boot logs: `review/guest/logs/*.log`.
- Short excerpts: `review/logs/trace-excerpts.txt`.

### 6a. Bug demonstrations (pre-fix vs post-fix)

Each test is one unprivileged-style sequence on `/dev/video0` (the guest runs as root, but no root-only interface is used).

| Test | Shipped v0.15.3 | v0.15.3 + patch | v0.15.4 | upstream main | patch + close fix |
|---|---|---|---|---|---|
| `bytes-default`: `REQBUFS(2)` with no `S_FMT`, `QBUF(bytesused=64 MiB)` on a 1.2 MB buffer, then `read(64 MiB)` from a second fd | **usercopy BUG + Oops**, reader killed | PASS: read returns 1228800, no kernel report | **usercopy BUG + Oops** | **usercopy BUG + Oops** | PASS |
| `bytes-mjpeg`: same after `S_FMT(MJPEG 640x480)` | **usercopy BUG + Oops** | PASS | **usercopy BUG + Oops** | **usercopy BUG + Oops** | PASS |
| `reqbufs`: timeout-image opener `REQBUFS(65536)`, then `QBUF(index=5000)` | count **65536** accepted, `QBUF` returns 0, **UBSAN array-index-out-of-bounds** (`index 5000 … 'v4l2l_buffer [32]'`) + **KASAN** read in `vidioc_qbuf` | PASS: count clamped to 2, `QBUF` = `-EINVAL`, no report | PASS | PASS | PASS |

Shipped v0.15.3 trace (verbatim):

```
writer: default-format REQBUFS=2 buffer.length=1228800 QBUF(bytesused=67108864) -> 0
usercopy: Kernel memory exposure attempt detected from vmalloc (offset 0, size 67108864)!
kernel BUG at mm/usercopy.c:102!
Oops: invalid opcode: 0000 [#1] SMP KASAN NOPTI
 __check_object_size+0x32b/0x650
 v4l2_loopback_read+0x1d7/0x2e0 [v4l2loopback]

UBSAN: array-index-out-of-bounds in v4l2loopback.c:1841:22
index 5000 is out of range for type 'v4l2l_buffer [32]'
 vidioc_qbuf+0x15d6/0x1a2f [v4l2loopback]
BUG: KASAN: slab-use-after-free in vidioc_qbuf+0x13f4/0x1a2f [v4l2loopback]
timeout opener: REQBUFS(1)=0 count=2  REQBUFS(65536)=0 count=65536  QBUF(index=5000) -> 0
```

Same sequence with the patch (verbatim):

```
writer: default-format REQBUFS=2 buffer.length=1228800 QBUF(bytesused=67108864) -> 0
reader: read(67108864) -> 1228800 (ok); buffer.length=1228800
timeout opener: REQBUFS(1)=0 count=2  REQBUFS(65536)=0 count=2  QBUF(index=5000) -> -22
kernel: usercopy-BUG=0 KASAN=0 UBSAN=0 Oops=0
```

What this means for a Qubes user:
- Qubes kernels have `CONFIG_HARDENED_USERCOPY=y` and `CONFIG_PANIC_ON_OOPS=y`. So the `bytesused` bug would turn into a **kernel panic of that VM**. This was not run on a Qubes VM.
- It needs a process inside the same VM that can open `/dev/videoN` as both writer and reader. A Qubes VM user is already root in that VM, so this is a local denial of service, not a cross-VM issue.
- The `KASAN` "slab-use-after-free" label on the `reqbufs` test only means the stray index happened to land on a freed object. The bug is the out-of-bounds index; upstream fixed it in v0.15.4.

### 6b. Regression: VMA reference counting, fork, munmap, close (`tests/v4l2l-test`)

The same 14 checks ran on shipped v0.15.3, patched, and patched + close fix (each in a fresh boot):
- V4L2-02 (close while mapped), R1/R2 fork, R3/R4 `mremap` move/`DONTUNMAP`, R5 split by `munmap`/`mprotect`, R6 shrink/grow, R7 exit with live maps, R8 multi-map plus consumer, R9 `MADV_DONTFORK`.
- R10 `CTL_REMOVE` while mapped (must return `EBUSY` until the last `munmap`).
- R11 4 s race stress (fork/`mremap` producers plus `keep_format`/`read()` togglers).
- R12 timeout-image VMA, V4L2-03 extreme `S_PARM` fractions.

Result: **PASS 14/14 on all three** (`SUMMARY failures=0`). The kernel log shows **0** KASAN, UBSAN, Oops, WARNING or lockdep reports. The new `image_mutex` and `ctl_mutex` acquisitions raised no lockdep report.

### 6c. Regression: normal GStreamer `v4l2sink` streaming

Producer: `gst-launch-1.0 videotestsrc is-live=true pattern=ball ! video/x-raw,format=I420,width=640,height=480,framerate=30/1 ! v4l2sink device=/dev/video0` (GStreamer 1.24.2, module loaded with `max_buffers=8`).
Consumer: `review/guest/cap.c`, 90 frames, either mmap + `DQBUF` or `read()`. It checks that every frame is exactly 460800 bytes and that the content changes.

| `v4l2sink` io-mode / consumer | v0.15.3 | v0.15.3 + patch | patch + close fix | v0.15.4 |
|---|---|---|---|---|
| mmap (default) / mmap | PASS 90/90 | PASS 90/90 | PASS 90/90 | PASS 90/90 |
| mmap (default) / `read()` | PASS 90/90 | PASS 90/90 | PASS 90/90 | PASS 90/90 |
| `rw` / either | fails (`EBUSY`) | same | same | same |

No regression: the patched module behaves exactly like the shipped and upstream ones. The `rw`-mode failure, and GStreamer's own `v4l2src` failing with the default `max_buffers=2`, happen identically on unpatched v0.15.3, so they are older behaviour, not caused by the patch.

### 6d. Not tested (stated plainly)

- The close-vs-`CTL_REMOVE` race (section 5) and the `write()` count TOCTOU (section 3) were found by code review. No PoC was run for them.
- The close fix is only build-tested and regression-tested (6a–6c all clean with it).
- Nothing was run on the live Qubes 4.3.2 lab, and installed package versions there are unverified.
- No build against the 7.3.6 `main` kernel.
- No independent adversarial re-review (Fable/Gemini) was done by this subagent.

## 7. Recommendation

1. Upgrade the Qubes `v4l2loopback` submodule from v0.15.3 to **v0.15.4** on both `stable-6.18` and `main`. That brings in the upstream fixes for the `req_count` out-of-bounds index, the `CTL_ADD` `max_buffers` overflow, and the read/write/timeout locking. The `vzalloc` and `FRAME_INTERVAL_MAX` changes are in upstream `main` only; take them with the next upstream release.
2. Do not carry this patch as a whole. Send the parts that are new and correct to upstream as small separate patches, most important first:
   1. `QBUF` `bytesused` clamp + `read()` count clamp + initialise `pix_format_has_valid_sizeimage` in `add()` (hunks 15, 24, 32). These were **demonstrated** pre-fix (usercopy BUG) and post-fix (clean) above, and are still unfixed in v0.15.4 and main.
   2. `write()`: clamp `count` under `image_mutex` (hunk 26). Found by review: TOCTOU against `buffer_size`.
   3. `any_mapped_buffer()` / `allocate_timeout_buffer()` also check `use_count` (hunks 10, 30).
   4. `open()` vs `CTL_REMOVE` serialisation (hunks 07, 21, 22, 33), **together with** the close fix in section 5.
   5. Optional cleanups: `copy_from_user` `-EFAULT`, `strscpy`, u64 size and frame-interval math, 16384 size cap, module-param checks.
3. Threat model: put these under `advisories/02-outside-threat-model-worth-fixing/`, not QSB. Every trigger needs code running inside the same VM with access to `/dev/videoN` (or root for `/dev/v4l2loopback`), and in Qubes that user is already root in that VM. No cross-VM path was found. The Qubes Video Companion receiver writes fixed-size raw I420 frames, so a remote video source cannot set `bytesused`.

## 8. Reproduce

```sh
W=/srv/qubes-lab/runs/saturation-20261204/verify-opus-v4l2/review
bash $W/build.sh                      # all variants, -Werror and W=1 -Werror
cd $W/guest && bash boot.sh v0.15.3:poc v0.15.3-patched:poc v0.15.4:poc
grep -E "^POC|usercopy|UBSAN:|BUG: KASAN" logs/poc-*.log
V4L2P=max_buffers=8 bash boot.sh v0.15.3-patched:gst && grep -E "^CAPTURE" logs/gst-v0.15.3-patched.log
```
