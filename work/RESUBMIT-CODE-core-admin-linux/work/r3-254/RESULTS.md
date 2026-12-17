# #254 revision c902ed3: live results (lab rcal254, 15 Dec 2026)

Private nested Qubes OS 4.3.2 lab (QEMU/KVM on an AWS host, KSM on at L0), one dom0 boot for all runs
(`boot_id cc7727f5-82f3-4c03-8af2-290cb27c9058`); dom0 Xen `xen-hypervisor-4.19.6-7.fc41`, `rpm-4.20.1`,
`dnf5-<public-ip>`, `qubes-rpm-oxide-0.2.9-1.fc41`, `qubes-release-4.3-6`; UpdateVM `sys-firewall` (disposable of
`default-dvm`, template `fedora-44-xfce`, agent 4.3). Prepared with the stock tooling (`logs/labfix.log`,
`logs/setup.log`): `qubes-utils`/`qubes-utils-libs` 4.3.20 and `python3-libdnf5` from current-testing, which the
4.4.1 builds need, and the stand-in R4.4 key `93717b0f` in `/etc/pki/rpm-gpg` and in dom0's RPM database.
dom0's RPM database also has the five keys of a fresh R4.3 install that QubesOS/qubes-issues#11404 lists.

Harness: `e2e-v3.sh` = `e2e-v2.sh` of the published proof with W changed and case J5 added; `runall.sh` ran the
arms in this order: stock 4.3.26, main f2120f6 (build r2main), the PR head 07d3c73 (tree 50ac86da, build r2v2 from
cda98ad, same tree), this revision c902ed3 (tree fe2f62f3, build r3new), main again. J5 inside those runs found no
key to remove (an `rpm -qa` glob that rpm 4.20 doesn't match for gpg-pubkey), so it repeated J1; `runj5.sh` ran J5
alone afterwards on main, the PR head and the revision with the lookup fixed (`logs/e2e-*-j5.log`).

| The UpdateVM sends | stock | main | PR head | this revision | main again |
|---|---|---|---|---|---|
| S1: R4.3-signed package, no update running | accepted | accepted | refused: `No dom0 update in progress` | refused: same | accepted |
| S2: devel-signed package during `--clean --downloadonly -y` | accepted | accepted | refused by rpmkeys: `digests SIGNATURES NOT OK` | refused by rpmcanon: `No key available!` | accepted |
| S3: 4 transfers at once | 4 unpackers | 4 | 1, the others `Another update transfer is in progress` | 1, same | 4 |
| S4: unstable-signed, without / with `--enablerepo=qubes-dom0-unstable` | accepted / accepted | accepted / accepted | refused (rpmkeys) / accepted | refused (rpmcanon) / accepted | accepted / accepted |
| J1: `--releasever=4.4`, stand-in-signed `qubes-release` | accepted | accepted | accepted, keyring `93717b0f` `e99d6ad1` | accepted, same keyring | accepted |
| J1b: the same package during a plain update | accepted | accepted | refused (rpmkeys) | refused (rpmcanon) | accepted |
| J5: as J1, stand-in key removed from dom0's RPM database first | not run | refused by rpmcanon: `No key available!` | refused by rpmcanon: `No key available!` (keyring had `93717b0f`) | accepted | not run |
| J2-J4: `--repo=`, `--setopt=...enabled=1`, `--repoid=` with the unstable package | accepted | accepted | accepted | accepted | accepted |
| U: umask 077, R4.3-signed package | accepted | accepted | accepted, keyring mode 644 | accepted, mode 644 | accepted |
| S6: UpdateVM side fails | exit 1 | exit 1 | exit 1, keyring gone | exit 1, keyring gone | exit 1 |
| S1 again after the runs | accepted | accepted | refused | refused | accepted |

Normal use with the real download script (`logs/e2e-main-real.log`, `logs/e2e-new-real.log`):

| Must keep working | main | this revision |
|---|---|---|
| R1: make an update available (`--action=downgrade -y tzdata`), then as `user` `sudo qubes-dom0-update --refresh --check-only` and `sudo qubes-dom0-update -y` | downgrade exit 0 (tzdata 2024a-9); check exit 100; `-y` exit 0 (tzdata 2025b-1) | the same; keyring `7f3fada4` `e99d6ad1` during each run, gone after |
| R2: `--enablerepo=qubes-dom0-current-testing --action=reinstall -y qubes-utils` | exit 0, reinstalled | exit 0, reinstalled |
| R3: qubes-dist-upgrade STAGE 2 call for the running release, `--action=update` and `--action=reinstall` | Nothing to do; reinstalled | the same; keyring `7f3fada4` `e99d6ad1` |
| R4: `--check-only` | exit 0 | exit 0, no keyring created |

What the revision changes against the PR head, in these runs: packages signed by a key that is not in the run's
keyring stop at rpmcanon, before librpm parses them and before anything is written to `/var/lib/qubes/updates/rpm`
(S2, S4, J1b); and a package signed by a key that is only in the keyring is received (J5). dnf's own check when it
installs is not changed.

Builds (`work/logs/build-all-r3.log`): `qubes-core-dom0-linux-4.4.1-1.r3new.fc41` from c902ed3 in the same Fedora 41
container recipe (`rpmb.sh`) as the earlier builds; qubes-receive-updates in the RPM is byte-identical to git
(sha256 `25e2a239...`), qubes-dom0-update and the helper differ only by the build's shebang rewrite (`#!/bin/bash`
to `#!/usr/bin/bash`). Each install: `rpm -V` clean (`logs/install-*.log`).
