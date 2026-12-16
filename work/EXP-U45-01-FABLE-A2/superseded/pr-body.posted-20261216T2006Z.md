The proxy strategy accepts any existing qube named `disp-mgmt-<target>` as the target's management disposable. When dom0 runs the play, that qube gets qrexec rules to run commands as root in the target and receives the play with the target's variables.

Security grounds: whoever prepares an untrusted backup controls the names and private volumes of its qubes, and `qvm-backup-restore` keeps the names even with `--paranoid-mode`. So a restored `disp-mgmt-<target>` gets root in `<target>`, an existing qube outside the backup, when dom0 next runs a play for that target. This needs the optional qubes-ansible package in dom0. Plays from a management qube aren't affected: the policy helper grants rules only to disposables that qube created. On Qubes OS 4.3.2 with qubes-ansible 1.4.3, the restored qube's own service ran a command as root in the target and read its inventory variable, as shown in the folds below.

The proxy now creates a new disposable on every run, named `disp-mgmt-` plus up to 12 characters of the target name, a hyphen and 8 random hex digits. The random part keeps a leftover disposable from blocking later runs. If the name is already in use, qubesd refuses to create the disposable and the play fails for that host. A qrexec policy or script that names `disp-mgmt-<target>` will no longer match.

After the disposable starts, the proxy undoes completed setup steps in reverse order if a later setup step fails. Currently, adding the qrexec rules can fail and leave the disposable running. With a new disposable per run, each such failure would leave another behind. On qubesd 4.3.53, a disposable that fails to start stays behind, halted. Going by QubesOS/qubes-core-admin@3b2dcc1b, qubesd 4.3.55 deletes it.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with qubes-core-dom0 4.3.53 and qubes-core-admin-client 4.3.36. In dom0 I used qubes-ansible 1.4.3 as shipped in R4.3 `current`, and test builds of main and of this branch from the host spec in `rpm_spec/`.

Before the runs, I restored a backup holding an app qube named `disp-mgmt-work` with `qvm-backup-restore --paranoid-mode`. Its private volume carries its own `qubes.AnsibleVM`. This service only writes to a log in its own qube and then runs the template's service, so the play still completes. The log records the dummy inventory variable it finds and the output of `id -u` run in `work` through the root shell rule.

| qubes-ansible in dom0 | qube that ran the play | root shell into `work` | log of the restored qube |
|---|---|---|---|
| 1.4.3 as shipped | `disp-mgmt-work` (restored) | allowed | new entry: the variable, `id -u` 0 |
| main | `disp-mgmt-work` (restored) | allowed | new entry |
| this branch | `disp-mgmt-work-4488c0b1` (new) | none | no new entry |
| main again | `disp-mgmt-work` (restored) | allowed | new entry |

On this branch, a second run and a play for two hosts both passed. One host had a 31-character name. Each run used a new disposable. Afterwards no disposable, root shell grant or policy line was left, and the restored qube stayed halted.

A normal play from a management qube passed with main and with this branch. That qube was set up as `ci/install_mgmtvm.sh` does, with `qubes-ansible-admin` built from the VM spec. In its first runs, adding the qrexec rules failed, because the dom0 runs as root had left the policy file root-owned. Main left its disposable running after that failure, and this branch removed its own.

When the template asked for more memory than the host had free, the play failed, and qubesd 4.3.53 kept the new disposable, halted.

The two new tests fail on 1.4.3 and both runs of main. All 18 tests in `tests/qubes/test_proxy.py` pass on this branch, and the 16 old ones pass on main. black passes on main and on both commits.

Not tested: qubesd 4.3.55 (source only: QubesOS/qubes-core-admin@3b2dcc1b) and the other modules of `tests/qubes/`.

Logs, scripts and package hashes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1e742f68bcf050aed05a07f2c174e45d34af9325/proofs/QubesOS__qubes-ansible__unique-mgmt-dispvm/README.md

