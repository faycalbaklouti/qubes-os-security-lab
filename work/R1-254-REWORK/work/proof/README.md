# QubesOS/qubes-core-admin-linux#254: keyring revision, end-to-end record

PR: https://github.com/QubesOS/qubes-core-admin-linux/pull/254 (head when this was recorded: `fd8c3383`, the
lock-only commit that marmarek reviewed on 12 Dec 2026).

Commit tested: `cda98ad40936f585141cd37eddcd58ad72deab1c` on main `f2120f69f8fa`, "dom0-update: verify packages
with the enabled repos' keys only" (`0001-dom0-update-verify-packages-with-the-enabled-repos-k.patch` in this folder).
It replaces `fd8c3383` and follows marmarek's review comment: qubes-dom0-update writes the signing keys of the
repositories that the UpdateVM's dnf uses for the run to `/var/lib/qubes/updates/keyring.asc` before the download and
removes the file after the packages are received; qubes-receive-updates refuses a transfer while the file is missing,
verifies the packages with its keys only (in a temporary RPM database) and holds a lock on it.

This record replaces the one for an earlier draft of the revision, `bd41250`, which was never pushed
(https://github.com/faycalbaklouti/qubes-os-security-lab/blob/64a5a151e906cba389b9a8b83fc2c156ae0b9aef/proofs/QubesOS__qubes-core-admin-linux__254-keyring/README.md).
That draft built the key list from `--enablerepo` and `--disablerepo` only, while the UpdateVM's dnf also gets
`--releasever`, `--repo`, `--setopt` and other options. With qubes-dist-upgrade's STAGE 2 call
(`qubes-dom0-update ... --action=update --releasever=<next release> qubes-release`) it would have refused the next
release's packages. The runs below include that draft as a separate arm, so the fix is shown against it too.

## How the keys are picked, and why not from the whole option list

qubes-dom0-update passes `UPDATEVM_OPTS`, the list it also sends to the UpdateVM, to a new helper,
`/usr/lib/qubes/qubes-export-repo-keys`. The helper keeps the options that select repositories or set the release or
variables used in `gpgkey` (`--enablerepo`, `--disablerepo`, `--enable-repo`, `--disable-repo`, `--repo`, `--repoid`,
`--releasever`, `--setopt`, `--setvar`), in their order, and runs `dnf --dump-repo-config='*'` on `/etc/yum.repos.d`
with them. It writes the local key files of the enabled repositories to `keyring.asc` with mode 0644.

dnf5 can't take the whole list (`logs/dnf-dump-probe.log`, dnf5 5.2.17 as in dom0 R4.3, and 5.4.9):

- Without a command, `--dump-repo-config` refuses command options: `--allowerasing` and `--skip-broken` give
  `Unknown argument ... (It has to be placed after the command.)`, exit 2. qubes-dist-upgrade passes
  `--best --allowerasing`, and the audio switch `--allowerasing`.
- With the command, dnf5 prints the configuration and then runs the command: in the probe, `downgrade tzdata` and
  `remove foo` went on to resolve their transactions. In dom0 that would run the user's dnf command early.

An option outside the allow-list can only leave a key out (its packages are refused), never add one.

## Environment

- Private nested Qubes OS 4.3.2 lab (QEMU/KVM on an AWS host), KSM on at L0, one dom0 boot for all runs
  (`boot_id dc06f715-8bb8-4f57-afd0-fb617ae0ad11`). dom0 kernel `6.18.64-1.qubes.fc41`, Xen 4.19.6
  (`xen-hypervisor-4.19.6-7.fc41`), `qubes-core-dom0-4.3.53`, `qubes-core-qrexec-dom0-4.3.15`, `rpm-4.20.1`,
  `dnf5-<public-ip>`, `qubes-release-4.3-6` (`logs/versions.txt`). Lab-only settings from the lab's README (`scripts/labfix.sh`): sys-usb
  and sys-whonix not started, qrexec timeout 600 s for sys-net and sys-firewall, and `ethtool -K eth0 sg off` in
  sys-net; HTTPS from sys-firewall then worked (`logs/labfix.log`).
- UpdateVM: `sys-firewall`, a disposable of `default-dvm` (template `fedora-44-xfce`, agent 4.3).
- dom0's RPM database has the five keys of a fresh R4.3 install that QubesOS/qubes-issues#11404 lists (Fedora 41
  `e99d6ad1`, R4.3 `7f3fada4`, R4.3 unstable `9baef944`, R4.3 community templates `b8d0b898`, devel `1cbe626c`),
  plus the stand-in R4.4 key `93717b0f` that `logs/setup.log` imports.
