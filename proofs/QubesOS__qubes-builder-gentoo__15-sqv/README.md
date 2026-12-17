# Gentoo stage3 and Portage checks with sqv: QubesOS/qubes-builder-gentoo#15 and its qubes-builderv2 companion

QubesOS/qubes-builder-gentoo#15 makes the Gentoo template build verify the stage3 tarball against Gentoo's detached signature. It checks the stage3 and the Portage snapshot with `sqv` against current copies of Gentoo's release keys. The companion qubes-builderv2 PR adds `sequoia-sqv` to the Fedora executor images and to the package list for the Qubes executor. In these runs, the current check extracts a tarball that Gentoo never signed. The new check refuses it and every changed file, and Gentoo's real files pass through the real build entry point.

## What was tested

| Item | Version |
|---|---|
| qubes-builder-gentoo | `main` `c668a71` (tree `e359da7`); the PR's two commits, the key update (tree `0aada69`) and the `sqv` check (tree `0178146`); both reverted (tree `e359da7`) |
| qubes-builderv2 | `main` `a2cc57b`; the PR's commit adding `sequoia-sqv` (tree `c73edfb`) |
| Stock executor image | `dockerfiles/fedora.Dockerfile` of `main`: Fedora 42, `gnupg2-2.4.9-2.fc42`, no `sqv` |
| Patched executor image | the same Dockerfile with the PR: also `sequoia-sqv-1.3.0-6.fc42` (`sqv 1.3.0`, sequoia-openpgp 2.3.0) |
| Gentoo files | `stage3-amd64-systemd-20261213T170451Z.tar.xz` with its `.asc` and `.DIGESTS`, and `portage-20261215.tar.bz2` with its `.gpgsig` and `.md5sum`; the live runs fetched `portage-20261216` |

Commit hashes in the logs belong to local, unsigned commits. The tree hashes match the pushed branches. The images were built from the qubes-builderv2 commit `5cfbced`, whose message was reworded later. Its tree is also `c73edfb`.

The containers ran with podman 4.9.3 on a Linux host with KSM on. Nothing here depends on timing or memory. The disposable check ran on a bare-metal Qubes OS 4.3.2 machine.

## Stage3 check

A local web server answered the build's plain-HTTP requests for distfiles.gentoo.org (`podman --add-host`). It served Gentoo's real files, changed only as each row says. Each run executes the first two stage scripts of builder-gentoo the way qubes-builderv2 runs them. A stub `chroot` ends the run after the Portage step.

| Arm | Tree | Served | Result |
|---|---|---|---|
| A1 | `main`, with root's GnuPG home created before the build | Gentoo's signed stage3 list, a dummy tarball under the stage3 name, and as `.DIGESTS` the signed list with the dummy's hash appended | `gpg: Good signature ... [expired]`, dummy extracted |
| A2 | PR | the same, with Gentoo's real `.asc` | `Message has been manipulated`, nothing extracted |
| A3 | PR | the same without `.asc` | download fails (exit 8), nothing extracted |
| A4 | PR | the forged `.DIGESTS` as `.asc` | `Message has been manipulated`, nothing extracted |
| A5 | PR | a list that names the stage3 `--help` | `Message has been manipulated`, nothing extracted |
| A6 | PR reverted, GnuPG home as in A1 | as in A1 | dummy extracted |
| A7 | PR, in the stock image | real files | `sqv: command not found`, nothing extracted |
| T1 | PR | real files, the stage3 with one byte changed | `Message has been manipulated`, nothing extracted |

## Portage check

| Arm | Tree | Served | Result |
|---|---|---|---|
| T2 | PR | real stage3, the snapshot with one byte changed | stage3 extracted; `Message has been manipulated` for the snapshot, which isn't extracted, before the `md5sum` step |
| T3 | PR | real stage3, the stage3's `.asc` as the snapshot's `.gpgsig` | the same |

## Real files

| Arm | Tree | Setup | Result |
|---|---|---|---|
| R1 | `main` | root's GnuPG home created before the build | `gpg` verifies the stage3 and the snapshot, with `[expired]` and "This key has expired!"; both extracted |
| F1 | `main` | new container | `Specified keyrings are ignored due to option "use-keyboxd"`, then `No public key`; nothing extracted |
| C1 | commit 1 alone (new keys, still `gpg`) | GnuPG home as in R1 | `gpg` verifies both without the expiry note; both extracted |
| R2 | PR | new container | `sqv` prints `13EBBDBEDE7A12775DFDB1BABB572E0E2D182910` for the stage3 and `DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D` for the snapshot; both extracted |
| R3 | PR with the 2020 key file | new container | `The primary key is not live`, `Expired on 2022-01-01`; nothing extracted |
| L1 | PR | real network, distfiles.gentoo.org | stage3 verified and extracted, then the run stops at the Portage listing (a separate bug, see below) |
| L2 | PR | real network, `GENTOO_DISTFILES=https://gentoo.osuosl.org` | the same |

## Through qubes-builderv2

`./qb -t gentoo-minimal template prep` ran with the podman executor and the patched image.

| Tree | Result |
|---|---|
| `main` | `No public key` at the stage3 check; nothing extracted; qb fails after 10 s |
| PR | stage3 and snapshot verified with `sqv` and extracted; Gentoo's `emerge-webrsync` syncs the tree; the run was stopped at `>>> Emerging (1 of 31) media-fonts/liberation-fonts-2.1.5` after 95 s |

