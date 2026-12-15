BLOCKING: none

NON-BLOCKING:
- The smallest fix is to restrict LVM to dom0's physical volumes before activation, using the existing devices file for hostonly images and the kernel command line for no-hostonly images. | Keep both paths. The latter answers [marmarek's request](https://github.com/QubesOS/qubes-core-admin-linux/pull/255#issuecomment-7680047822).
- `dracut/modules.d/90qubes-udev/module-setup.sh:8-12` owns the build-time choice in `install()`. `qubes-lvm-devices.sh:9-13` collects mappings, `:15` checks whether any exist, and `:18-25` writes the devices file once. | No duplicate scheduling or filtering. Lines 23-24 cover distinct LUKS formats. When both UUID and name are supplied, the extra default-name entry is unused; R5 boots successfully.
- I searched the repository for `system.devices`, `crypt_uuid`, `luks.uuid`, `luks.name`, `getarg`, `inst_multiple`, `inst_hook cmdline` and test fixtures. | Keep the dracut helpers. `90qubes-pciback/module-setup.sh:11,17-19` and `90qubes-pciback/qubes-pciback.sh:3,55` establish the pattern. No existing repository helper generates these entries, and the pytest fixtures cover the updater.
- No hunk, branch or test can be removed without losing coverage of a requested build mode or a tested boot configuration. | The patch changes no tests. The external empty-command-line checks exercise the guard at line 15; R8/R8b verify the resulting boot behavior. Keep both forms of evidence.
- `qubes-lvm-devices.sh:15-25` changes which physical volumes a no-hostonly image accepts. L1 failed to boot within 200 seconds with an unencrypted root PV in a mixed VG; stock L1b booted. | Keep this regression visible for the maintainer's decision. Removing the hook would restore the reported failure in the UKI. The recorded UEFI tests used unsigned images with Secure Boot off.
- Both image types produce an LVM filter warning. The generated file also produces missing-PVID notices. Hostonly images without a devices file, or booted with `rd.hostonly=0`, retain the previous behavior. | Preserve these limits in the test record. No existing operator, command-line option or repository test changes.

CHOICE: n/a

VERDICT: ship
