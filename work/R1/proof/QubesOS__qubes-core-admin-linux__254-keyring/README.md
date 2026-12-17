# QubesOS/qubes-core-admin-linux#254: keyring revision, end-to-end record

PR: https://github.com/QubesOS/qubes-core-admin-linux/pull/254 (head before this revision: `fd8c3383`, the lock-only commit).

Revision tested: commit `bd41250882bd7213b620cf16d86a16117a1db14e` on main `f2120f69f8fa`, "dom0-update: verify
packages with the enabled repos' keys" (`0001-dom0-update-verify-packages-with-the-enabled-repos-k.patch` in this
folder). It follows marmarek's review comment on the PR (12 Dec 2026): qubes-dom0-update writes the signing keys of the
repositories enabled for the run to `/var/lib/qubes/updates/keyring.asc` before the download and removes the file after
the packages are received; qubes-receive-updates refuses a transfer while the file is missing, verifies the packages
with its keys only (imported into a temporary RPM database) and holds a lock on it, so one transfer runs at a time.

## Environment

- Nested Qubes OS 4.3.2 lab (QEMU/KVM on an AWS host), KSM on at L0. dom0 kernel 6.18.64-1.qubes.fc41, Xen 4.19.6
  (`xen-hypervisor-4.19.6-7.fc41`), `qubes-core-dom0-4.3.53`, `qubes-core-qrexec-dom0-4.3.15`, `rpm-4.20.1`,
  `dnf5-<public-ip>` (`logs/versions.txt`). All runs in one dom0 boot (`boot_id 099f8b41-1f0b-4333-9dad-c653746d0fc1`).
- dom0's RPM database has the same 5 keys that QubesOS/qubes-issues#11404 found on fresh R4.3 installs: Fedora 41
  (`e99d6ad1`), R4.3 (`7f3fada4`), R4.3 unstable (`9baef944`), R4.3 community templates (`b8d0b898`), devel (`1cbe626c`).
- UpdateVM: `sys-firewall` (disposable from `default-dvm`, template `fedora-44-xfce`, `qubes-core-agent-4.3.48`).

## Builds

`qubes-core-dom0-linux` RPMs built from git in a Fedora 41 container with the same recipe for both trees
(`scripts/build-rpms.sh`, `scripts/rpmb.sh`, `scripts/Containerfile.f41`; RPM sha256 in `logs/built.txt`):

| Build | Source | Version | sha256 of qubes-dom0-update / qubes-receive-updates |
|---|---|---|---|
| stock | Qubes R4.3 repository | 4.3.26-1.fc41 | `1983f3dc` / `7f251b8b` |
| main | `f2120f6` | 4.4.1-1.r1main.fc41 | `0b216784` / `7f251b8b` |
| revision | `bd41250` | 4.4.1-1.r1key.fc41 | `7c0074ba` / `d636c68f` |

main's qubes-receive-updates is byte-identical to the stock one. Each build was installed with `rpm -U`
(`scripts/install-build.sh`, `logs/install-*.log`, `rpm -V` clean). The 4.4.1 builds need `qubes-utils-libs >= 4.3.20`
and `python3-libdnf5`; they were installed first with the stock qubes-dom0-update from current-testing
(`logs/deps-update.log`). A first install attempt before that failed on these dependencies and left 4.3.26 installed;
its runs are not used here.

## Scenarios (`scripts/e2e-keyring.sh`)

For S1 to S4 and S6, the UpdateVM's `/usr/lib/qubes/qubes-download-dom0-updates.sh` is bind-mounted with
`scripts/fake-download.sh`, which sends what the test names instead of running dnf, as a compromised UpdateVM could.
S3 uses `scripts/sender.py` (from the earlier proof of this PR) to send four 16 MiB files and hold the connections open
for 8 s. Test packages (sha256 in the logs): `qubes-rpm-oxide-0.2.9-1.fc41` from r4.3/current (R4.3 key),
`qubes-rpm-oxide-0.2.9-1.1.fc41` from devel/current-testing (devel key), `kernel-latest-devel-6.18.4-1.qubes.2.fc41`
from r4.3/unstable (unstable key).