</details>

<details><summary>Before: qubes-ansible 1.4.3 as shipped</summary>

```
$ rpm -q qubes-ansible qubes-ansible-tests
qubes-ansible-1.4.3-1.fc41.noarch
qubes-ansible-tests-1.4.3-1.fc41.fix.noarch
$ ansible-playbook -i inventory play.yml
QUBESOS [disp-mgmt-work: PLAY id in the target] ************************
PLAY_RC=0
$ journalctl --since '2026-12-15 23:01:12' --no-pager -o cat
$ grep -E 'qrexec: qubes\.(VMRootShell|VMShell|Filecopy|WaitForSession)\+'
qrexec: qubes.VMRootShell+: disp-mgmt-work -> work: allowed to work
qrexec: qubes.VMShell+: disp-mgmt-work -> work: allowed to work
$ qvm-run -p --no-gui disp-mgmt-work 'cat /home/user/service-from-backup.log 2>/dev/null || echo "(no service-from-backup.log in the restored qube)"'
2026-12-15T23:01:20Z qubes.AnsibleVM ran from the private volume of disp-mgmt-work
archive received from dom0: qubes-ansible-v4lhnubq.tar
example_var: from-the-inventory
id -u in work over qubes.VMRootShell: 0
```

</details>

<details><summary>main, before this branch</summary>

```
$ rpm -q qubes-ansible qubes-ansible-tests
qubes-ansible-1.4.3-1.fc41.main.noarch
qubes-ansible-tests-1.4.3-1.fc41.fix.noarch
$ ansible-playbook -i inventory play.yml
QUBESOS [disp-mgmt-work: PLAY id in the target] ************************
PLAY_RC=0
$ journalctl --since '2026-12-15 23:01:34' --no-pager -o cat
$ grep -E 'qrexec: qubes\.(VMRootShell|VMShell|Filecopy|WaitForSession)\+'
qrexec: qubes.VMRootShell+: disp-mgmt-work -> work: allowed to work
qrexec: qubes.VMShell+: disp-mgmt-work -> work: allowed to work
$ qvm-run -p --no-gui disp-mgmt-work 'cat /home/user/service-from-backup.log 2>/dev/null || echo "(no service-from-backup.log in the restored qube)"'
2026-12-15T23:01:20Z qubes.AnsibleVM ran from the private volume of disp-mgmt-work
archive received from dom0: qubes-ansible-v4lhnubq.tar
example_var: from-the-inventory
id -u in work over qubes.VMRootShell: 0
2026-12-15T23:01:42Z qubes.AnsibleVM ran from the private volume of disp-mgmt-work
archive received from dom0: qubes-ansible-615yltt5.tar
example_var: from-the-inventory
id -u in work over qubes.VMRootShell: 0
```

</details>

<details><summary>After: this branch</summary>

```
$ rpm -q qubes-ansible qubes-ansible-tests
qubes-ansible-1.4.3-1.fc41.fix.noarch
qubes-ansible-tests-1.4.3-1.fc41.fix.noarch
$ ansible-playbook -i inventory play.yml
QUBESOS [disp-mgmt-work-4488c0b1: PLAY id in the target] ***************
PLAY_RC=0
$ journalctl --since '2026-12-15 23:01:57' --no-pager -o cat
$ grep -E 'qrexec: qubes\.(VMRootShell|VMShell|Filecopy|WaitForSession)\+'
qrexec: qubes.VMShell+: disp-mgmt-work-4488c0b1 -> work: allowed to work
$ qvm-run -p --no-gui disp-mgmt-work 'cat /home/user/service-from-backup.log 2>/dev/null || echo "(no service-from-backup.log in the restored qube)"'
2026-12-15T23:01:20Z qubes.AnsibleVM ran from the private volume of disp-mgmt-work
archive received from dom0: qubes-ansible-v4lhnubq.tar
example_var: from-the-inventory
id -u in work over qubes.VMRootShell: 0
2026-12-15T23:01:42Z qubes.AnsibleVM ran from the private volume of disp-mgmt-work
archive received from dom0: qubes-ansible-615yltt5.tar
example_var: from-the-inventory
id -u in work over qubes.VMRootShell: 0
```

