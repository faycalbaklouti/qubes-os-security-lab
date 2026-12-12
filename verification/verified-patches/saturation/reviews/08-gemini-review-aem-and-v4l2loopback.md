# Hostile Opposite-Family Review (`qubes-antievilmaid`) & Out-of-Tree Kernel Module Audit (`v4l2loopback`)

> **Note (12 December 2026):** upstream `v4l2loopback` moved on GitHub from `umlaeute/v4l2loopback` to [`v4l2loopback/v4l2loopback`](https://github.com/v4l2loopback/v4l2loopback); the old name redirects. The review text below keeps the name it used on 4 December.

- **Reviewer:** `gemini/gemini-4-carbon`
- **Date:** 2026-12-04
- **Workspace:** `/srv/qubes-lab/runs/saturation-20261204/verify-gemini-aem-v4l2/` (`/srv/qubes-lab/tracker/` and `/srv/qubes-lab/repos/` untouched)
- **Scope:**
  1. **Hostile security & regression review of `lane-s5a` `qubes-antievilmaid`** (`c085d776`, v4.2.1 — intentionally excluded from `verify-opus-s5a` for dedicated opposite-family review here).
  2. **Source-level security audit & sanitizer/Kbuild verification of `v4l2loopback`** (`a7e4a4d`, v0.15.3 — shipped in Qubes OS 4.3 `kernel-modules-6.18.65-1.qubes.fc41` via `qubes-linux-kernel` `stable-6.18` and noted as unaudited in Lanes S3/S3b), cross-checked against current upstream `umlaeute/v4l2loopback` `main` (`1023148`).

---

## Executive Summary & Threat-Model Placement

| Target | Base Commit | Verdict | Threat-Model Placement | Deliverable Patch |
|---|---|---|---|---|
| **`qubes-antievilmaid`** (`lane-s5a` item #4) | `c085d776` (`v4.2.1`) | **REGRESSION / INCOMPLETE FIX in `lane-s5a` v1** *(4 bypasses/regressions caught & fixed)* | **Non-QSB (`02-outside-threat-model-worth-fixing/`, MEDIUM)** — opt-in physical evil-maid package requiring physical access to unencrypted boot/USB media. | `patches/qubes-antievilmaid.patch` |
| **`v4l2loopback`** (`qubes-linux-kernel` submodule) | `a7e4a4d` (`v0.15.3`) vs upstream `1023148` | **9 KERNEL DEFECTS VERIFIED & FIXED** *(4 fixed upstream post-`v0.15.3`; **5 unfixed on upstream `main` `1023148`**, including ASan OOB read & ASan UAF)* | **Non-QSB (`02-outside-threat-model-worth-fixing/`, MEDIUM intra-VM / upstream kernel hardening)** — intra-VM V4L2 loopback driver reachable by local processes inside a VM with `/dev/videoN` or `/dev/v4l2loopback` access; does not cross a Qubes VM boundary unassisted. | `patches/v4l2loopback.patch` |

**Evidence boundary:**
- `qubes-antievilmaid`: Deterministic behavioral `pytest` suites (`lane-s5a/tests/test_qubes_antievilmaid.py` + `verify-gemini-aem-v4l2/tests/test_aem_hostile.py`, 9 tests total) and `shellcheck` CI validation.
- `v4l2loopback`: Source-bound userspace harness (`tests/test_v4l2loopback_asan.c`) compiling the verbatim `v4l2loopback.c` translation unit with `-O2 -Wall -Wextra -Werror -Wformat-security -fsanitize=address,undefined` across 9 deterministic subtests, plus real out-of-tree Linux Kbuild `.ko` compilation (`KCFLAGS="-Wall -Wextra -Werror -Wformat-security -fsanitize=bounds-strict -fsanitize=shift"`) against both Qubes Linux `6.18.65` and Linux `7.0.0-1018-aws`. This is a source-bound sanitizer + real-Kbuild verification, not a live Qubes VM kernel trace.

---

## Part 1: Hostile Review & Replacement Patch for `qubes-antievilmaid` (`c085d776`)

All four underlying issues reported by `lane-s5a` (`validatelabel` missing on `unseal`/`seal`, untrusted boot-media symlinks in `unseal`, missing unmount on `seal` failure, and broken glob quoting in `assignslottosuffix`) are genuine non-QSB physical-hardening/functional bugs. However, hostile review of `lane-s5a` v1's patch uncovered **two regressions that broke TPM 2.0 cleanup and multi-device freshness slots** and **two incomplete validation bypasses**, all reproduced deterministically in `tests/test_aem_hostile.py` (`logs/aem-lane-s5a-hostile-fail.log`: **4 failed**):

1. **TPM 2.0 `EXIT` Trap Clobbering Leaks Plaintext SRK Password & Mount (`sbin/anti-evil-maid-lib-tpm2:16`):**
   - `anti-evil-maid-seal` registered `trap _cleanup EXIT` at startup, then called `validatetpm()`, which dynamically sources `/sbin/anti-evil-maid-lib-tpm2` on every TPM 2.0 system.
   - `anti-evil-maid-lib-tpm2` executed a top-level `trap 'tpm2_flushcontext -tls' EXIT`, **overwriting** `_cleanup`! Consequently, on any TPM 2.0 host, `anti-evil-maid-seal` failed to unmount `$MNT` on error **and failed to delete `/run/anti-evil-maid` (`$CACHE_DIR/srk-password`) on normal or error exit**, while `anti-evil-maid-unseal` and `anti-evil-maid-install` similarly lost their `EXIT` traps.
   - **Fix:** Added composable LIFO `EXIT_HOOKS` (`add_exit_hook`) in `sbin/anti-evil-maid-lib` and converted `anti-evil-maid-lib-tpm2`, `anti-evil-maid-seal`, `anti-evil-maid-unseal`, and `anti-evil-maid-install` (including `shred -zu "$rawkey"` cleanup) to register hooks via `add_exit_hook`.

2. **`updatefreshness` Freshness-Slot `0` Clobbering (`sbin/anti-evil-maid-lib-tpm1:70`, `sbin/anti-evil-maid-lib-tpm2:98`):**
   - When enrolling a second AEM USB stick (e.g. `.usb2`), `updatefreshness` ran `if ! _slot=$(assignslottosuffix "$2"); then`.
   - `assignslottosuffix` writes the newly allocated slot index into `$_slotfile` and **prints nothing to stdout**. Capturing stdout left `_slot=""`, causing bash arithmetic `$((_slot * 32))` to evaluate to **`0`** and overwrite TPM NV freshness slot `0` (invalidating the primary AEM device!).
   - **Fix:** Changed both `lib-tpm1` and `lib-tpm2` to `if ! assignslottosuffix "$2" || ! _slot=$(suffixtoslot "$2"); then`, and replaced `cat "$_slotfilesglob"` with an explicit file loop `for _f in "$AEM_DIR/$LABEL_PREFIX"*/tpm-freshness-slot` guarded by `validatelabel`.

3. **`anti-evil-maid-install` Unvalidated `OLD_LABEL` Directory Move Outside `$AEM_DIR` (`sbin/anti-evil-maid-install:162,182`):**
   - `anti-evil-maid-install` read `OLD_LABEL=$(lsblk -dnr -o LABEL "$PART_DEV")` from the untrusted removable partition and later ran `if [ -n "$OLD_LABEL" ] && [ -e "$AEM_DIR/$OLD_LABEL" ] && [ ! -e "$AEM_DIR/$LABEL" ]; then mv -v "$AEM_DIR/$OLD_LABEL" "$AEM_DIR/$LABEL"; fi` **without calling `validatelabel "$OLD_LABEL"`**.
   - An untrusted USB stick pre-labeled `../victim` or `tpm-owner-pw` caused `anti-evil-maid-install -F -s .usb /dev/sdX1` to `mv` arbitrary `dom0` paths relative to `/var/lib/anti-evil-maid/` into `$AEM_DIR/$LABEL`. In addition, `LABEL_SUFFIX=` was initialized to empty string at startup, making `[ -z "${LABEL_SUFFIX+set}" ]` dead code when preserving an existing valid `OLD_LABEL`.
   - **Fix:** Validated `validatelabel "$OLD_LABEL"` and `[ -d "$AEM_DIR/$OLD_LABEL" ]` before `mv`, tracked explicit `-s` with `LABEL_SUFFIX_SET`, and mounted AEM partitions with `-o nodev,nosuid,noexec`.

4. **`anti-evil-maid-unseal` Intermediate `$MNT/aem` Symlink, Special Files/FIFOs & `-n` Suffix Corruption (`90anti-evil-maid/anti-evil-maid-unseal:81,120`):**
   - `lane-s5a` v1 checked only `$MNT/aem/${TPMS_DIR##*/}` for symlinks: if `$MNT/aem` itself was a symlink or if `$MNT/aem/tpms/` contained a FIFO/device special file, `checknosymlinks` returned `0` (allowing `cp -Tr` to hang in initramfs reading a FIFO). Also, `echo "${LABEL##"$LABEL_PREFIX"}" >"$SUFFIX_CACHE"` corrupted valid suffixes `-n` / `-e` (`LABEL_SUFFIX_CHARS=0-9a-zA-Z=.-`).
   - **Fix:** Verified `[ ! -L "$MNT/aem" ] && [ -d "$MNT/aem" ]`, tightened `checknosymlinks` to require regular files (`[ -f "$1" ]`) and bounded directory depth (`<= 8`), passed `cp -Tr --no-dereference`, mounted with `-o ro,nodev,nosuid,noexec`, and used `printf '%s\n'`.

- **Verification (`logs/aem-lane-s5a-hostile-fail.log` -> `logs/aem-postfix-pass.log`):**
  - Against `lane-s5a` v1: `4 failed` (`test_aem_hostile.py`).
  - Against `patches/qubes-antievilmaid.patch` (`62fc151`): **`9 passed in 2.34s`** (all 5 `lane-s5a` tests including `shellcheck` + all 4 hostile tests) and `git apply --check` / `git am --whitespace=error` PASS on `c085d776`.

---

## Part 2: `v4l2loopback` (`v0.15.3` `a7e4a4d` vs Upstream `main` `1023148`) Audit & Patch Verification

Qubes OS 4.3 (`qubes-linux-kernel` `stable-6.18` commit `c809a72`) builds and ships `updates/v4l2loopback.ko` from submodule `v4l2loopback` pinned at `a7e4a4de` (`v0.15.3`). Auditing `v4l2loopback.c` (3,375 lines) against both `v0.15.3` (`a7e4a4d`) and upstream `umlaeute/v4l2loopback` `main` (`1023148`) identified **9 kernel defects** — **4 fixed upstream after `v0.15.3`** and **5 still unfixed on upstream `main` (`1023148`)**, including two AddressSanitizer-confirmed memory-corruption bugs (`heap-buffer-overflow` OOB read and `heap-use-after-free`):

| Subtest (`tests/test_v4l2loopback_asan.c`) | Defect Summary in `v4l2loopback.c` | Qubes `v0.15.3` (`a7e4a4d`) | Upstream `main` (`1023148`) | Patched (`patches/v4l2loopback.patch`) |
|---|---|---|---|---|
| 1. `ctl_add_max_buffers_oob` | `v4l2_loopback_add()` did not clamp `conf->max_buffers <= MAX_BUFFERS` (`32`), causing OOB loop indexing `dev->buffers[32..]` on `V4L2LOOPBACK_CTL_ADD`. | **FAIL** (UBSan index `32` OOB on `v4l2l_buffer[32]`) | PASS (fixed in `2d85b8b`) | **PASS** |
| 2. `timeout_reqbufs_oob` | `vidioc_reqbufs()` returned early for `V4L2L_TOKEN_TIMEOUT` before clamping `req_count <= dev->buffer_count`, allowing `VIDIOC_QBUF` with `index = 500` to index `dev->buffers[500]` OOB. | **FAIL** (UBSan index `500` OOB on `v4l2l_buffer[32]`) | PASS (fixed in `3c7ad2d`) | **PASS** |
| 3. `uninitialized_vmalloc_leak` | `allocate_buffers()` used `vmalloc(image_size)` (`/* FIXME: set buffers to 0 */`), exposing uninitialized kernel `vmalloc` pages to userspace via `mmap()`. | **FAIL** (leaks `0xAA` poison bytes) | PASS (fixed in `d4af902`) | **PASS** (`vzalloc`) |
| 4. `qbuf_bytesused_oob_read` | **Unfixed upstream:** For compressed single-plane formats (`MJPEG`, `H264`) where `pix_format_has_valid_sizeimage == false`, `vidioc_qbuf()` stored `bufd->buffer.bytesused = buf->bytesused` unclamped (`> bufd->buffer.length`), causing `v4l2_loopback_read()` (`copy_to_user(buf, dev->image + b->m.offset, count)`) to read up to `count` bytes past `dev->image`! | **FAIL** (**ASan `heap-buffer-overflow` READ of 65,536 bytes**) | **FAIL** (**ASan `heap-buffer-overflow` READ of 65,536 bytes**) | **PASS** (clamped to `bufd->buffer.length` & `dev->buffer_size`) |
| 5. `write_vs_reallocate_uaf` | `v4l2_loopback_write()` / `read()` accessed `dev->image` across `copy_from_user()` / `copy_to_user()` without pinning buffer `use_count` or holding `image_mutex` during lookup, and `v4l2_loopback_close()` raced with `V4L2LOOPBACK_CTL_REMOVE` after `atomic_dec_and_test(&dev->open_count)`. | **FAIL** (unpinned buffer during `copy_from_user`) | PASS (fixed in `94d18a5` / `3914d19`) | **PASS** (`get_buffer`/`put_buffer` + `ctl_mutex` serialization) |
| 6. `ctl_ioctl_copy_from_user_efault` | **Unfixed upstream:** `V4L2LOOPBACK_CTL_ADD` and `V4L2LOOPBACK_CTL_QUERY` checked `if ((ret = copy_from_user(...)) < 0)` — Linux `copy_from_user()` returns **positive** uncopied byte count (`unsigned long`) on fault, never `< 0`, so faulted user pointers proceeded with zeroed/stack `conf` instead of returning `-EFAULT`! (`conf.unused` was also uninitialized on `CTL_QUERY` copyout.) | **FAIL** (creates device on faulted pointer) | **FAIL** (creates device on faulted pointer) | **PASS** (`!= 0 -> -EFAULT`, zeroes `conf.unused`) |
| 7. `signal_interrupt_returns_erestartsys` | **Unfixed upstream:** `get_capture_buffer()` ignored the return value of `wait_event_interruptible()`, falling through on `SIGINT`/`SIGTERM` into buffer indexing (and risking `v4l2l_mod64(..., 0)` when `used_buffer_count == 0` under `keep_format=1`) instead of returning `-ERESTARTSYS`. | **FAIL** | **FAIL** | **PASS** (`-ERESTARTSYS` + `used_buffer_count` guard) |
| 8. `u32_overflow_timeperframe_and_dimensions` | **Unfixed upstream:** `set_timeperframe()` computed `tpf->numerator * V4L2LOOPBACK_FPS_MAX < tpf->denominator` in 32-bit `u32` (`4294968 * 1000` wraps mod $2^{32}$ to `704 < 1000`, clamping a 4,295-second frame interval to 1,000 FPS!), `pix_format_set_size()` multiplied `width * height * depth` in 32-bit `unsigned int`, and `conf->min_width = 0x80000000U` stored negative `int dev->min_width`. | **FAIL** | **FAIL** | **PASS** (64-bit `u64` math + `[1, 16384]` clamp) |
| 9. `timeout_vma_sfmt_uaf` | **Unfixed upstream:** Mapping `timeout_image` (`V4L2L_IO_TIMEOUT`), dropping tokens with `VIDIOC_REQBUFS(0)`, and calling `VIDIOC_S_FMT(changed)` caused `init_buffers()` to struct-copy `dev->timeout_buffer = dev->buffers[0]` (wiping `use_count` and `V4L2_BUF_FLAG_MAPPED` to `0`) and `allocate_timeout_buffer()` to `vfree(dev->timeout_image)` **while the VMA remained mapped in userspace**. | **FAIL** (**ASan `heap-use-after-free`**) | **FAIL** (**ASan `heap-use-after-free`**) | **PASS** (`timeout_buffer_mapped` `-EBUSY` guard) |

### Dual-Kernel Kbuild & Patch Hygiene Verification

1. **Qubes Linux `6.18.65` Kbuild (`logs/v4l2loopback-kbuild-6.18-postfix.log`):**
   - Built `v4l2loopback.ko` cleanly against `/srv/qubes-lab/runs/live-cow-xen-kernel/kbuild` (`linux-6.18`) with `KCFLAGS="-Wall -Wextra -Werror -Wformat-security -fsanitize=bounds-strict -fsanitize=shift"` — **0 errors, 0 warnings**.
2. **Linux `7.0.0-1018-aws` Kbuild (`logs/v4l2loopback-kbuild-7.0-postfix.log`):**
   - Built `v4l2loopback.ko` cleanly against `/usr/src/linux-headers-7.0.0-1018-aws` with `KCFLAGS="-Wall -Wextra -Werror -Wformat-security -fsanitize=bounds-strict -fsanitize=shift"` — **0 errors, 0 warnings**.
3. **Clean Patch Export & Checksums (`logs/patch-apply-check.log`, `patches/SHA256SUMS.txt`):**
   - `patches/qubes-antievilmaid.patch`: `git apply --check` OK; `git am --whitespace=error` OK on `c085d776` (`2b1fc4c414de8a5467dc7289515b09536b7abc04f631a3901cb321bcff428c8d`).
   - `patches/v4l2loopback.patch`: `git apply --check` OK; `git am --whitespace=error` OK on `a7e4a4d` (`56cf9f322f5f3c2efd65f3eb2f22d172a8dfcc07823b1aa6c64281dd3f06a350`).