| Scenario | stock 4.3.26 (`logs/e2e-stock.log`) | main (`logs/e2e-control.log`) | revision (`logs/e2e-revision.log`) |
|---|---|---|---|
| S1: the UpdateVM sends the R4.3-signed package while no qubes-dom0-update runs | accepted, repodata created | same | refused: `No dom0 update in progress` (also after a finished run) |
| S2: during `qubes-dom0-update --clean --downloadonly -y`, the devel-signed package | accepted, dnf downloads it as an upgrade | same | refused: `digests SIGNATURES NOT OK`, exit 1 |
| S3: 4 transfers at once during an update | 4 `qfile-dom0-unpacker`, `FileNotFoundError` tracebacks | same | 1 `qfile-dom0-unpacker`, 3 x `Another update transfer is in progress` |
| S4: the unstable-signed package, without / with `--enablerepo=qubes-dom0-unstable` | accepted / accepted | same | refused / accepted |
| S6: the UpdateVM side fails before sending | not run | not run | exit 1, keyring removed |

Keys in `keyring.asc` while the revision's qubes-dom0-update runs: `7f3fada4` and `e99d6ad1`, plus `9baef944` with
`--enablerepo=qubes-dom0-unstable`.

## Normal use with the revision (real download script)

- S5: `qubes-dom0-update --downloadonly --action=reinstall -y qubes-rpm-oxide`, then `qubes-dom0-update
  --action=reinstall -y qubes-rpm-oxide` (INSTALLTIME changed), then `--check-only` (no keyring created): all exit 0.
  The cached Fedora- and R4.3-signed packages the UpdateVM sent along were accepted (`logs/e2e-revision.log`).
- `qubes-vm-update --show-output --just-print-progress --force-update --targets dom0` as `user`: `dom0 done success`.
  The template has 4.3 agents, so qubes-dom0-update printed "Progress reporting requires updateVM based on a template
  with Qubes 4.4 packages." and used the plain download path (`logs/e2e-revision-gui-path.log`).
- The 4.3 updater GUI's dom0 calls (`qui/updater/progress_page.py`: `sudo qubes-dom0-update --refresh --check-only`,
  then `sudo qubes-dom0-update -y` when it returns 100), run as `user` with a real update available after downgrading
  tzdata through qubes-dom0-update: the check exited 100 listing `tzdata 2025b-1.fc41`, then `-y` downloaded it and
  upgraded tzdata `2024a-9` to `2025b-1`, exit 0 (`logs/e2e-revision-gui-update.log`).
- `keyring.asc` was absent after every run.

## Key selection, container check

`scripts/test-export-repo-keys.sh` runs the revision's `export_repo_keys()` in a Fedora 41 container
(`dnf5-<public-ip>`, same as the lab dom0) against a test `/etc/yum.repos.d` with an enabled repository, a disabled one,
one whose `gpgkey` is an https URL and one with two comma-separated keys, one of them missing
(`logs/key-selection-container.log`):

| Options | keyring.asc | Exit |
|---|---|---|
| none | keys of the enabled repositories (A, D1); warnings for the https and the missing key | 0 |
| `--enablerepo=b` | A, B, D1 | 0 |
| `--disablerepo=a --disablerepo=d` (only the https key left) | not written, `ERROR: cannot find signing keys of the enabled repositories` | 1 |
| `--disablerepo=*` | not written, same error | 1 |

## Code checks

shellcheck: 14 findings on main's qubes-dom0-update and 14 on the revision, none on the new lines. pyflakes: the same
single existing warning (unused `old_umask`) on both versions of qubes-receive-updates.

## Not covered

- Real hardware (nested lab only; nothing in the change depends on timing).
- The progress-reporting path for UpdateVMs with 4.4 agent packages (`qubes-download-dom0-updates-init.sh` and
  `-finish.sh` are not in 4.3 templates). The keyring is created before that path the same way.
- release4.3: the qubes-dom0-update hunk conflicts at its insertion point (release4.3 has no progress-reporting path);
  only main was built and tested.
