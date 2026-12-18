# Council DOCS-ADV-02-2-A2-42, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md: openai/gpt-6.3-astra | 22 cuts applied, 0 not found | - | - | 45 s |
| reader 42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-42/round-2/cut-42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md` (22 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In dom0, asking for the strict setting of two PCI passthrough options turns on the weaker one instead." WITH "In dom0, setting either PCI passthrough option to `False` turns it on."
- REPLACE "The fix is merged, and its issue shows it in the R4.3 testing repository." WITH "The merged fix is in R4.3 current-testing."
- REPLACE "Three hostile reviews found that no finding crosses a boundary of a default installation at the QSB bar." WITH "Three hostile reviews found no QSB-level boundary breach on a default installation."
- REPLACE "The review of the dom0 tools and the builders found that every item there needs an administrator action, a trusted backup restore, build infrastructure, or code that no caller reaches." WITH "Each dom0 or builder finding requires administrator action, a trusted backup restore, build infrastructure or unreachable code."
- REPLACE "The PCI bug, for example, only appears when the dom0 administrator passes one of the two options explicitly." WITH "The PCI bug requires the dom0 administrator to pass either option explicitly."
- DELETE "They are still worth fixing: the PCI bug turns on the weaker setting exactly when the administrator asks for the stricter one."
- REPLACE "### PCI options set to False turn the option on" WITH "### PCI passthrough options"
- REPLACE "When a PCI device was attached in dom0, `-o permissive=False` and `-o no-strict-reset=False` were evaluated as the non-empty string `False`, which counts as true, so the option turned on." WITH "On PCI attachment, dom0 treated the non-empty string `False` as true for both options."
- REPLACE "The fix keeps the attachments, and a missing backend qube no longer aborts the restore." WITH "The fix preserves attachments and lets restores continue without a backend qube."
- REPLACE "It also hardens `qvm-console`, where `@dispvm:` and `uuid:` targets now work too." WITH "It also hardens `qvm-console` and supports `@dispvm:` and `uuid:` targets."
- REPLACE "With the fix, `qvm-backup --save-profile` creates files with mode `0600`." WITH "`qvm-backup --save-profile` now creates files with mode `0600`."
- REPLACE "The remote helper already has a full dom0 shell by design, so password login adds no access." WITH "Password login adds no access for the helper, who already has a full dom0 shell by design."
- REPLACE "The gap matters only if a compromised `sys-whonix` tries to guess the dom0 user's password over `dom0:22` while a session runs." WITH "Only a compromised `sys-whonix` could benefit by guessing the dom0 user's password over `dom0:22` during a session."
- REPLACE "### Salt, Ansible, Anti Evil Maid, TPM, rpm-oxide and the builders" WITH "### Other fixes"
- REPLACE "Fixes UTF-8 slice panics, and the clobbering of `/dev/null` in the root chroot" WITH "Fixes UTF-8 slice panics and prevents overwriting `/dev/null` in the root chroot"
- REPLACE "Never pass `-o permissive=False` or `-o no-strict-reset=False` on an unpatched Qubes 4.3.2. **Omit the option** for strict filtering or reset, the safe default." WITH "On unpatched Qubes 4.3.2, **omit** `-o permissive=False` and `-o no-strict-reset=False` for strict filtering and reset, the safe defaults."
- REPLACE "If you passed one of them before, detach the device and attach it again without the option." WITH "If you used either option, detach and reattach the device without it."
- REPLACE "The PCI fix was confirmed live in dom0 with `qvm-pci attach` and `virsh dumpxml` before it was sent. That shows the generated device settings; device state that persists across restarts was not demonstrated." WITH "Before submission, `qvm-pci attach` and `virsh dumpxml` confirmed the fixed settings live in dom0. The test did not demonstrate device state persisting across restarts."
- REPLACE "To re-run them from a clone of this repository:" WITH "To rerun both checks from a clone:"
- REPLACE "On 12 December 2026 the page added the scope of `qubes-remote-support` and the status of the PCI fix. On 18 December 2026 that status was brought up to date from the labels of #11357: the fix is in R4.3 current-testing." WITH "12 December 2026: added the `qubes-remote-support` scope and PCI fix status. 18 December 2026: #11357 labels show the fix in R4.3 current-testing."
- REPLACE "<summary>The hostile reviews (links)</summary>" WITH "<summary>Hostile reviews</summary>"
- DELETE "The hostile reviews are "

### Reader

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
