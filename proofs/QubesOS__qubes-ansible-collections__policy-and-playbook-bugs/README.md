# Policy and playbook bugs in the qubesos.setup collection

The Qubes OS Ansible collection has five functional playbook bugs, none of them a security issue. Tests used `qubesos.setup` at `71aa2456` on `main`, built as `qubes-ansible-setup` 0.2.0-1. These non-security findings stay in this tracker because no user has reported them (verdicts in the [audit notes](../../docs/audits/exp-u45-2026-12-14.md)).

| Bug | Shown | Result |
|---|---|---|
| A vault name with an uppercase letter breaks every qrexec call on the host | live, in the virtual machine, before, with the patched file name and after | `qubes.GetRandomizedTime` from `sys-net`: rc 0, then rc 126 with the file in place, rc 0 with the patched file name, rc 126 again with the original name |
| Moving a client to another vault leaves the old vault's allow rule, and `@default` keeps going to the old vault | live, bare metal, split GPG | both policy files present, and `work` listed the keys of the old vault |
| `qubes_u2f.yml` fails on the shipped qubes-ansible 1.4.3 | live, bare metal | `Unsupported parameters for (qubesos.core.qube_facts) module: gather_template_vm` |
| A standalone qube as a vault or client fails the final shutdown play | live, in the virtual machine, the play's task on its own | `Current Qube type is StandaloneVM and cannot be changed to TemplateVM` |
| `qsvc.yml` splits `rc_local_lines` at commas, and the README's command line loses everything after the first space | source, and a live run of the README's command line | the playbook completed with rc 0 and wrote the snippet; what it contains wasn't captured, so the broken text rests on the source |

## 1. An uppercase letter in a vault name breaks every qrexec call

Qubes OS allows uppercase letters in qube names. `split_gpg.yml` and `split_ssh.yml` write the policy file as `/etc/qubes/policy.d/30-split-{gpg,ssh}-<vault>.policy` with the vault name as typed. The qrexec policy loader accepts only lowercase letters, digits, `_`, `.` and `-` in file names under `policy.d`, and it rejects the whole directory when one name fails, so every call on the host is refused until the file is renamed or removed. `qubes-policy-lint` doesn't catch it: it checks the contents, not the names.

The run in the virtual machine (`logs/lab-final-readout.log`, first block), with a call from `sys-net` to dom0 as the probe:

```text
=== Clean 3-arm GetRandomizedTime uppercase check ===
1797261927.946689422
before_rc=0
Request refused
arm1_uc_rc=126
1797261757.504336189
arm2_lc_rc=0
Request refused
arm3_revert_rc=126
1797261723.153567605
restored_rc=0
```

The same log shows why:

```text
Dec 14 15:00:03 dom0 qrexec-policy-daemon[3922]: qrexec.exc.AccessDenied: invalid filename: /etc/qubes/policy.d/30-split-gpg-Vault-GPG.policy
Dec 14 15:00:03 dom0 qrexec-policy-daemon[3922]: qrexec: qubes.GetDate: sys-net -> dom0: denied: invalid filename: /etc/qubes/policy.d/30-split-gpg-Vault-GPG.policy
```

Arm 2 used `patch/lowercase-policy-filename-tested.patch`, which keeps a lowercase name as it is and writes a mixed-case name as the lowercase form plus 8 characters of its SHA-256, so two names that differ only in case get two files. The file became `30-split-gpg-vault-gpg-d3d111de.policy`, lint passed, and the rules inside still name the vault as `Vault-GPG` (`logs/split-gpg/lab-uppercase-patched-render.log`, `logs/split-gpg/lab-uppercase-patched-matrix.txt`).

In `logs/lab-finish.log`, section 2, `qubes.GetDate` returned 126 even at baseline. It shows the daemon error but no change between runs, so the test used `qubes.GetRandomizedTime` instead.

## 2. Moving a client to another vault leaves the old rule

