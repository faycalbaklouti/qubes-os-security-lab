# qvm-template follows symlinks from template packages (revised fix for QubesOS/qubes-core-admin-client#546)

Installing a template package can cut a dom0 file to 512 bytes, or copy a dom0 file into the new template. `qvm-template install` unpacks the package with `tar`, which recreates the package's symlinks. The steps that run next follow them. A link at `root.img.part.00` gets its target truncated. A link at `root.img` gets its target imported as the template's root volume. Both happen with the rights of the dom0 user who runs `qvm-template`.

The first version of the fix (PR head 1657a8a) refuses anything but regular files and directories. But it walks the extracted files with `os.walk()`, which skips a directory it can't list. tar keeps directory modes from the package. So a template directory with mode 0300 hides the symlink from the dom0 user, while `truncate` still reaches the file behind it. The revised fix also refuses a package when the walk can't list a directory.

Who can do this: whoever produces a template package the user installs. That is a package signed by an enabled template repository key, or a local package installed with `--nogpgcheck`. A compromised UpdateVM alone can't, because `qvm-template` checks the signature before it extracts anything. The runs below use local packages with `--nogpgcheck`.

## Result

| Package | 4.3.36 and main | PR head 1657a8a | Revised fix |
|---|---|---|---|
| `root.img.part.00` -> file (1856 bytes) | file cut to 512 bytes | refused, file unchanged | refused, file unchanged |
| `root.img` -> file (1 MiB) | template created, its root volume starts with the file | refused, no qube | refused, no qube |
| `root.img.part.00` -> file, in a template directory with mode 0300 | file cut to 512 bytes | file cut to 512 bytes | refused, file unchanged |
| normal package, split `root.img` | 4.3.36: installed, root volume matches the built image | not run | same as 4.3.36 |
| normal package, plain `root.img` | 4.3.36: installed, root volume matches the built image | not run | same as 4.3.36 |

The revised fix gave the same results from a source tree and as rebuilt 4.3.36 packages. After the stock packages went back in, stock cut the file again. For the mode 0300 package, the revised fix prints:

```text
Installing template 't546-hidden-dir'...
Failed to check package '/home/user/t546/rpms/qubes-template-t546-hidden-dir-1.0-1.noarch.rpm': [Errno 13] Permission denied: '/var/tmp/tmp_cpxfrkc/var/lib/qubes/vm-templates/t546-hidden-dir'
ERROR: Failed to extract t546-hidden-dir template
```

## How it was run

The test system is Qubes OS 4.3.2 with Xen 4.19.6, running nested under KVM. KSM is off in dom0 and on in the KVM host. That doesn't matter here, because no result depends on timing or memory.

dom0 has `python3-qubesadmin` 4.3.36-1.fc41, the newest in the r4.3 current and current-testing repositories. The security-testing repository has no newer one.

Every install ran as the dom0 user with `qvm-template install --nogpgcheck --skip-start <package>`. The links in the test packages point at scratch files in `/home/user/t546`. The script recreated them before each install. It touched no other dom0 file and removed the test templates and files afterwards.

The arms ran in this order:

1. Stock 4.3.36, as installed.
2. main at e0746d6, the PR head and the revised fix, each run from a copy of the package source through `PYTHONPATH`.
3. 4.3.36 rebuilt from `release4.3` with the revised fix cherry-picked, installed with `rpm -U`.
4. The signed stock 4.3.36 packages reinstalled, then stock again. Both `rpm -K` and `rpm -V` pass, and the installed code is the 4.3.36 file again.

`build_test_rpms.sh` builds the test packages. The two normal packages follow the layout of qubes-builderv2's `template.spec`, with `template.conf` and the app menu lists.

## Real templates

The new rule refuses none of the real templates. `real_templates.sh` reads the file list of the newest package of each current template in the r4.3 templates-itl and templates-community repositories. There are 18: Debian 12 and 13, Fedora 42 to 44, Kicksecure 18 and Whonix 18. Every entry is a regular file or a directory, and the owner can list every directory: the template directory is `drwxrws---` and the app menu directories are `drwxrwxr-x`.

## Unit tests

The unit runs used the image CI uses: Fedora 45 with Python 3.15.2 and pylint 4.2.0. `test_012_extract_rpm_symlink` runs once per mode of the template directory, 0o755 and 0o300.

| Code under test | as `gitlab-runner`, as CI runs | as root |
|---|---|---|
| `main` e0746d6 | both cases fail | both cases fail |
| revised fix | passes | passes |
| revised fix, change reverted | both cases fail | both cases fail |
| PR head 1657a8a | the 0o300 case fails | passes |

CI's own commands pass the same way on `main` and on the revised fix. The package builds, and pylint rates both 10.00/10. `run-tests` runs 893 tests on `main` and 894 with the fix. Both runs have the same two errors: `test_300_r4_no_space` needs `sudo mount -t tmpfs`, which an unprivileged container doesn't allow.

## Files

- `logs/run.log` is the whole live run, every command with its output.
- `logs/environment.txt` has the versions above and the KSM state.
- `logs/real-templates.log` has the file modes of the 18 real template packages.
- `logs/unit-arms.log` has the unit runs. `logs/ci-job-main.log` and `logs/ci-job-revision.log` have CI's commands.
- `scripts/run_e2e.sh` is the live run.
- `scripts/build_test_rpms.sh` builds the test packages.
- `scripts/unit_arms.sh` and `scripts/ci_job.sh` are the unit and CI runs.
- `scripts/build-client.sh` builds the rebuilt 4.3.36 packages.
- `scripts/real_templates.sh` reads the real templates' file lists.

Models used: finding by Gemini 4 Carbon and Claude Fable 5.2, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by REVIEW_MODELS, text by Claude Opus 5.5.

Written with AI assistance.
