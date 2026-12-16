# qubes-ansible: the proxy strategy runs plays in an existing `disp-mgmt-<target>` qube

The proxy strategy of qubes-ansible runs a play in any existing qube named `disp-mgmt-<target>`, as if it were the target's management disposable. When dom0 runs the play, that qube gets qrexec rules to run commands as root in the target and receives the play with the target's variables. Whoever prepares an untrusted backup controls the names and private volumes of its qubes, and `qvm-backup-restore` keeps the names even in paranoid mode. So a restored qube with that name gets root in the target, a qube outside the backup. The runs below showed this with qubes-ansible 1.4.3 and with main. They also showed that the pull request stops it: the proxy then creates a new disposable with a random suffix on every run and never uses an existing qube.

The tested branch has two commits on main `81a852b5`: the fix `825bc805` and its tests `23a74686`. Its tree is `556e3130`. The test packages of the branch were built from commit `4812a535`, which has the same tree. Both commits are in `patches/`.

## Result

Before these runs, a backup holding an app qube named `disp-mgmt-work` was restored in paranoid mode. The private volume of that qube carries its own `qubes.AnsibleVM` service. This service only writes to a log in its own qube. It records the dummy inventory variable it finds in the archive and the output of `id -u` run in `work` through the root shell service. Then it runs the template's service, so the play still completes. No file in `work` changes.

The same play then ran four times from dom0, in this order:

| qubes-ansible in dom0 | sha256 of `qubes_proxy.py` | qube that ran the play | root shell into `work` | log of the restored qube |
|---|---|---|---|---|
| 1.4.3 as shipped | `a6bb867a` | `disp-mgmt-work` (restored) | allowed | new entry: `example_var: from-the-inventory`, `id -u ...: 0` |
| main | `6c50b54c` | `disp-mgmt-work` (restored) | allowed | new entry, same values |
| this branch | `153ef66d` | `disp-mgmt-work-4488c0b1` (new) | none | no new entry |
| main again | `6c50b54c` | `disp-mgmt-work` (restored) | allowed | new entry, same values |

The four runs are in `logs/arm-shipped.log`, `logs/arm-main-before.log`, `logs/arm-fix.log` and `logs/arm-main-after.log`. The restore is in `logs/restore.log`. It ran with `--paranoid-mode` and ended with `RESTORE_RC=0`, and the qube came back as an AppVM tagged `created-by-disp-backup-restore`.

## What ran

- Qubes OS 4.3.2 on bare metal with Xen 4.19.6, dom0 kernel 6.18.66, qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36 and qubes-core-qrexec 4.3.15. The versions are in `logs/baseline/versions.txt`. Kernel samepage merging was off, and nothing here depends on timing or memory accounting.
- In dom0, qubes-ansible 1.4.3 came as shipped in the R4.3 `current` repository, with its signature checked by `rpm -K` in `logs/dom0-install.log`. The test builds of main and of this branch came from `rpm_spec/qubes-ansible-host.spec.in`, built in a Fedora 41 container by the scripts in `build/`. Their release suffixes `.main` and `.fix` tell them apart. Ansible 9.13 and ansible-core 2.16.14 came from Fedora 41. The package hashes are in `logs/rpm-sha256.txt`.
- The qubes are named by role. `work` is the target. `mgmt-dvm` is the management disposable template, an app qube on `fedora-44-mgmt`. That template is a clone of fedora-44-xfce with Ansible from Fedora 44 and with qubes-ansible 1.4.3 and qubes-ansible-vm 1.4.3 from R4.3 `current`, signatures checked in `logs/template-retry.log`. `disp-mgmt-work` is the restored qube on the same template, and `backups` holds the backup file. `mgmtvm` and `managed` are the management qube and its target.
- The scripts ran as root in dom0, in the order of their file names. On this host dom0's hostname isn't `dom0`, and the paranoid restore builds the paths of the files it hands to its disposable from that name. So the restore ran in its own UTS namespace with the hostname `dom0`, as `05b-restore.sh` shows.

## Normal use

These runs used this branch and are in `logs/fix-extra.log`:

- A second run of the same play ran in a new disposable, `disp-mgmt-work-db4b1c36`.
- One play for two hosts ran in `disp-mgmt-work-a5be41fe` and, for the target with a 31-character name, in `disp-mgmt-longtarget-n-5f56f14d`. That name has 31 characters too.
- After these runs no new disposable, root shell grant or policy line was left, and the restored qube stayed halted.