- Preparation with the stock tooling (`logs/setup.log`): `qubes-utils`/`qubes-utils-libs` 4.3.20 and
  `python3-libdnf5` from current-testing, which the 4.4.1 builds need; `qubes-release` was already 4.3-6.

## Builds

`qubes-core-dom0-linux` RPMs built from git in a Fedora 41 container with one recipe for all trees
(`scripts/build-rpms.sh`, `scripts/rpmb.sh`; `logs/BUILT.txt`, `logs/build-hashes.log`), installed with `rpm -U`
(`logs/install-*.log`, `rpm -V` clean each time):

| Build | Source | Version | sha256 of qubes-dom0-update / qubes-receive-updates / qubes-export-repo-keys |
|---|---|---|---|
| stock | R4.3 repository | 4.3.26-1.fc41 | `1983f3dc` / `7f251b8b` / - |
| main | `f2120f6` | 4.4.1-1.r2main.fc41 | `0b216784` / `7f251b8b` / - |
| held draft | `bd41250` | 4.4.1-1.r2bd.fc41 | `7c0074ba` / `d636c68f` / - |
| this commit | `cda98ad` | 4.4.1-1.r2v2.fc41 | `1e6422b7` / `d636c68f` / `bc53ff79` |

main's qubes-receive-updates is byte-identical to stock's, and the draft's to this commit's.

## Stand-in UpdateVM cases: three arms

For these cases the UpdateVM's `/usr/lib/qubes/qubes-download-dom0-updates.sh` is bind-mounted with
`scripts/fake-download.sh`, which sends what the test names instead of running dnf, as a compromised UpdateVM could.
S3 uses `scripts/sender.py` (four 16 MiB transfers held open 8 s). Test packages (`logs/test-packages-download.log`):
`qubes-rpm-oxide-0.2.9-1.fc41` from r4.3/current (R4.3 key), `qubes-rpm-oxide-0.2.9-1.1.fc41` from rdevel/current-testing
(devel key), `kernel-latest-devel-6.18.4-1.qubes.2.fc41` from r4.3/unstable (unstable key), and `qubes-release-4.3-6`
re-signed with the stand-in R4.4 key. The keys in `keyring.asc` during each run are in the logs.

The arms, in the order they ran (`logs/PROGRESS`): stock 4.3.26, main, the held draft, this commit, main again, the
held draft again. In the first main phase only the real-download set ran: a bug in the phase driver
(`install-build.sh` returned 1 when the helper was absent) skipped main's stand-in set, so main's column comes from the
second main phase. The driver bug was fixed before the held draft's phase; it didn't affect any run that is shown.

| The UpdateVM sends | stock 4.3.26 | held draft `bd41250` | this commit | main, after this commit | held draft, after this commit |
|---|---|---|---|---|---|
| S1: the R4.3-signed package, while no update runs | accepted | refused: `No dom0 update in progress` | refused: `No dom0 update in progress` | accepted | refused: `No dom0 update in progress` |
| S2: during `qubes-dom0-update --clean --downloadonly -y`, the devel-signed package | accepted, dnf lists it as an upgrade | refused: `digests SIGNATURES NOT OK` | refused: `digests SIGNATURES NOT OK` | accepted, dnf lists it as an upgrade | refused: `digests SIGNATURES NOT OK` |
| S3: 4 transfers at once | 4 `qfile-dom0-unpacker`, `FileNotFoundError` tracebacks | 1, the other 3: `Another update transfer is in progress` | 1, the other 3: `Another update transfer is in progress` | 4 `qfile-dom0-unpacker`, `FileNotFoundError` tracebacks | 1, the other 3: `Another update transfer is in progress` |
| S4: the unstable-signed package, without / with `--enablerepo=qubes-dom0-unstable` | accepted / accepted | refused / accepted | refused / accepted | accepted / accepted | refused / accepted |
| J1: qubes-dist-upgrade's STAGE 2 call with `--releasever=4.4`, `qubes-release` signed with the stand-in R4.4 key | accepted | refused: keyring `7f3fada4` `e99d6ad1` | accepted: keyring `93717b0f` `e99d6ad1` | accepted | refused |
| J1b: the same package during a plain update | accepted | refused | refused | accepted | refused |
| J2: `--repo=qubes-dom0-unstable`, the unstable-signed package | accepted | refused | accepted: keyring `9baef944` | accepted | refused |
| J3: `--setopt=qubes-dom0-unstable.enabled=1`, the unstable-signed package | accepted | refused | accepted: keyring `7f3fada4` `9baef944` `e99d6ad1` | accepted | refused |
| J4: `--repoid=qubes-dom0-unstable`, the unstable-signed package | accepted | refused | accepted: keyring `9baef944` | accepted | refused |
| U: umask 077, the R4.3-signed package | accepted | refused: keyring mode 600, `PermissionError` | accepted: keyring mode 644 | accepted | refused: keyring mode 600, `PermissionError` |
| S6: the UpdateVM side fails before sending | exit 1 | exit 1 | exit 1, keyring gone (S1 after it: `No dom0 update in progress`) | exit 1 | not run (see below) |

