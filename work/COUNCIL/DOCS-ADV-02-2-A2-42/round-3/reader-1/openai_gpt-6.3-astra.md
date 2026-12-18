1. This advisory covers several Qubes dom0 administration and build-tool bugs, most notably PCI options that enable permissive behavior when explicitly set to `False`. It describes the fixes, their upstream status and a workaround for the PCI bug.

2. Administrators who explicitly disable either PCI option can inadvertently grant a qube unfiltered PCI configuration writes or disable strict device resets. Users restoring backups can lose device assignments, identity restrictions and attachment prompts. The other findings affect particular administrative tools, optional packages and build systems.

3. The PCI fix parses boolean strings correctly. The backup fix preserves device assignments and allows restores to continue when a backend qube is missing. The remaining patches address input validation, authentication settings, error handling and build verification. Only some fixes have gone upstream.

4. A nonempty string such as `False` evaluates to true in Python, so the PCI options need explicit boolean parsing. Omitting them works around the bug because the defaults are strict. The rationale for grouping all these fixes in one advisory is not stated.

5. I would check whether the opening claim about persistent DMA is supported by evidence beyond the generated XML. The text explicitly says the test did not demonstrate device state surviving restarts. I would also check whether the `qvm-pci list` output actually tells users which assignments are affected, which changes shipped in #1009, and what the `qubes-fwupd` patch fixes.

6. I would have skimmed these sentences:

   - “It also runs `device-pre-assign` before changing `self._set` and checks `DeviceAlreadyAssigned` again afterwards, moves the `vm_config`/`custom_persist` validation to `domain-feature-pre-set`, anchors `_uuid_regex` with `\Z`, and checks the `revert()` revisions in `lvm.py` and `zfs.py`.”
   - “The audit covered all 42 dom0 admin, Salt, Ansible, boot and TPM, installer and builder repositories (`s5a` ledger, `s5b` ledger), and found `20` of them clean or already covered.”
   - “Tests included `qubes-core-admin` (`974` tests on `main`, `783` on `r43`), `qubes-core-admin-client` (`141` tests, with `socat` 1.7 and 1.8), a `-Wall -Wextra -Werror` ASan/UBSan build of `qfile-dom0-unpacker` (`--ignore-size-limit` `0` preserved), Fedora 41 `sshd -T`, Salt `3007.15`, `ansible-core` `2.16`, `cargo test` (`71/71`), a real `pbuilder`, and `rpm` 4.18, 4.20 and 6.0.”
   - “The 12 December 2026 update added the `qubes-remote-support` scope and PCI fix status.”
   - “On 18 December 2026, #11357's labels placed the fix in R4.3 current-testing.”

7. There is no collapsed “Testing and verification” section. I would open one if it showed the PCI settings before and after the fix and the restored device assignments. Those results would help me assess the two main claims more directly than the test counts or the control-flow checks.