A normal play also ran from a management qube set up as `ci/install_mgmtvm.sh` does. There, `qubes-ansible-admin` was built from `rpm_spec/qubes-ansible.spec.in` for main and for this branch. The play passed on main in `disp-mgmt-managed` and on this branch in `disp-mgmt-managed-bf335831`. The policy helper created and removed the rules, and no disposable was left. The logs are `logs/mgmt-main.log` and `logs/mgmt-fix.log`.

## Cleanup after a failed setup step

The first management-qube runs failed while adding the qrexec rules. The earlier dom0 plays had run as root and left an empty root-owned policy file in `/run/qubes/policy.d`, and the helper couldn't append to it, as `logs/mgmt-retry-prep.log` shows. After that failure, main left its disposable running, and this branch removed its own:

```
main:        disp-mgmt-managed|DispVM|Running
this branch: (no disp-mgmt-managed-2b3f99f5 left)
```

These two runs are in `logs/mgmt-main.policy-setup-failed.log` and `logs/mgmt-fix.policy-setup-failed.log`. The policy file was then removed, and the management runs above were repeated.

## A disposable that can't start

With this branch, the management disposable template was set to more memory than the host had free. The play failed with `QubesMemoryError` and no qrexec rule was left. But qubesd 4.3.53 kept `disp-mgmt-work-ff6149c2`, halted and with `auto_cleanup` set. This run is in `logs/fix-extra.log`. QubesOS/qubes-core-admin@3b2dcc1b, first released in 4.3.55, deletes such a disposable when its start fails. That version wasn't run here.

## Tests

The tests ran in dom0 with `management_dispvm` set to `mgmt-dvm` for the test runs only, as `logs/tests.log` shows:

| | 1.4.3 | main | this branch | main again |
|---|---|---|---|---|
| the two new tests | 2 failed | 2 failed | 2 passed | 2 failed |
| all of `tests/qubes/test_proxy.py` | | 16 passed, the 2 new failed | 18 passed | |

The fix commit alone has the test file of main, and those 16 tests passed with the `qubes_proxy.py` of this branch. `black -l80 -v --diff --color --check --extend-exclude artifacts/ .` passes on main and on both commits of the branch, as `logs/black.log` shows. A second check outside Qubes OS ran black and the second new test on each commit, as `logs/per-commit.log` shows. That test uses no qube. It fails with main plus the tests commit and passes with the branch.

## Not covered

- qubesd 4.3.55. The statement about it comes from the source of QubesOS/qubes-core-admin@3b2dcc1b.
- The other modules of `tests/qubes/`, in dom0 and in a management qube.

## The host afterwards

The packages, qubes, policy files and `qubes-prefs` went back to their state before the run. `rpm -qa` and `rpm -Va` equal the baseline, and `/etc/ansible` is gone as before. The policy files and `qubes-prefs` equal the baseline too. The checks are in `logs/revert.log` and `logs/mgmt-teardown.log`, and the baseline is in `logs/baseline/`.

## Files

- The numbered scripts with `env.sh`, `prefs.sh`, `guid-for.sh`, `inside-template.sh` and `service-from-backup.sh` are the scripts as they ran, with qube names mapped to roles.
- `play/` and `play-mgmt/` hold the plays and inventories.
- `logs/` holds the output of each script. `logs/baseline/` and the `logs/final-*` files hold the host state before and after.
- `logs/earlier-tries/` holds runs that were repeated. `backup-restore.log` called the restore with an empty backup location, which failed with `Backup source registration failed - got invalid id`. `restore.first-backup.log` and `arm-shipped.first-try.log` used a first backup whose service left its log empty, so the service was changed and the backup made again. `template.log` stopped on a missing dependency and was rerun as `logs/template-retry.log`. `mgmt-teardown.first-try.log` stopped because `managed` was still running.
- `build/` holds the container scripts and logs that built the test packages.
- `patches/` holds the two commits of the pull request.

## Models

Models used: finding the bug by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5; checking the finding by Claude Opus 5.5, Claude Fable 5.2 and GPT 6.3 Astra; fix and tests by Claude Opus 5.5; commit messages by Claude Fable 5.1 and Claude Opus 5.5; test runs and this page by Claude Opus 5.5, with Claude Fable 5.1 for a first version of the script that built this folder; pull request text by Claude Opus 5.5; reviews of the code and the texts by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, with the last review of the final tree by GPT 6.3 Astra.

Written with AI assistance: AI models found the bug, wrote the fix, the tests and this page, and ran every test above, with no step checked by hand.