In the last arm, S6 and the closing S1 didn't run: at ~06:08Z the UpdateVM stopped answering qrexec calls (a plain
`qvm-run` timed out; its memory was at the 4000 MB maximum) while qubes-dom0-update was still sending it the
repository files, an unchanged step before any changed code runs. The run was stopped by hand
(`logs/e2e-bd41250-again-fake.log`, last line) and the lab torn down. Both cases had run on the draft in its first arm.

Reading the arms: for the security property (S1, S2, S4 without `--enablerepo`, J1b) the baseline accepts, this
commit refuses, and main installed again accepts again. For the defects of the held draft (J1-J4, U) the draft
refuses, this commit accepts, and the draft installed again refuses again.

## Must keep working: normal use with the real download script

Listed before the runs (PROOF-RULES "Three-arm proof and regression list"); each is run on main and on this commit,
with the real `qubes-download-dom0-updates.sh` in the UpdateVM (`logs/e2e-main-real.log`,
`logs/e2e-rework-real.log`):

| What must keep working | Run | main | this commit |
|---|---|---|---|
| A normal dom0 update the way the 4.3 updater GUI runs it: make an update available (`--action=downgrade -y tzdata`), then as `user` `sudo qubes-dom0-update --refresh --check-only` and `sudo qubes-dom0-update -y` | R1 | downgrade exit 0 (tzdata 2024a-9); check exit 100; `-y` exit 0 (tzdata 2025b-1) | the same; `keyring.asc` held `7f3fada4` `e99d6ad1` during each run and was gone after it |
| Testing repositories: `--enablerepo=qubes-dom0-current-testing --action=reinstall -y qubes-utils` | R2 | exit 0, qubes-utils reinstalled (INSTALLTIME changed) | exit 0, qubes-utils reinstalled (INSTALLTIME changed); `keyring.asc` gone after |
| qubes-dist-upgrade's STAGE 2 call for the running release: `--clean --best --allowerasing -y --action=update --releasever=4.3 qubes-release`, and the same with `--action=reinstall`, so that `qubes-release` is downloaded and received | R3 | update: `Nothing to do`, exit 0; reinstall: `qubes-release` received and reinstalled, exit 0 | the same; `keyring.asc` held `7f3fada4` `e99d6ad1` and was gone after each run |
| Checking for updates: `--check-only` | R4 | exit 0 | exit 0, no `keyring.asc` created (check-only receives nothing) |
| Packages signed by the keys of the enabled repositories, during an update (stand-in cases S4 with `--enablerepo`, J1, J2-J4, U) | stand-in | accepted | accepted |
| A failing UpdateVM (S6): the update stops, nothing stays behind | stand-in | exit 1 | exit 1, `keyring.asc` removed |

## Key selection against the UpdateVM's own dnf (container check)

`scripts/updatevm-equivalence.sh` (`logs/updatevm-equivalence.log`) checks, for 15 qubes-dom0-update command lines,
that `keyring.asc` holds exactly the keys of the repositories that the UpdateVM's dnf uses. For each line,
qubes-dom0-update's own option loop builds `UPDATEVM_OPTS`, the key export writes `keyring.asc`, and the UpdateVM's
real `qubes-download-dom0-updates.sh` (qubes-core-agent-linux release4.3, `e1cf5585`) runs on a copy of the dom0
files made the way qubes-dom0-update makes it. A `dnf5` wrapper records dnf's repository configuration for the command
that script runs. The release comes from `qubes-release-4.3-6` in the RPM database on both sides, as in dom0.

