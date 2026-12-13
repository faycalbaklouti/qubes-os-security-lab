# End-to-End Proof: `vmupdate` APT `partial` archive cache permissions (`QubesOS/qubes-issues#10392`)

Official Debian, Whonix, and Kicksecure template builds remove `/var/cache/apt/archives` during build cleanup (`qubes-builder-debian` `09_cleanup.sh`). On the next update through `qubes-vm-update`, `qubes-update-gui`, or `qubesctl state.sls update.qubes-vm`, `APT.upgrade_internal()` recreated `/var/cache/apt/archives/partial` as `0755 root:root` instead of `0700 _apt:root`, causing `pkgAcquire::Run` to fail `_apt` privilege separation (`13: Permission denied`) and download packages unsandboxed as `root`.

`APT._prepare_archive_dir()` now creates `/var/cache/apt/archives` with mode `0755` when missing and sets `/var/cache/apt/archives/partial` to mode `0700` owned by `APT::Sandbox::User` (`_apt:root`) when running as `root`.

## Versions and Environment

- Target issue: `QubesOS/qubes-issues#10392`
- Target repository: `QubesOS/qubes-core-admin-linux`
- PR head commit (`main`): `97f30ff0e2d582b0e1c17caaa0e90b6d57236db0` (base `origin/main` `f2120f69f8fa`)
- Live R4.3.2 RPM build: `qubes-core-dom0-linux-4.3.26-1.patched.fc41.x86_64.rpm` built with `rpmbuild -bb` from `origin/release4.3` (`261db2ec539d`) + clean `git cherry-pick` (`e7dd3776a2`, zero conflicts)
- Live test environment: Qubes OS 4.3.2 nested lab (KSM on at L0; deterministic filesystem permission and APT sandbox behavior, not timing-sensitive), Xen `4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `debian-13-xfce` (`0:4.3.0-202609140233`), `fedora-44-xfce` (`0:4.3.0-202609140233`)
- Stock package (`before`): `qubes-core-dom0-linux-4.3.26-1.fc41.x86_64` (`apt_api.py` sha256 `f412a2e5411b998c7776600ed09ef0011a0aaa84d29ddb22a41250a6799bc95e`, `rpm -V` clean)
- Patched package (`after`): `qubes-core-dom0-linux-4.3.26-1.patched.fc41.x86_64` (`apt_api.py` sha256 `dc96ad2e6ac8c2eb8471f2e60471036c146ece1268ce64bc550e9bd0a1e20451`, `rpm -V` clean)

## Before vs. After Results

| Scenario | Stock `4.3.26-1.fc41` | Patched `4.3.26-1.patched.fc41` |
|---|---|---|
| Update `debian-13-test` (`libunbound8`, `python3-unbound` `1.26.2 -> 1.26.3`) with `/var/cache/apt/archives` absent (`09_cleanup.sh` state) | Prints `W:Download is performed unsandboxed as root as file '/var/cache/apt/archives/partial/libunbound8_1.26.3-0+deb13u1_amd64.deb' couldn't be accessed by user '_apt'. - pkgAcquire::Run (13: Permission denied)` ([before-run.log](before-run.log)) | Upgrades both packages cleanly with zero `Permission denied` or unsandboxed-download warning; `archives` is `0755 root:root` and `archives/partial` is `0700 _apt:root` ([after-run.log](after-run.log)) |
| Second run on `debian-13-test` (`--signal-no-updates`) | N/A | Returns `debian-13-test done no_updates` (`EXIT_CODE=100`), zero warnings ([regression-run.log](regression-run.log)) |
| Fedora 44 DNF5 template update regression (`fedora-44-test`) | N/A | Returns `fedora-44-test done no_updates` (`EXIT_CODE=100`) ([regression-run.log](regression-run.log)) |
| Unit & CI suite on `main` (`97f30ff0e2d5`) | 2 new regression tests fail on unpatched `main` | `47 passed` in `vmupdate/tests`, 100% patch coverage on `_prepare_archive_dir()`, `black -l80 --check` clean, `pylint 10.00/10`, `mypy` clean ([unit-ci.log](unit-ci.log)) |

## Key Verbatim Lines

Before (`before-run.log`):

```text
debian-13-test:out: Fetching 2 packages [871.79 KiB]
debian-13-test:out: Fetched.
debian-13-test:err: /usr/lib/python3/dist-packages/apt/cache.py:410: Warning: W:Download is performed unsandboxed as root as file '/var/cache/apt/archives/partial/libunbound8_1.26.3-0+deb13u1_amd64.deb' couldn't be accessed by user '_apt'. - pkgAcquire::Run (13: Permission denied)
debian-13-test:err:   res = fetcher.run()
```

After (`after-run.log`):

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

## Raw Logs

- [before-run.log](before-run.log)
- [after-run.log](after-run.log)
- [regression-run.log](regression-run.log)
- [unit-ci.log](unit-ci.log)

## Untested Scope

Not tested on bare-metal hardware or Ubuntu-derived templates; Ubuntu and Whonix use the same `APT::Sandbox::User` (`_apt`) mechanism in `libapt-pkg`.
