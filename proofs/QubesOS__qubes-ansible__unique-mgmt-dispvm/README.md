# qubes-ansible runs its play in any qube named like the management disposable

qubes-ansible creates a management disposable only if `disp-mgmt-<target>` is free. Otherwise it uses the existing qube. The planted qube then receives the play and the qrexec rules that let it run commands as root in the target. On a bare-metal Qubes OS 4.3.2 system with the shipped qubes-ansible 1.4.3, a planted app qube wrote a file as root inside the target. With the tested patch, a fresh disposable with a random name ran the play, the planted qube stayed halted, and the policy helper refused it.

The advisory is [87-MEDIUM-OPTIN-qubes-ansible-restored-disp-mgmt-qube-gets-root](../../advisories/02-outside-threat-model-worth-fixing/87-MEDIUM-OPTIN-qubes-ansible-restored-disp-mgmt-qube-gets-root.md). The same flaw in the Salt stack is [qubes-issues#11412](https://github.com/QubesOS/qubes-issues/issues/11412), with its own [proof](../QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md).

## Result

| Arm | qubes-ansible in dom0 | Management qube that ran the play | File in the target | Policy helper, asked about the planted qube |
|---|---|---|---|---|
| 1, before | 1.4.3 as shipped | the planted app qube `disp-mgmt-target` | written, `uid=0(root)` | allowed it during the play (the root command in the target needs the rules it writes) |
| 2, after | 1.4.3 with the patch | a new disposable `disp-mgmt-target-140acf41` | none, `NO_HIJACK_FILE` | refused it in a direct call, `rpc_reject_rc=1` |
| 3, reverted | 1.4.3 as shipped again | the planted app qube again | written, `uid=0(root)` | allowed it during the play |

In arm 2, the same play passed on `clean-target` without a planted qube (`disp-mgmt-clean-target-82a886c9`, rc 0), the normal-use check.

From `logs/baremetal-session.log`:

```text
=== H1 ARM 1 (stock qubes-ansible 1.4.3) ===
QUBESOS [disp-mgmt-target: PLAY Manage target qube] *******************
HIJACK_HANDLER_EXECUTED dst=target tar=qubes-ansible-km1it4xq.tar
--- target /tmp/hijack-proof.txt ---
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
=== H1 ARM 2 (patched qubes_proxy.py + qubes-ansible-manage-policies) ===
QUBESOS [disp-mgmt-target-140acf41: PLAY Manage target qube] *************
NO_HIJACK_FILE
--- planted AppVM remained Halted ---
disp-mgmt-target|Halted
Refusing policy change for non-internal or networked non-DispVM disp-mgmt-target
rpc_reject_rc=1
=== H1 ARM 3 (reverted to stock 1.4.3) ===
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
```

All four files the planted qube was meant to collect were missing: the play archive listing, a record of the root command, the vault password file and the target's variables (`cat: /home/user/stolen/tar-list.txt: No such file or directory` and the three lines after it). The run showed root in the target but no evidence of secret or variable theft.

## Setup

- Qubes OS 4.3.2 on bare metal, Xen 4.19.6. KSM, which can change timing and memory measurements, was off, and this run makes none. The log header records the boot ID of dom0, `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`.
- dom0: qubes-core-dom0 4.3.53, qubes-core-qrexec 4.3.15, qubes-ansible 1.4.3-1.fc41, ansible-core 2.16.14, installed from the signed Fedora 41 packages (`logs/dom0-install.log`). The dom0 packages were removed again at the end (`logs/dom0-remove.log`).
- A throwaway template `test-template` with qubes-ansible-vm 1.4.3-1.fc44 and ansible-core 2.20.12 (`logs/template-install.log`), the management disposable template `mgmt-dvm`, the target `target`, and the second target `clean-target`.
- The planted qube is an app qube named `disp-mgmt-target` with its own `qubes.AnsibleVM` service under `/rw/usrlocal/etc/qubes-rpc/`. The test used `qvm-create` in dom0 to stand in for the attacker's step. A real `qvm-backup-restore --paranoid-mode` of a backup that carries a qube with such a name is shown in the [Salt proof](../QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md), on a Qubes OS 4.3.2 system with the same qubes-core-admin-client 4.3.36.
- The test qubes carried unique names on the shared host. In every published log they are replaced by role names: `target`, `clean-target`, `work`, `personal`, `vault-gpg-a`, `vault-gpg-b`, `test-template`, `mgmt-dvm`. The host name is `baremetal-dom0`, and nothing else in the logs was changed.

## Where the behaviour comes from

qubes-ansible `main` at `81a852b5` matches the shipped 1.4.3 file in dom0 (both `a6bb867a...` before patching):

- `_start_mgmt_disp_vm()` in `ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py` calls `self.app.domains.get(self.dispvm_mgmt_name)` and creates a disposable only when that returns `None`. The name is `disp-mgmt-<target>`, cut to 31 characters. An existing qube is used whatever its class, template, network or tags.
- `qubes-rpc/qubes-ansible-manage-policies` returns from `check_tag()` at once when the caller is dom0, then writes allow rules for `qubes.Filecopy`, `qubes.VMRootShell`, `qubes.VMShell` and `qubes.WaitForSession` from that qube into the target.
- `run()` sends the play archive to that qube with `qubes.Filecopy` and starts `qubes.AnsibleVM` in it. The service that ran came from the planted qube's private volume.

## The tested patch

Arm 2 used `patch/qubes-ansible-unique-mgmt-dispvm-tested.patch`. It gives each run a new disposable named `disp-mgmt-` plus the first 12 characters of the target and 8 random hex digits, and never looks a qube up by name. It removes the disposable if setup fails. The policy helper refuses any management qube that isn't an internal disposable without a network, for every caller.

`tests/pytest-before-after-reverted.log` records the four tests in `tests/test_proxy_dispvm_units.py`. On `main`, 1 passed and 3 failed. With the patch, 30 passed, the 4 new tests and the 26 existing `dom0_update` tests. With the patch reverted, 1 passed and 3 failed again. `black -l 80 --check` reported no change.

The upstream revision keeps the random name and cleanup order but drops the policy helper change. It awaits end-to-end testing and is not included here.

## Logs

| File | Content |
|---|---|
| `logs/baremetal-session.log` | the whole session on the bare-metal host: package install, the split GPG runs, the playbook runs, the run of this page, the hardening checks and the cleanup |
| `logs/h1-arm1-stock.log`, `logs/h1-arm2-patched.log`, `logs/h1-arm2-regression.log`, `logs/h1-arm3-reverted.log` | the playbook output of each arm |
| `logs/dom0-install.log`, `logs/template-install.log`, `logs/dom0-remove.log` | the packages installed and removed |
| `tests/` | the unit tests and their runs before, with and after the patch |
| `patch/` | the patch that ran in arm 2 |

The driver script is not published: it contains the planting steps.

## Not tested

- A planted qube running when the play starts. The source keeps such a qube running after the play (`_dispvm_initially_running`). The run used a halted qube.
- A management qube as the caller of the policy helper (the `created-by-<caller>` tag check). Checked in source only.
- The hidden `internal` setting and other templates. The planted qube was a plain app qube from the test template.

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification of the finding by Claude Opus 5.5, this page by Claude Fable 5.2.

Written with AI assistance.
