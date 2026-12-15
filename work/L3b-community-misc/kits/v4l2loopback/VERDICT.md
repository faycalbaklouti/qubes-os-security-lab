# v4l2loopback: unclamped QBUF bytesused -> out-of-bounds read() (usercopy BUG)

Recommendation: SUBMIT as PR only (PR text carries the reproducer). `[low priority]` tag: no for upstream (a local user with access to the device can oops the kernel; on Qubes it is a same-qube issue, see below). Judge note: `SECURITY.md` asks for vulnerability reports as a *confidential issue on git.iem.at*. The finding and a fix have been public in our tracker since Dec 2026 (advisory 39, `patches/verified/saturation/s3-linux-kernel/v4l2loopback.patch`), so a public PR loses nothing. A confidential git.iem.at issue is the alternative if the judge prefers to follow SECURITY.md literally (needs a git.iem.at account).

## Facts
- Upstream moved: `https://github.com/v4l2loopback/v4l2loopback` (old `umlaeute/v4l2loopback` redirects). Branch `main`, HEAD `10231486c47a264f850f148051bc23325034bcb7` (2026-12-03, `v0.15.4-14`). Very active (commits weekly, maintainer IOhannes m zmoelnig).
- Bug still present on HEAD: `vidioc_qbuf()` OUTPUT path, `else { bufd->buffer.bytesused = buf->bytesused; }` when `pix_format_has_valid_sizeimage` is false (compressed formats; also the default format before any `S_FMT`, because the flag starts false). `v4l2_loopback_read()` clamps `count` only to `bytesused`.
- Related upstream history: PR #543 (2023) added the clamp only for fixed-size formats. `d4af902` (Dec 2026, issue #678) zeroes buffers; does not touch bytesused. Open PR #683 (someone else) is the open/close vs CTL_REMOVE race, a different bug.
- Duplicates: none found in 656 issues/PRs (title/body grep for bytesused, usercopy, out-of-bounds, copy_to_user).
- Contribution rules: no CONTRIBUTING, no DCO (2 of the last 40 commits carry Signed-off-by), no PR template, no AI policy found.

## Who can trigger it
- General Linux: any process that can open the loopback device for writing and reading (`video` group or seat `uaccess`). Effect demonstrated: kernel BUG/Oops in the reader on a `HARDENED_USERCOPY` kernel. Without hardened usercopy the copy runs past the frame buffer (other buffers, then past the allocation); that variant was not run.
- Qubes: `qubes-video-companion` loads v4l2loopback in the receiving qube. Its receiver (`receiver/receiver.py`, `qubes-video-companion` HEAD `b9a06e9`) writes fixed-size raw I420 through GStreamer `v4l2sink`, so the fixed-size clamp applies and a remote sending qube cannot set `bytesused`. Only code inside the receiving qube can trigger it, and a qube's user is already root there. Not a cross-qube issue; with Qubes' `PANIC_ON_OOPS=y` it would panic that qube (not run on Qubes).

## Verification (tier: harness kernel run in QEMU/KVM; not a Qubes VM)
- Built HEAD and HEAD+patch against `/lib/modules/7.0.0-1018-aws/build` with `-Wall -Wextra -Wno-unused-parameter -Wno-sign-compare -Wno-missing-field-initializers -Werror`: 0 code warnings (`logs/build-b-pre.log`, `logs/build-b-post.log`; only the kbuild "compiler differs" note).
- Guest: the AWS host kernel `7.0.0-1018-aws` (`CONFIG_HARDENED_USERCOPY=y`), busybox initramfs, host `mc.ko` + `videodev.ko`, one fresh boot per case (`tests/boot.sh`, `tests/mkinitrd.sh`, `tests/init`). PoC `tests/poc.c` (from the earlier verifier, statically linked).
- Results: `logs/bytes-{default,mjpeg}-upstream-10231486.log`: `usercopy: Kernel memory exposure attempt detected from vmalloc (offset 0, size 67108864)`, `kernel BUG at mm/usercopy.c:102`, Oops in `v4l2_loopback_read`, PoC killed (exit 139). `logs/bytes-{default,mjpeg}-patched.log`: `read()` returns 1228800, `QUERYBUF` bytesused 1228800, 0 kernel reports.
- Earlier verifier (`saturation-20261204/verify-opus-v4l2`) saw the same on a KASAN 6.18.65 guest for v0.15.3, v0.15.4 and `1023148`.
- Normal streaming regression (GStreamer) was not re-run for this one-line patch; the earlier verifier ran 90/90 GStreamer frames with the larger patch that contains this hunk.

## Patch
`patch/0001-Clamp-bytesused-of-queued-output-buffers-to-the-buff.patch` (+2/-1). The other hunks of the old 333-line patch are not included: upstream fixed several in v0.15.4/main, #683 covers the remove race, the rest are hardening.
