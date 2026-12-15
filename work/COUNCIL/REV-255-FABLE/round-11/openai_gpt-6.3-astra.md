BLOCKING: none

NON-BLOCKING:
- Smallest fix | Restrict LVM to dom0's physical volumes before activation, using the existing devices file for hostonly images and the kernel command line for no-hostonly images. Both paths are necessary for [#255](https://github.com/QubesOS/qubes-core-admin-linux/pull/255). The latter also changes which disk layouts boot.
- State ownership | `dracut/modules.d/90qubes-udev/module-setup.sh:8-12` selects the source once in `install()`: line 9 copies the file, line 11 schedules the hook. `qubes-lvm-devices.sh:9-13` collects explicit and default mapping names, line 15 checks for input, and lines 18-25 write the list once. Lines 23-24 repeat UUID normalization for two distinct LUKS formats. Neither line can be removed.
- Existing helpers | I searched the repository for `system.devices`, `crypt_uuid`, `rd.luks.`, `inst_hook cmdline`, `inst_multiple` and matching tests. `90qubes-pciback/module-setup.sh:11,17-19` and `qubes-pciback.sh:3` establish the dracut helper and library-loading conventions. The existing udev rules do not select root PVs. There is no applicable test fixture.
- Deletions and tests | Delete no hunk, branch or test. Removing the no-hostonly branch loses the protection demonstrated by U1-U3. Removing the empty-input guard changes unencrypted boots. No tests are added to the tree. The empty-input harness checks the guard's observable result; R8/R8b checks actual boot behavior.
- Behavior beyond the bug | `qubes-lvm-devices.sh:15-25` makes the named LUKS mappings the complete device list. In `test-results.md:32`, stock booted a mixed VG with root on its unencrypted PV; the patched image found no root within 200 seconds. Keep this regression explicit for the maintainer's decision. No removal preserves both that layout and the demonstrated no-hostonly protection. The LVM notices are also new. Existing operators, command-line options and repository tests are unchanged.
- Reviewed tree | `f35a6e23e7554513029fef6bdf44459b9eaecf7e`, 32 insertions across two files. I verified the tree hash and reviewed the supplied boot results. Secure Boot with a signed UKI remains untested.

CHOICE: n/a

VERDICT: ship
