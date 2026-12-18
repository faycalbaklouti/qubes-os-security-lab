1. This advisory covers 27 patches for Qubes administration, device handling, automation and build tools. The most actionable finding is that explicitly setting two PCI options to `False` turns them on. The advisory classifies the findings as hardening and correctness issues outside the Qubes security bulletin threshold.

2. Administrators who explicitly disable permissive PCI access or relaxed reset can unknowingly grant a qube broader device access or allow device state to persist across restarts. Users restoring backups can lose device assignments, identity restrictions and attachment preferences. Other findings affect administrators using particular management tools, boot protection or build infrastructure. The remote-support finding affects no currently supported release.

3. The patches parse PCI options as booleans, preserve device assignments during restore, reject invalid unpacker inputs and correct several automation, boot and build checks. The PCI fix is merged and in R4.3 testing. Most other patches remain in the audit repository.

4. Explicit boolean parsing prevents nonempty strings such as `"False"` from enabling options. Omitting those options works around the bug because the defaults are strict. The rationale for most other implementation choices is not stated.

5. Before merging, I would check:
   - Does the `qvm-pci list` command actually show the affected options? What output tells an administrator they are affected?
   - Which installed package version contains the PCI fix? Can users distinguish a patched installation from an unpatched one?
   - Did the live PCI test demonstrate persistent device state or DMA, or only the generated XML settings?
   - What happens to a missing backend qube after the restore fix? “The fix keeps them” doesn't answer that.
   - Does the blanket threat-model conclusion apply to every finding, including the AEM media handling and backup restore cases?
   - Which tests demonstrate the backup and unpacker fixes before and after patching?

6. I skimmed or would have skipped these sentences:

   > It also runs `device-pre-assign` before changing `self._set` and checks `DeviceAlreadyAssigned` again afterwards, moves the `vm_config`/`custom_persist` validation to `domain-feature-pre-set`, anchors `_uuid_regex` with `\Z`, and checks the `revert()` revisions in `lvm.py` and `zfs.py`.

   > It also hardens `qvm-console` and adds support for `@dispvm:` and `uuid:` targets.

   > The patch folder also has fixes for `qubes-fwupd`.

   > The audit covered all 42 dom0 admin, Salt, Ansible, boot and TPM, installer and builder repositories (`s5a` ledger, `s5b` ledger), and found `20` of them clean or already covered.

   > The tests were the `qubes-core-admin` suites (`974` tests on `main`, `783` on `r43`), `qubes-core-admin-client` (`141` tests, with `socat` 1.7 and 1.8), a `-Wall -Wextra -Werror` ASan/UBSan build of `qfile-dom0-unpacker` (`--ignore-size-limit` `0` preserved), Fedora 41 `sshd -T`, Salt `3007.15`, `ansible-core` `2.16`, `cargo test` (`71/71`), a real `pbuilder`, and `rpm` 4.18, 4.20 and 6.0.

   > On 12 December 2026 the page added the scope of `qubes-remote-support` and the status of the PCI fix.

   > On 18 December 2026 that status was brought up to date from the labels of #11357: the fix is in R4.3 current-testing.

7. There is no collapsed “Testing and verification” section. “Fix and how it was tested” is already visible. I would open a verification section that showed the PCI and backup restore results before and after patching. The existing collapsed control-flow checks don't answer those questions.
