# qubes-ansible: a restored qube named like the management disposable gets root in the target

Security grounds: the attacker is whoever prepared a backup that you restore in paranoid mode (`qvm-backup-restore --paranoid-mode`), the mode meant for backups you don't trust. The attacker chooses the names and the private volumes of the restored qubes. If one of them is named `disp-mgmt-<target>`, the next qubes-ansible play for `<target>` that you run from dom0 uses that qube as its management disposable. dom0 grants the qube qrexec rules to run commands as root in `<target>`, sends it the play and starts the service that the qube itself provides. So a qube from the backup gets root in an existing qube that was never in the backup. Precondition: qubes-ansible installed in dom0 (an optional package in the Qubes OS 4.3 repository), such a restore, and a later play for that target. Shown on Qubes OS 4.3.2 with the shipped qubes-ansible 1.4.3: an app qube planted under that name with `qvm-create` (the restore step itself was shown for the Salt report) wrote a file as root inside the target. With the tested patch a fresh disposable ran the play while the planted qube stayed halted.

The Salt stack has the same flaw, reported as [qubes-issues#11412][i11412] with the fix [qubes-mgmt-salt#50][pr50]. The Salt test showed a paranoid restore creating a hidden qube with that name on Qubes OS 4.3.2 with the same restore code. This test used `qvm-create`.

| | |
|---|---|
| **Classification** | Folder `02`, MEDIUM (`sec:mid`, as the Salt twin): the package is opt-in, the attacker needs a backup that you restore in paranoid mode, and the effect is root in one qube, not dom0. |
| **Affected version** | qubes-ansible 1.4.3-1.fc41 as shipped for Qubes OS 4.3, and `main` at `81a852b5` (same code), tested on Qubes OS 4.3.2. |
| **How it was proven** | Live on a bare-metal Qubes OS 4.3.2 system, with the shipped package, the patched one and the shipped one again, plus unit tests on the strategy plugin and the policy helper. |
| **Verified fix** | The patch in the proof folder passed live and unit tests. The revised patch for submission awaits end-to-end testing. |
| **Upstream** | Not reported for qubes-ansible yet; the Salt report [qubes-issues#11412][i11412] is open. |

See the [proof][proof] for the logs and the patch, and the [audit notes][notes] for the rest of this audit.

## Impact

The management disposable holds the play, the target's merged variables and any Ansible Vault password files the play uses. It runs commands in the target as root. qubes-ansible picks it by name: `disp-mgmt-<target>`, cut to 31 characters. The strategy plugin creates a disposable only if the name is free. The policy helper in dom0 then writes allow rules for `qubes.Filecopy`, `qubes.VMRootShell`, `qubes.VMShell` and `qubes.WaitForSession` from that qube into the target, with no check of what the qube is when the caller is dom0.

In the live run, the planted app qube carried its own `qubes.AnsibleVM` service in its private volume. That service ran when the play started and wrote a file in the target as `uid=0(root)`. The test found no play archive, target variables or vault password file on the planted qube. Root access was confirmed, but theft of variables or secrets wasn't.

| Arm | qubes-ansible in dom0 | Management qube | File in the target | Policy helper, asked about the planted qube |
|---|---|---|---|---|
| shipped 1.4.3 | as is | the planted app qube | written as root | allowed it during the play: the root command in the target needs the rules it writes |
| 1.4.3 with the patch | patched | a new disposable with a random name | none | refused it in a direct call, exit 1 |
| shipped again | as is | the planted app qube again | written as root | allowed it during the play |

When the play runs from another management qube, the policy helper checks the management disposable for a `created-by-<caller>` tag. A restored qube carries `created-by-disp-backup-restore` instead of the tag of your management qube. This path appears unaffected from the source alone. A play from dom0, the usual setup, is affected.

A temporary policy file left behind by a killed `ansible-playbook` keeps rules for `disp-mgmt-<target>` until the next reboot (recorded in the [hardening proof][harden]). Any qube planted under that fixed name inherits the rules.

## Am I affected?

Only if qubes-ansible is installed in dom0 and you have restored a backup from someone else, or from a machine you don't trust, with `--paranoid-mode`. List the qubes whose names start with the management prefix:

```sh
qvm-ls --raw-data --fields name,class,template | grep '^disp-mgmt-'
```

Expect only `DispVM` entries created by qubes-ansible during a play, and none between plays. Any other class under such a name, or a disposable you didn't start, is the case this page is about. In the test the planted qube was an `AppVM` based on the test template. By its source, `qvm-ls` lists hidden qubes too (the `internal` feature, which a paranoid restore sets). The test used a visible qube.

## Workaround

Before the first play after a paranoid restore, remove or rename every restored qube whose name starts with `disp-mgmt-`. `qvm-backup-restore` adds the tag `restored-from-backup-at-<date>` to what it restores, so:

```sh
qvm-ls --raw-data --fields name,class --tags restored-from-backup-at-2026-12-16
```

lists the qubes of one restore, with the date of yours in the tag. Rename the ones with the prefix with `qvm-prefs <name> name <new-name>` or remove them. The test covered the prefix check but not the tag query.

## Verify

Run a play for the target with `-vvv`, but only after the check above found nothing, because the play itself would use a planted qube. The shipped strategy prints:

```text
<target> Lookup for dispvm_mgmt disp-mgmt-target
<target> Found dispvm: None
<target> Creating dispvm disp-mgmt-target
```

`Found dispvm: None` means no qube had the name and a new disposable was created. Any other value means an existing qube ran your play. With the tested patch there is no lookup line and the created name ends in 8 random hex digits, as in `disp-mgmt-target-140acf41` in the proof.

## Fix state

The tested patch creates a new disposable on every run, named `disp-mgmt-` plus the first 12 characters of the target and 8 random hex digits, and removes it again when a setup step fails. It also makes the policy helper refuse any management qube that isn't an internal disposable without a network, whatever the caller. qubesd refuses a taken name, so a play for a target whose random name is already in use fails instead of running in the other qube, the scheme of [qubes-mgmt-salt#50][pr50].

The revision for submission keeps the random name and cleanup but drops the policy helper change: with a new disposable on every run, the helper is only ever asked about a qube the plugin itself just created, so the extra check guards nothing on the dom0 path. It awaits end-to-end testing and is unpublished. Only the original patch ran live. Rejecting restored names that start with `disp-mgmt-` in backup restore would cover both stacks, a decision for the maintainers on [qubes-issues#11412][i11412].

## Technical details

| What happens | Code, qubes-ansible `main` `81a852b5` |
|---|---|
| The management qube is found by name, and created only when the name is free | `_start_mgmt_disp_vm()` in `ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py` |
| A running qube under that name is used as it is, and left running afterwards | the same function, `_dispvm_initially_running` |
| The policy helper skips its tag check for dom0 and writes the allow rules | `check_tag()` and `create_policies()` in `qubes-rpc/qubes-ansible-manage-policies` |
| The play archive goes to that qube, and its own `qubes.AnsibleVM` service runs it | `run()` in `qubes_proxy.py`; the service in `/rw/usrlocal/etc/qubes-rpc/` of the qube takes precedence over the template's |
| The restore tool refuses a same-named qube for its own disposable | `qubesadmin/backup/dispvm.py` in qubes-core-admin-client, the check qubes-ansible lacks |

## What was not tested

- A real paranoid restore in the same run: the planted qube was created with `qvm-create`. The [Salt proof][saltproof] shows the restore creating a hidden qube with such a name on Qubes OS 4.3.2.
- A planted qube that is running when the play starts. The source keeps it running after the play.
- The revised patch, end to end.

[proof]: ../../proofs/QubesOS__qubes-ansible__unique-mgmt-dispvm/README.md
[harden]: ../../proofs/QubesOS__qubes-ansible__qubes-proxy-hardening/README.md
[saltproof]: ../../proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md
[notes]: ../../docs/audits/exp-u45-2026-12-14.md
[i11412]: https://github.com/QubesOS/qubes-issues/issues/11412
[pr50]: https://github.com/QubesOS/qubes-mgmt-salt/pull/50

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Claude Opus 5.5, tested patch by Claude Opus 5.5 with Gemini 4 Neon and Gemini 4 Carbon, revised patch by Claude Opus 5.5, text by Claude Fable 5.2.

Written with AI assistance.
