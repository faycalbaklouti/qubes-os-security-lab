1. The Anti Evil Maid GRUB script still uses deprecated helpers to order Xen and kernel versions. This PR switches to the sorting method used by GRUB’s own Xen script while retaining compatibility with GRUB 2.06.

2. R4.4 users with anti-evil-maid installed see warnings on every kernel or Xen update. With GRUB 2.14, the missing helpers will cause `grub2-mkconfig` to fail.

3. It sorts each list once with `version_sort`, then reverses it with `tac`. It also adjusts the old-file markers so suffixes don't affect sorting. Menu order changes for unversioned `xen.gz` and kernels installed under multiple path prefixes.

4. It follows upstream `20_linux_xen` and avoids relying on `version_sort -r`, which GRUB 2.06 ignores.

5. I'd compare the generated boot entries and default selection before and after the change on both supported releases. I'd also ask whether anyone tested GRUB 2.14 itself or only removed the deprecated helpers from an older installation.

6. “The original `20_linux_xen` has done this since GRUB commit 32d97497.”

   “Written with AI assistance: AI models found the cause, wrote the patch and this text, and tested the built package in Qubes OS virtual machines, with nothing checked by hand.”

7. Yes. The main concern is whether the new sort preserves which Xen and kernel versions boot by default. I'd open it to see which layouts were tested and whether the tests included an actual boot.
