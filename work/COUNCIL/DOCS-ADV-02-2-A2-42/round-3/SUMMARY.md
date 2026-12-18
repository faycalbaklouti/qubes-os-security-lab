# Council DOCS-ADV-02-2-A2-42, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md: openai/gpt-6.3-astra | 17 cuts applied, 0 not found | - | - | 42 s |
| reader 42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-42/round-3/cut-42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md` (17 cuts applied, 0 not found in the text).

### Cuts

- DELETE "In dom0, asking for the strict setting of two PCI passthrough options turns on the weaker one instead."
- REPLACE "Three hostile reviews found that no finding crosses a boundary of a default installation at the QSB bar." WITH "Three hostile reviews found no default-installation boundary violation meeting the QSB bar."
- REPLACE "The review of the dom0 tools and the builders found that every item there needs an administrator action, a trusted backup restore, build infrastructure, or code that no caller reaches." WITH "Each dom0 tool or builder finding requires administrator action, a trusted backup restore, build infrastructure or unreachable code."
- DELETE "They are still worth fixing: the PCI bug turns on the weaker setting exactly when the administrator asks for the stricter one."
- REPLACE "### PCI options set to False turn the option on" WITH "### PCI options set to False"
- REPLACE "When a PCI device was attached in dom0, `-o permissive=False` and `-o no-strict-reset=False` were evaluated as the non-empty string `False`, which counts as true, so the option turned on." WITH "On PCI attachment, dom0 treated the non-empty string `False` as true for both options."
- REPLACE "These other `qubes-core-admin` changes come from this repository's patch; the title of [qubes-core-admin#1009][pr1009] names only the two options." WITH "The local patch includes these other changes; the [qubes-core-admin#1009][pr1009] title names only the two options."
- DELETE " on both branches"
- REPLACE "With the fix, `qvm-backup --save-profile` creates files with mode `0600`." WITH "`qvm-backup --save-profile` now creates files with mode `0600`."
- REPLACE "Password login adds no access for the helper, who already has a full dom0 shell by design." WITH "The helper already has a full dom0 shell by design, so password login adds nothing."
- REPLACE "The patch folder also has fixes for `qubes-fwupd`." WITH "The patches also cover `qubes-fwupd`."
- REPLACE "## Fix and how it was tested" WITH "## Fixes and tests"
- REPLACE "The tests were the `qubes-core-admin` suites" WITH "Tests included `qubes-core-admin`"
- REPLACE "The test did not demonstrate device state persisting across restarts." WITH "The test did not show device state surviving restarts."
- REPLACE "To re-run them from a clone of this repository:" WITH "Rerun both checks from a repository clone:"
- REPLACE "On 12 December 2026 the page added the scope of `qubes-remote-support` and the status of the PCI fix. On 18 December 2026 that status was brought up to date from the labels of #11357: the fix is in R4.3 current-testing." WITH "The 12 December 2026 update added the `qubes-remote-support` scope and PCI fix status. On 18 December 2026, #11357's labels placed the fix in R4.3 current-testing."
- DELETE "The hostile reviews are "

### Reader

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