Both trees carried one test-only commit: the fix for the Portage listing bug (`scripts/test-only-listing.diff`). Without it, every Gentoo build stops at the snapshot download, on `main` too. The listing now has `title` attributes, so the script asks for a file name with a quote in it. That is a separate bug, and it isn't part of either PR.

## The image change

| Check | Result |
|---|---|
| Stock `fedora.Dockerfile` | builds, no `sqv` |
| Patched `fedora.Dockerfile` | builds, with `sequoia-sqv-1.3.0-6.fc42` |
| Patched `fedora-mock.Dockerfile`, built in the two steps of `tools/generate-container-image.sh podman fedora-42-x86_64` (the mock root cache, then `podman build`) | builds, with `sequoia-sqv-1.3.0-6.fc42`; its `sqv` verifies Gentoo's real Portage signature |
| Patched `dependencies-fedora-qubes-executor.txt` in Fedora 43 (the ansible default template is `fedora-43-xfce`) | `dnf install --assumeno` resolves all 35 packages; `sequoia-sqv-1.5.0-1.fc43` verifies the same signature |
| `sqv` in a Qubes OS 4.3.2 disposable (Fedora 44 template, no net qube, so Fedora's RPM was copied in) | `sequoia-sqv-1.5.0-3.fc44` verifies the real signature (exit 0) and refuses a copy with one byte changed (exit 1) |

## Keys

The new key file is version 20260125 of the file in the Gentoo package `sec-keys/openpgp-keys-gentoo-release`. It is unpacked from the distfile `gentoo-release.asc.20260125.gz`. That distfile, from distfiles.gentoo.org and from dev.gentoo.org, matches the SHA512 in the Gentoo repository Manifest of 15 Dec 2026 (`logs/keys-provenance.log`).

| Key | Fingerprint | Expiry in the file and on keyserver.ubuntu.com | Expiry on Gentoo's list |
|---|---|---|---|
| Automated Weekly Release Key (signs the stage3) | `13EBBDBEDE7A12775DFDB1BABB572E0E2D182910` | 2028-07-01 | 2028-07-01 |
| ebuild repository signing key (signs the snapshot) | `DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D` | 2028-07-01 | 2028-07-01 |
| repository mirrors git signing key | `EF9538C9E8E64311A52CDEDFA13D0EF1914E7A72` | 2028-07-01 | 2028-07-01 |
| retired DSA-1024 release key | `D99EAC7379A850BCE47DA5F29E6438C817072058` | 2028-07-01 | 2027-06-01 |

Gentoo's list is https://www.gentoo.org/downloads/signatures/. For the DSA-1024 key it gives an earlier expiry than the file and the keyserver. The file carries that key, but `sqv` doesn't accept it: `sq inspect` in the image marks it "Invalid: Policy rejected asymmetric algorithm: DSA1024 is not considered secure". A DSA-1024 key made for this test, with SHA-512 signatures throughout, is refused by `sqv` and accepted by `gpg --verify`. That probe is in `logs/dsa1024-probe.log`. Fedora's default crypto policy sets `dsa1024 = "never"` for Sequoia.

With these copies, `sqv` will reject signatures made after 2028-07-01 until `keys/` gets newer copies.

## Test-only changes

None of these is in either PR.
- The local web server and `--add-host` for the A, T, R, F and C arms.
- The stub `chroot` that ends those runs after the Portage step.
- Root's GnuPG home, created by one `gpg` call before the build in A1, A6, R1 and C1. Without it the `gpg` check fails closed in a new container (F1).
- The Portage listing fix in the two qb runs.
- `Defaults !pam_acct_mgmt` in the image of the qb runs (`scripts/sudofix.Dockerfile`). Without it, `sudo` in the podman executor failed on this host with "PAM account management error".
- The tree with the 2020 key file under the new name (R3, `scripts/test-only-old-keys.txt`).

## Not tested

- A full template build. The qb run was stopped at the first package build.
- A build with the Qubes executor. No Qubes machine with a net qube was free, so only the package list and `sqv` in a disposable were checked, as above.
- The `GENTOO_MIRROR` binary host check, which keeps `gpg` and doesn't change.
- The Debian and Ubuntu images, which don't change.

## Files

| File | Contents |
|---|---|
| `logs/arm-*.log` | one log per arm above |
| `logs/qb-main.log` | the qb run on `main`, with the qubes-builderv2 template log |
| `logs/qb-final.log` | the qb run on the PR, with the template log |
| `logs/build-stock.log` | the stock image build |
| `logs/build-sqv.log` | the patched image build |
| `logs/build-mock-sqv.log` | the mock root cache and the image built from it |
| `logs/executor-list-check.log` | the Qubes executor list in Fedora 43 |
| `logs/qubes-dispvm-check.log` | `sqv` in the Qubes disposable |
| `logs/keys-provenance.log` | the key file's hashes, fingerprints and expiry dates |
| `logs/sqv-probes.log` | `sqv` with `--` and the crypto policy in the image |
| `logs/dsa1024-probe.log` | the DSA-1024 probe and `sq inspect` of the key file |
| `logs/shellcheck.log` | ShellCheck on `main` and on each commit |
| `logs/make-roots.log` | the files each web root served |
| `scripts/` | every script and configuration used, with the test-only changes as files |

Written with AI assistance: AI agents wrote both changes, ran these tests and wrote this page, and nothing was checked by hand.