Each playbook updates only the files for vaults named in the current run, one per vault. After `work` is moved from `vault-gpg-a` to `vault-gpg-b`, the file for `vault-gpg-a` still allows `work`, and because it sorts first, `@default` still resolves to `vault-gpg-a`.

Bare metal, `logs/split-gpg/baremetal-move-work-to-vault-b.log` and the session log (`PHASE_B3`): the move returned rc 0, both files remained, and `work` listed the keys of `vault-gpg-a`:

```text
gpg_case2_rc=0
----- /etc/qubes/policy.d/30-split-gpg-vault-gpg-a.policy
qubes.Gpg * work @default allow target=vault-gpg-a
qubes.GpgImportKey * work @default allow target=vault-gpg-a
----- /etc/qubes/policy.d/30-split-gpg-vault-gpg-b.policy
qubes.Gpg * work @default allow target=vault-gpg-b
qubes.GpgImportKey * work @default allow target=vault-gpg-b
--- which vault answers work @default (expected gpg-b, actual shadowed gpg-a) ---
uid:-::::1797258958::1F1FA23D4033A94AA0A4C0975FB6E76FC29D88E8::Vault A Key <vault-a@example.org>::::::::::0:
```

Split SSH uses the same design, but neither move completed in the virtual machine. Both clients were unreachable on the first attempt. On the second, the dom0 package step failed because the update qube couldn't reach the repository (`logs/lab-split-ssh-case1-and-stale.log`, `logs/lab-split-ssh-run.log`). The old file `30-split-ssh-vault-ssh-a.policy` stayed in place and `ssh-work` still listed the key of `vault-ssh-a` after the failed move, so only the source and the failed move support this finding. A rerun for the same vault does revoke: with the agent `extra` dropped from the list, `qubes.SshAgent+extra` went from `ask` to `all denied` (`logs/split-ssh/case3b-matrix.txt`).

## 3. `qubes_u2f.yml` fails on the shipped qubes-ansible

`qubes_u2f.yml` passes `gather_template_vm: true` to `qubesos.core.qube_facts`. The parameter is missing in qubes-ansible 1.4.3 and was added later on `main`. The package requires no minimum `qubes-ansible` version, so installation succeeds but the second play fails. On bare metal with qubes-ansible 1.4.3-1.fc41 (`logs/u2f/baremetal-stock.log`):

```text
fatal: [work -> localhost]: FAILED! => {"changed": false, "msg": "Unsupported parameters for (qubesos.core.qube_facts) module: gather_template_vm. Supported parameters include: name."}
```

The patched collection also failed (`logs/u2f/baremetal-patched-collection.log`), since the missing parameter is in qubes-ansible, not in the collection. The playbook leaves no qrexec policy behind.

## 4. A standalone qube fails the final shutdown play

Template discovery adds non-app qubes, including standalone qubes and named disposables, to the templates group under their own names. The last play then shuts the group down with `qubesos.core.qube` and `klass: TemplateVM`, and the module refuses to treat a standalone qube as a template. The task on its own against a standalone qube, in the virtual machine (`logs/split-ssh/case4-standalone-check.log`):

```text
fatal: [localhost]: FAILED! => {"changed": false, "msg": "Current Qube type is StandaloneVM and cannot be changed to TemplateVM"}
```

The full playbook added `st-client` as its own template, but its log ends before the template play (`logs/split-ssh/case4-standalone.log`).

## 5. `qsvc.yml` splits `rc_local_lines` at commas

`qsvc.yml` turns a string `rc_local_lines` into a list with `split(',')`. The README's own example, `-e 'rc_local_lines=mount /var/lib/docker -o dev,suid,remount 2>/dev/null || true'`, would become three lines. Before that, Ansible's `key=value` parsing of `-e` stops the value at the first space, so the variable holds only `mount`. The playbook ran with the README's command line in the virtual machine and completed with rc 0, writing the snippet (`logs/qsvc/lab-readme-command-line.log`, task "Drop demosvc rc.local.d snippet": changed). The file contents weren't logged, so the exact text rests on the source.

