1. This advisory covers several Qubes administration and build bugs, most notably two PCI options that turn on when explicitly set to `False`. It also covers backup restores that change device assignments and several hardening fixes. None met the Qubes security bulletin threshold.

2. Administrators who explicitly disable either PCI option on an unpatched system can inadvertently give a qube unrestricted PCI configuration writes or disable strict device resets. Users restoring backups can lose device identity restrictions, have optional attachments become mandatory, or lose USB assignments. The remote support password login bug affects an optional package that isn't shipped on either supported release.

3. The PCI fix parses the option values as booleans instead of treating every nonempty string as true. The backup fix preserves device assignments and allows restores to continue when a backend qube is missing. The advisory also lists patches for the unpacker, remote support, management tools and build infrastructure. Only the PCI fix is reported as merged and available in R4.3 current-testing among the principal findings.

4. Explicit boolean parsing makes `False` mean what administrators expect. Omitting the options works around the bug because the defaults are already strict. The rationale for grouping these otherwise unrelated fixes in one advisory is not stated.

5. I'd check whether the `qvm-pci list` output actually lets administrators identify affected assignments. The page gives a command but doesn't say what output indicates a problem. I'd also ask which package version contains the PCI fix, whether the opening claim about persistent device state is supported beyond the configuration check, and whether the unrelated `qubes-core-admin` changes were part of the merged PR or only the local patches.

6. I would have skimmed these sentences:

   > It also runs `device-pre-assign` before changing `self._set` and checks `DeviceAlreadyAssigned` again afterwards, moves the `vm_config`/`custom_persist` validation to `domain-feature-pre-set`, anchors `_uuid_regex` with `\Z`, and checks the `revert()` revisions in `lvm.py` and `zfs.py`.

   > It also hardens `qvm-console` and supports `@dispvm:` and `uuid:` targets.

   > The patch folder also has fixes for `qubes-fwupd`.

   > The tests were the `qubes-core-admin` suites (`974` tests on `main`, `783` on `r43`), `qubes-core-admin-client` (`141` tests, with `socat` 1.7 and 1.8), a `-Wall -Wextra -Werror` ASan/UBSan build of `qfile-dom0-unpacker` (`--ignore-size-limit` `0` preserved), Fedora 41 `sshd -T`, Salt `3007.15`, `ansible-core` `2.16`, `cargo test` (`71/71`), a real `pbuilder`, and `rpm` 4.18, 4.20 and 6.0.

   > 12 December 2026: added the `qubes-remote-support` scope and PCI fix status.

   > 18 December 2026: #11357 labels show the fix in R4.3 current-testing.

7. Yes, particularly to see the PCI configuration before and after the fix and the restored device assignments. There is no collapsed “Testing and verification” section here. The visible “Fix and how it was tested” section explains the limits of the PCI test, but I'd still want to see the actual results.
