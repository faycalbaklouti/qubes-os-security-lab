1. The smallest fix has two parts. Copy dom0's `/etc/lvm/devices/system.devices` into hostonly images. In the no-hostonly image, build the same file from the LUKS options on the kernel command line, which [marmarek asked for on #255](https://github.com/QubesOS/qubes-core-admin-linux/pull/255). The diff does only that: 6 lines in `module-setup.sh` and a 26-line hook, with no other file, packaging or default touched.

2. The state is LVM's devices file in the initramfs. `install()` in `dracut/modules.d/90qubes-udev/module-setup.sh` owns which source fills it. The places in the diff that produce it:
   - `module-setup.sh:8-9`: copies dom0's file into hostonly images.
   - `qubes-lvm-devices.sh:15-25`: writes it at boot in no-hostonly images.

   The `if/else` at `module-setup.sh:8-12` means only one of these two ever ends up in an image, so they don't overlap. One computation is repeated, and it sits outside the diff:
   - `qubes-lvm-devices.sh:9-13` reads the LUKS list again from `rd.luks.uuid`, `rd.luks.name`, `luks.uuid` and `luks.name`. It strips `luks-` and uses `luks-<uuid>` as the default name.
   - systemd's generator does the same at `cryptsetup-generator-v256.c:689`, `:782` and `:889`.
   - dracut does the same at `90crypt/parse-crypt.sh:12`, `:36` and `:54-58`.

   Neither exports the result, so the hook can't avoid parsing it again. Inside the hook, the record is computed once and written twice at `:23-24`, once for LUKS1 and once for LUKS2.

3. Searches, with what they found:
   - `grep -rn 'inst_multiple -H -o' dracut-ng/modules.d`: 10 uses, and the diff uses this helper.
   - `grep -rni 'devicesfile|system.devices|--devices' dracut-ng/modules.d`: no hits. dracut 103 has no devices-file support to reuse.
   - `_cryptgetargsname` is a private function inside `90crypt/parse-crypt.sh:5`, not a library function, so the hook can't safely depend on it.
   - dracut-lib's `getargs` and `info`, and the sibling hook's layout (`90qubes-pciback/qubes-pciback.sh`: bash shebang, `type … || . /lib/dracut-lib.sh`, `info`, mode 100755), are all reused.

   The guide (section 3) says dracut changes have no unit-test fixture.

4. I would delete nothing. Each part is needed:
   - The unprefixed `luks.uuid` and `luks.name` names cost nothing, and they match what the generator opens. R6 tests them.
   - The LUKS1 record is needed for upgraded installs. R3 and R3b test that.
   - `mkdir -p` is needed because the hook runs before `lvm_scan` creates `/etc/lvm`.
   - The `[[ $hostonly ]]` guard keeps the build host's file out of the UKI.

   Dropping the hostonly branch and using the hook everywhere would leave one source. But the L1 limitation (a root VG with a PV outside the named LUKS devices) would then also hit the default hostonly GRUB boot. The diff adds no tests, so no test only exercises a guard.

5. Behaviour changes beyond the bug:
   - When no-hostonly images have LUKS options, LVM only sees PVs on those LUKS devices. A root VG with an unencrypted PV no longer boots (L1, stated in the commit message).
   - Two console notices appear: the lvm.conf filter notice in both image types, and the "devices file none" PVID notice about three times per boot in no-hostonly images.
   - In hostonly images, the copied file is the version from when the image was built.

   No operators, options, defaults, packaging or existing tests change.

BLOCKING: none

NON-BLOCKING:
- Commit body: "A no-hostonly image, like the one in the signed UKI, has no host files." This claims more than the code shows (D0 T7). The relevant fact is that the image has no copy of this file. | "A no-hostonly image, like the one in the signed UKI, has no copy of it."
- `module-setup.sh:7`: "limit LVM in the initramfs to dom0's own PVs" describes only the hostonly branch. The else branch limits LVM to the LUKS devices on the command line. | "# limit LVM in the initramfs to dom0's PVs, or to the LUKS devices on the command line"
- The L1 limitation removes something that worked before in no-hostonly images, and [marmarek's comment](https://github.com/QubesOS/qubes-core-admin-linux/pull/255) asks for no-hostonly to be "fully functional". Removing code can't fix this. | Keep the limitation sentence visible in the PR body, and ask him directly whether root VGs with PVs outside the named LUKS devices need to keep booting from the UKI.
- A hostonly dom0 without `system.devices` (old installs upgraded in place) gets neither the copy nor the hook, so it stays unprotected as before. | Say this in one sentence in the PR text. Change no code.

CHOICE: n/a

VERDICT: ship