Later qsvc runs in the virtual machine and on bare metal failed in the template with `Could not find the requested service demosvc.service: host`, because the test service had no unit file (`logs/qsvc/lab-run-clean.log`, `logs/qsvc/baremetal-run.log`), so they show nothing about this bug.

## Also seen again

The README's split SSH example with `-e vault=vault -e clients=work,personal` fails the first assertion of `split_ssh.yml`, which wants `vaults` or `vault` plus `client_agents` (`logs/split-ssh/readme-clients-form.log`, rc 2). An earlier audit recorded this in the tracker.

## Setup

- The virtual machine: Qubes OS 4.3.2 under KVM, Xen 4.19.6, qubes-core-dom0 4.3.53, qubes-core-qrexec 4.3.15, qubes-ansible 1.4.3 and ansible-core 2.16.14 in dom0. The template `fedora-44-xfce` has ansible-core 2.20.12 and qubes-ansible-vm 1.4.3. The qubes are `ssh-work`, `ssh-personal`, `vault-ssh-a`, `vault-ssh-b`, `vault_ssh.1`, `vault-gpg-a`, `vault-gpg-b`, `Vault-GPG` and `tpl-test`. The log headers record the boot ID of dom0, `7d2bc330-4258-4091-b649-89b69d795e9c`. KSM, which can change timing and memory measurements, was on in the KVM host, and nothing here measures either.
- Bare metal: the host of the [qubes-ansible proof](../QubesOS__qubes-ansible__unique-mgmt-dispvm/README.md#setup), with the same packages. Its session log is [there](../QubesOS__qubes-ansible__unique-mgmt-dispvm/logs/baremetal-session.log).
- The bare-metal qubes carried unique names on the shared host and are replaced by role names in the logs (`work`, `personal`, `vault-gpg-a`, `vault-gpg-b`, `test-template`). The test service `demosvc` and its directories `demo-a`, `demo-b` and `demo-bind` were renamed the same way. The host names are `baremetal-dom0` and `lab-dom0`, and nothing else in the logs was changed.
- The `*-matrix.txt` files list only the qube pairs the qrexec parser didn't deny when the helper checked each service and pair against the installed policy. Its JSON output, a few hundred kilobytes per run, is not included.

## Also checked, and found as designed

- Single-run policy scoping of `split_ssh.yml`. With `ssh-work` on `vault-ssh-a` and the default agent, only that pair was allowed and every other source, target and agent was denied. `ssh-work` listed the key through the vault (rc 0) and the deny-all file of the package refused `ssh-personal` (`logs/lab-split-ssh-case1-and-stale.log`, `logs/split-ssh/case1-matrix.txt`). With `policy=ask` and the unusual but valid names `vault_ssh.1` and agent `a.b_c-1`, the file held `ask` for exactly the requested pairs (`logs/split-ssh/case3-matrix.txt`).
- `split_ssh.yml` accepts only `allow` or `ask` as the policy action and checks every agent name against `^[A-Za-z0-9][A-Za-z0-9_.-]{0,63}$` before it writes a file. Both playbooks run `qube_facts` on every vault and client name first, which fails for a name that isn't a qube. So a `*`, `@anyvm` or path in a name doesn't reach a policy file.
- `qubes_u2f.yml`, `bind_dirs.yml` and `qsvc.yml` write no qrexec policy. `bind_dirs.yml` ran to completion on bare metal (`logs/bind-dirs/baremetal-run.log`).

## Not tested

- A completed split SSH move between vaults.
- The whole playbook with a standalone qube or a named disposable as a vault or client.
- The written `rc.local.d` file after the README's command line.
- Templates other than Fedora 44.

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Claude Opus 5.5 (source and the finder's logs, not re-run), this page by Claude Fable 5.2.

Written with AI assistance.
