# Council DOCS-ADV-02-2-A2-42, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md: openai/gpt-6.3-astra | 17 cuts applied, 0 not found | - | - | 43 s |
| reader 42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-42/round-1/cut-42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md` (17 cuts applied, 0 not found in the text).

### Cuts

- DELETE "In dom0, asking for the strict setting of two PCI passthrough options turns on the weaker one instead."
- DELETE "Restoring a Qubes 4.3 backup also corrupts device attachments, and smaller fixes cover the dom0 unpacker, remote support, Salt, Ansible, Anti Evil Maid and the builders."
- REPLACE "Three hostile reviews found that no finding crosses a boundary of a default installation at the QSB bar:" WITH "Three reviews found no boundary violation meeting the QSB bar on a default installation:"
- DELETE "They are still worth fixing: the PCI bug turns on the weaker setting exactly when the administrator asks for the stricter one."
- REPLACE "### PCI options set to False turn the option on" WITH "### PCI passthrough options"
- REPLACE "Passing `-o permissive=False` or `-o no-strict-reset=False` when attaching a PCI device in dom0 was evaluated as a non-empty string, which is `True`. So `permissive` turned on, granting the PCI-passthrough qube unfiltered PCI config-space write access, or `no-strict-reset` turned on, letting device state and DMA persist across qube restarts." WITH "When attaching a PCI device in dom0, both options treated the non-empty string `False` as true."
- REPLACE "It also hardens `qvm-console`, where `@dispvm:` and `uuid:` targets now work too, and creates `qvm-backup --save-profile` files with mode `0600`." WITH "It also hardens `qvm-console` and adds support for `@dispvm:` and `uuid:` targets. `qvm-backup --save-profile` now creates files with mode `0600`."
- REPLACE "an invalid user name that isn't a number" WITH "an invalid nonnumeric user name"
- REPLACE "The remote helper already gets a full dom0 shell by design, so a password login gives them nothing more." WITH "The remote helper already has a full dom0 shell by design, so password login adds no access."
- REPLACE "**Leave the option out** completely when you want strict filtering or reset, which is the safe default." WITH "**Omit the option** for strict filtering or reset, the safe default."
- REPLACE "The patches are the `27` files in" WITH "The 27 patches are in"
- DELETE "| Shown by | `qvm-pci attach` and `virsh dumpxml` live in dom0 for the PCI bug; test suites, Salt, Ansible and sanitizer builds for the rest |"
- REPLACE "Two separate checks asked whether these bugs could let input from another qube take control of an instruction pointer (`RIP`) or run hidden shell or delegate code. None did, before or after the fixes (`PC_CONTROLLED = 0`)." WITH "Neither check found that input from another qube could control the instruction pointer (`RIP`) or run hidden shell or delegate code, before or after the fixes (`PC_CONTROLLED = 0`)."
- REPLACE "What the two checks found, the proof files and the commands to re-run them" WITH "Results, proof files and commands to rerun both checks"
- REPLACE "Class A1 / Class A2: `0` indirect calls across 11 C boundary functions, `0` `eval` across 24 shell scripts, and `0` dynamic-code sinks across 249 Python files / 91,373 LOC, with `PC_CONTROLLED = 0` before and after" WITH "Class A1 / Class A2: `0` dynamic-code sinks across 249 Python files, with `PC_CONTROLLED = 0` before and after"
- REPLACE "To re-run them from a clone of this repository:" WITH "To rerun both checks from a clone:"
- REPLACE "They found that no finding crosses a default-install Qubes boundary at the QSB bar, and `10-opus` confirmed the PCI and backup-restore fixes end to end at source level." WITH "`10-opus` confirmed the PCI and backup-restore fixes end to end at source level."

### Reader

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