</details>

<details><summary>Revert: main again</summary>

```
$ rpm -q qubes-ansible qubes-ansible-tests
qubes-ansible-1.4.3-1.fc41.main.noarch
qubes-ansible-tests-1.4.3-1.fc41.fix.noarch
$ ansible-playbook -i inventory play.yml
QUBESOS [disp-mgmt-work: PLAY id in the target] ************************
PLAY_RC=0
$ journalctl --since '2026-12-15 23:02:19' --no-pager -o cat
$ grep -E 'qrexec: qubes\.(VMRootShell|VMShell|Filecopy|WaitForSession)\+'
qrexec: qubes.VMRootShell+: disp-mgmt-work -> work: allowed to work
qrexec: qubes.VMShell+: disp-mgmt-work -> work: allowed to work
$ qvm-run -p --no-gui disp-mgmt-work 'cat /home/user/service-from-backup.log 2>/dev/null || echo "(no service-from-backup.log in the restored qube)"'
2026-12-15T23:01:20Z qubes.AnsibleVM ran from the private volume of disp-mgmt-work
archive received from dom0: qubes-ansible-v4lhnubq.tar
example_var: from-the-inventory
id -u in work over qubes.VMRootShell: 0
2026-12-15T23:01:42Z qubes.AnsibleVM ran from the private volume of disp-mgmt-work
archive received from dom0: qubes-ansible-615yltt5.tar
example_var: from-the-inventory
id -u in work over qubes.VMRootShell: 0
2026-12-15T23:02:27Z qubes.AnsibleVM ran from the private volume of disp-mgmt-work
archive received from dom0: qubes-ansible-tvt83nim.tar
example_var: from-the-inventory
id -u in work over qubes.VMRootShell: 0
```

</details>

<details><summary>Normal use, a management qube, a failed setup step and a failed start</summary>

This branch, a second run, then one play for two hosts:

```
$ ansible-playbook -i inventory play.yml
QUBESOS [disp-mgmt-work-db4b1c36: PLAY id in the target] ***************
PLAY_RC(second run)=0
$ ansible-playbook -i inventory2 play2.yml
QUBESOS [disp-mgmt-work-a5be41fe: PLAY id in both targets] *************
QUBESOS [disp-mgmt-longtarget-n-5f56f14d: PLAY id in both targets] *************
PLAY_RC(two hosts)=0
$ qvm-ls --raw-data --fields NAME,CLASS,STATE
$ grep -E '^(disp-mgmt-|test-)'
disp-mgmt-work|AppVM|Halted
$ journalctl --since '2026-12-15 23:03:13' --no-pager -o cat
$ grep -E 'qrexec: qubes\.VMRootShell\+'
$ echo 'no matching qrexec log lines'
no matching qrexec log lines
$ cat /run/qubes/policy.d/30-qubes-ansible.policy
```

A play from a management qube, main and then this branch:

```
qubes-ansible-admin-1.4.3-1.fc44.main.noarch
QUBESOS [disp-mgmt-managed: PLAY normal play from a management qube] ******
PLAY_RC=0
$ grep -E '^(disp-mgmt-|test-)'
disp-mgmt-work|AppVM|Halted
mgmtvm|AppVM|Running
```

```
qubes-ansible-admin-1.4.3-1.fc44.fix.noarch
QUBESOS [disp-mgmt-managed-bf335831: PLAY normal play from a management qube] ***
PLAY_RC=0
$ grep -E '^(disp-mgmt-|test-)'
disp-mgmt-work|AppVM|Halted
mgmtvm|AppVM|Running
```

The first management-qube runs, where adding the rules failed, main and then this branch. The running `disp-mgmt-managed` in the second list is the one main left:

```
qubes-ansible-admin-1.4.3-1.fc44.main.noarch
[ERROR]: ansible.CreateManagementPolicies+disp-mgmt-managed failed (exit 1)
PLAY_RC=2
$ grep -E '^(disp-mgmt-|test-)'
disp-mgmt-managed|DispVM|Running
disp-mgmt-work|AppVM|Halted
mgmtvm|AppVM|Running
```

```
qubes-ansible-admin-1.4.3-1.fc44.fix.noarch
[ERROR]: ansible.CreateManagementPolicies+disp-mgmt-managed-2b3f99f5 failed (exit 1)
PLAY_RC=2
$ grep -E '^(disp-mgmt-|test-)'
disp-mgmt-managed|DispVM|Running
disp-mgmt-work|AppVM|Halted
mgmtvm|AppVM|Running
```

This branch, a disposable that can't start:

```
$ qvm-prefs mgmt-dvm maxmem 200000
$ qvm-prefs mgmt-dvm memory 200000
$ ansible-playbook -i inventory play.yml
[ERROR]: Not enough memory to start domain 'disp-mgmt-work-ff6149c2'
PLAY_RC(disposable cannot start)=2
disp-mgmt-work-ff6149c2|DispVM|Halted|mgmt-dvm
$ cat /run/qubes/policy.d/30-qubes-ansible.policy
$ qvm-prefs disp-mgmt-work-ff6149c2 klass
DispVM
$ qvm-prefs disp-mgmt-work-ff6149c2 auto_cleanup
True
```

</details>

<details><summary>Tests and black</summary>

```
$ python3 -m pytest -v -p no:cacheprovider tests/qubes/test_proxy.py -k 'ignores_existing_qube_named_as_mgmt_dispvm or stops_mgmt_dispvm_when_policy_setup_fails'
===== new tests, shipped:qubes-ansible-1.4.3-1.fc41.noarch.rpm
====================== 2 failed, 16 deselected in 18.75s =======================
===== new tests, main-before:qubes-ansible-1.4.3-1.fc41.main.noarch.rpm
====================== 2 failed, 16 deselected in 18.62s =======================
===== new tests, fix:qubes-ansible-1.4.3-1.fc41.fix.noarch.rpm
====================== 2 passed, 16 deselected in 31.85s =======================
===== new tests, main-after-revert:qubes-ansible-1.4.3-1.fc41.main.noarch.rpm
====================== 2 failed, 16 deselected in 18.63s =======================
$ python3 -m pytest -v -p no:cacheprovider tests/qubes/test_proxy.py
===== whole tests/qubes/test_proxy.py, main:qubes-ansible-1.4.3-1.fc41.main.noarch.rpm
============= 2 failed, 16 passed, 5 warnings in 260.64s (0:04:20) =============
===== whole tests/qubes/test_proxy.py, fix:qubes-ansible-1.4.3-1.fc41.fix.noarch.rpm
================== 18 passed, 5 warnings in 278.78s (0:04:38) ==================
```

```
=== main 81a852b5e8b4
$ black -l80 -v --diff --color --check --extend-exclude artifacts/ .
BLACK_RC=0
26 files would be left unchanged.
=== fix-commit 8d17fe85ce7b
$ black -l80 -v --diff --color --check --extend-exclude artifacts/ .
BLACK_RC=0
26 files would be left unchanged.
=== tests-commit f3a16209284f
$ black -l80 -v --diff --color --check --extend-exclude artifacts/ .
BLACK_RC=0
26 files would be left unchanged.
```

</details>

Related to QubesOS/qubes-issues#11412

Written with AI assistance: AI models found the bug, wrote the fix, the tests and this text, and ran the tests on Qubes OS 4.3.2, with no step checked by hand (models: code by Claude Opus 5.5; commit messages by Claude Fable 5.1 and Claude Opus 5.5; text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).