| | Fedora 41 (dnf5 5.2.17) | Fedora 44 (dnf5 5.4.9) |
|---|---|---|
| this commit: keyring matches the UpdateVM's repositories | 15 of 15 | 15 of 15 |
| held draft `bd41250` | 7 of 15 | 7 of 15 |

The draft misses the next release's key for both STAGE 2 calls (`--releasever=4.4`, with and without
`--enablerepo=qubes-dom0-current-testing`), the unstable key for `--repo=`, `--repoid=` and
`--setopt=qubes-dom0-unstable.enabled=1`, and the 4.4 key for `--setvar=releasever=4.4` and `-- --releasever=4.4`;
with `--enablerepo=qubes-dom0-unstable --setopt=qubes-dom0-unstable.enabled=0` it adds the unstable key, which the
UpdateVM doesn't use.

## Unit tests, lint and CI

`vmupdate/tests/test_export_repo_keys.py` (14 cases) runs the helper with a `dnf` that calls dnf5 on a test repository
file shaped like `qubes-dom0.repo`, with release 4.3 (`logs/unit-checks.log`, `scripts/unit-checks.sh`):

- 14 passed in the GitLab CI image (Fedora 45, dnf5 5.4.6) and 14 passed in Fedora 41 (dnf5 5.2.17), as a non-root
  user.
- Mutants, each a one-line change to the helper: with the draft's selection rule (`--enablerepo`/`--disablerepo`
  only) and no `chmod`, 8 tests fail (the `--releasever`, `--setvar`, `--setopt`, `--repo`, `--repoid`, dnf5 spelling,
  option order and umask cases); dropping `--releasever`, `--repo`/`--repoid`, `--setvar`, the dnf5 spellings,
  `--setopt`, the `chmod` or the `|| exit` after dnf each fails only its own case(s).
- CI's lint job: `black -l80 --check vmupdate` and `pylint-3 vmupdate` (10.00/10) pass on main and on the commit.
  shellcheck finds the same 14 messages in qubes-dom0-update on both, and none in the new helper.
- CI's `checks:tests` (`./run-tests.sh` with qubes-core-admin-client on `PYTHONPATH`, as user `gitlab-runner`):
  45 passed on main, 59 passed on the commit. `mypy` (the CI job's command): no issues on both.

## Backport

The commit doesn't cherry-pick onto release4.3 (`261db2ec`): qubes-dom0-update conflicts at the insertion point
(release4.3 has no progress-reporting path) and the spec at the new install lines (release4.3 has no
qubes-check-reboot-required), see `logs/cherry-pick-r43.txt`. Only main was built and tested.

## Not covered

- Real hardware: nested lab only (QEMU/KVM on an AWS host, KSM on at L0). Nothing in the change depends on timing.
- A real upgrade to R4.4: no R4.4 repository or signing key exists yet. A key made in the lab stands in for the R4.4
  key (`scripts/RPM-GPG-KEY-qubes-4.4-primary`, `logs/test-packages-output.txt`): it was placed in `/etc/pki/rpm-gpg`
  and imported the way qubes-dist-upgrade does it for the next release, and a copy of `qubes-release-4.3-6` was
  re-signed with it (it verifies with that key only, `logs/setup.log`). The STAGE 2 call with the real download was
  run with `--releasever=4.3`, the running release.
- The progress-reporting path for UpdateVMs with 4.4 agent packages (`qubes-download-dom0-updates-init.sh` and
  `-finish.sh` are not in 4.3 templates); the keyring is created before that path the same way.
- UpdateVMs that run dnf4 (the option names are the same) and dom0 configuration that the UpdateVM doesn't get, such as
  `/etc/dnf/repos.override.d`.
- release4.3 (see Backport).

## Files

- `0001-dom0-update-verify-packages-with-the-enabled-repos-k.patch`: the commit under test.
- `traces.md`: every log below in one page, each in a fold.
- `logs/`: `versions.txt`, `setup.log` and `labfix.log` (lab preparation), `install-*.log` and `SWAP.log` (package
  swaps), `PROGRESS` (phase times), `e2e-<build>-fake.log` (stand-in UpdateVM cases), `e2e-<build>-real.log` (real
  download script), `unit-checks.log`, `updatevm-equivalence.log`, `dnf-dump-probe.log`, `test-packages-download.log`,
  `test-packages-output.txt`, `build-rpms.log`, `build-hashes.log`, `BUILT.txt`, `cherry-pick-r43.txt`.
- `scripts/`: everything that produced the logs, and the stand-in R4.4 public key.
