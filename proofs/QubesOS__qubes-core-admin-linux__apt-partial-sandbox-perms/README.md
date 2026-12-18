# vmupdate recreates the APT partial directory with the wrong owner (QubesOS/qubes-issues#10392)

In a Debian-based template whose APT archive directory is missing, the Qubes updater recreated the download directory with the wrong owner and mode. It created `/var/cache/apt/archives/partial` as `0755 root:root` instead of `0700 _apt:root`. APT then can't drop to its `_apt` user for the download: `pkgAcquire::Run` fails with `13: Permission denied`, and the packages are downloaded unsandboxed as `root`. In a run on Qubes OS 4.3.2 with a Debian 13 template, the patched updater created the directory with the right owner and mode, and the update ran without the warning.

The official Debian, Whonix and Kicksecure template builds remove `/var/cache/apt/archives` during build cleanup (`qubes-builder-debian` `09_cleanup.sh`). The next update through `qubes-vm-update`, `qubes-update-gui` or `qubesctl state.sls update.qubes-vm` then recreates it, in `APT.upgrade_internal()`. The test reproduced that state on a clone of `debian-13-xfce` by removing the directory.

The report is [QubesOS/qubes-issues#10392](https://github.com/QubesOS/qubes-issues/issues/10392), filed by a user. The fix is commit `97f30ff0e2d582b0e1c17caaa0e90b6d57236db0` for QubesOS/qubes-core-admin-linux, on `origin/main` `f2120f69f8fa`. It was not sent upstream: on 13 December 2026 it was held while five pull requests of the audit waited for review in that repository, and since 14 December 2026 the audit sends no non-security changes upstream. The patch itself is not in this folder.

Raw logs: [`before-run.log`](before-run.log), [`after-run.log`](after-run.log), [`regression-run.log`](regression-run.log) and [`unit-ci.log`](unit-ci.log).

## What the fix does

`APT._prepare_archive_dir()` now creates `/var/cache/apt/archives` with mode `0755` when it is missing. When running as `root`, it sets `/var/cache/apt/archives/partial` to mode `0700`, owned by `APT::Sandbox::User` (`_apt:root`).

## Result

| Scenario | Stock | Patched |
|---|---|---|
| update of the Debian 13 test template, with the archive directory absent | the warning below | both packages upgraded, no warning |
| second run on the Debian 13 template, with `--signal-no-updates` | not run | no updates |
| update of a Fedora 44 test template (DNF5) | not run | no updates |
| unit tests and CI on `main` | the 2 new tests fail | 47 passed |

Stock is 4.3.26-1 and patched is 4.3.26-1.patched.

The run upgrades `libunbound8` and `python3-unbound` from 1.26.2 to 1.26.3 ([`before-run.log`](before-run.log), [`after-run.log`](after-run.log)). With the patch it prints no `Permission denied` and no warning about an unsandboxed download, and afterwards `archives` is `0755 root:root` and `archives/partial` is `0700 _apt:root`. The two regression runs return `done no_updates` with `EXIT_CODE=100` and no warnings ([`regression-run.log`](regression-run.log)). For `main` at `97f30ff0e2d5` the CI suite gives `47 passed` in `vmupdate/tests`, 100% patch coverage on `_prepare_archive_dir()`, `black -l80 --check` clean, `pylint` 10.00/10 and `mypy` clean ([`unit-ci.log`](unit-ci.log)).

Stock, from [`before-run.log`](before-run.log):

```text
debian-13-test:out: Fetching 2 packages [871.79 KiB]
debian-13-test:out: Fetched.
debian-13-test:err: /usr/lib/python3/dist-packages/apt/cache.py:410: Warning: W:Download is performed unsandboxed as root as file '/var/cache/apt/archives/partial/libunbound8_1.26.3-0+deb13u1_amd64.deb' couldn't be accessed by user '_apt'. - pkgAcquire::Run (13: Permission denied)
debian-13-test:err:   res = fetcher.run()
```

With the patch, from [`after-run.log`](after-run.log):

```text
debian-13-test:out: Fetching 2 packages [871.79 KiB]
debian-13-test updating 4.0
debian-13-test updating 38.68
debian-13-test updating 38.68
debian-13-test updating 52.0
debian-13-test:out: Fetched.
debian-13-test:out: Updating packages.
...
drwxr-xr-x 755 root:root /var/cache/apt/archives
drwx------ 700 _apt:root /var/cache/apt/archives/partial
libunbound8:amd64	1.26.3-0+deb13u1
python3-unbound	1.26.3-0+deb13u1
```

## Environment

| Item | Version |
|---|---|
| Qubes OS | 4.3.2, as a KVM guest |
| Xen | 4.19.6 |
| dom0 kernel | 6.18.64-1.qubes.fc41.x86_64 |
| `qubes-core-dom0` | 4.3.53-1.fc41.noarch |

KSM was on in the outer host, and timing doesn't matter, because the test checks file permissions and the APT sandbox. The templates were `debian-13-xfce` and `fedora-44-xfce`, both at version `0:4.3.0-202609140233`.

The stock package is `qubes-core-dom0-linux-4.3.26-1.fc41.x86_64`, with `apt_api.py` sha256 `f412a2e5411b998c7776600ed09ef0011a0aaa84d29ddb22a41250a6799bc95e` and `rpm -V` clean. The patched one, `qubes-core-dom0-linux-4.3.26-1.patched.fc41.x86_64`, has `apt_api.py` sha256 `dc96ad2e6ac8c2eb8471f2e60471036c146ece1268ce64bc550e9bd0a1e20451`, with `rpm -V` clean. It was built with `rpmbuild -bb` from `origin/release4.3` at `261db2ec539d`, plus the fix `e7dd3776a2`, cherry-picked with no conflicts.

## Not covered

Not tested on bare-metal hardware or with Ubuntu-derived templates. Ubuntu and Whonix use the same `APT::Sandbox::User` (`_apt`) mechanism in `libapt-pkg`.

## Files

| File | What it holds |
|---|---|
| [before-run.log](before-run.log) | the update with the stock package |
| [after-run.log](after-run.log) | the update with the patched package, and the permissions afterwards |
| [regression-run.log](regression-run.log) | the second Debian run and the Fedora 44 run |
| [unit-ci.log](unit-ci.log) | the unit tests, coverage, `black`, `mypy` and `pylint` |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
