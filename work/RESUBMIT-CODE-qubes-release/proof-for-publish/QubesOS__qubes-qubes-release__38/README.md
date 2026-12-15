# qubes-release: remove the devel and community templates keys from rpmdb on update

Proof for the revision of [QubesOS/qubes-qubes-release#38](https://github.com/QubesOS/qubes-qubes-release/pull/38), run on 15 December 2026. The tested change is commit `e00a3b0` on main. The live run used the same change cherry-picked onto release4.3, built by CI as qubes-release 4.3-6.1001.

A compromised UpdateVM can get a development build into a normal dom0 update on a fresh R4.3 install. Qubes OS treats the UpdateVM as untrusted, and it chooses which signed packages it hands to dom0. dom0 accepts a package signed by any key in its RPM database. On a fresh R4.3 install that database holds the R4.3 community templates key and, since R4.3.2, the devel host key, because the installer imports every key file in `/etc/pki/rpm-gpg`. The UpdateVM can't sign anything. It can only pick among builds that Qubes OS signed with those keys. No devel build was installed to the end here.

The revision removes both keys on the next qubes-release update. It keeps the devel key on the devel release, and while `qubes-repo-devel` is installed when the removal runs. It also removes the keys one at a time: `rpm -e` with several names removes nothing when one of them is missing, and fresh R4.3 installs have none of the 11 old keys in the list. The installer half is [QubesOS/qubes-anaconda#42](https://github.com/QubesOS/qubes-anaconda/pull/42).

## Live run in a Qubes OS 4.3.2 dom0

The UpdateVM is the real `sys-firewall` and the transfer uses the real `qubes.ReceiveUpdates` path. To play a compromised UpdateVM, the test bind-mounts a two-line script over `qubes-download-dom0-updates.sh` in `sys-firewall` that sends a chosen RPM. Each qubes-release package ran its own `%posttrans` timer, 5 minutes after the install, as on a user's system.

| Arm | Keys in rpmdb after the qubes-release timer ran | The UpdateVM sends the devel build `qubes-rpm-oxide-0.2.9-1.1.fc41` |
|---|---|---|
| 1. Stock `qubes-release-4.3-6` (before the timer) | `e99d6ad1` `7f3fada4` `9baef944` `b8d0b898` `1cbe626c` | accepted, exit 0 |
| 2. Revision `qubes-release-4.3-6.1001` | `e99d6ad1` `7f3fada4` `9baef944` | refused, `Error canonicalizing ...`, exit 1 |
| 3. Revision, real `qubes-repo-devel` 4.3.9-1 installed after it, before its timer ran | `e99d6ad1` `7f3fada4` `9baef944` `1cbe626c` | not sent |
| 4. Stock `qubes-release-4.3-6` again (reverted) | `e99d6ad1` `7f3fada4` `9baef944` `b8d0b898` `1cbe626c` | accepted, exit 0 |

In arm 2 the UpdateVM then sent the R4.3 build `qubes-rpm-oxide-0.2.9-1.fc41` and the Fedora 41 package `tree-2.1.0-6.fc41`. dom0 accepted both. In arm 3, removing `qubes-repo-devel` afterwards removed the devel key through that package's own `%postun`. In arm 4 the stock timer ran and removed nothing, because its single `rpm -e` named keys that aren't installed.

Before the run, and again at the end, the lab dom0 had the key set of a fresh R4.3.2 install. It was brought there with `rpm --import /etc/pki/rpm-gpg/*`, the command the installer runs. The [earlier proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/779102089275f4e81626813a7795ce6e1fdd11d5/proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/README.md) shows that state on a bare-metal ISO install. The revision was installed with `dnf --nogpgcheck` from the local file, because the CI build is unsigned. At the end the script put back the stock package (`rpm -V` clean), removed `qubes-repo-devel` and unmounted the stand-in script.

## Container runs of the built scriptlets

Each arm ran in a fresh Fedora 41 container. It imported a key set, installed a qubes-release build with `rpm`, and then ran what the scriptlets handed to `systemd-run`, in the order the timers would fire. The "old" set adds three keys that systems upgraded from R4.2 can have: the Fedora 37, R4.2 and R4.2 community templates keys.

| Arm | Package | Keys before | Keys after |
|---|---|---|---|
| r43-stock | released 4.3-6 | fresh R4.3 set and old set (8 keys) | the same 8 keys; `rpm -e` failed on 9 missing names |
| r43-revision | release4.3 with the revision | the same 8 keys | `e99d6ad1` `7f3fada4` `9baef944` |
| r43-revision-repo-devel-during | release4.3 with the revision, `qubes-repo-devel` installed after it | fresh R4.3 set | `e99d6ad1` `7f3fada4` `9baef944` `1cbe626c` |
| r43-pr-head-repo-devel-during | release4.3 with the PR's earlier head, same order | fresh R4.3 set | `e99d6ad1` `7f3fada4` `9baef944`; the devel key is gone although `qubes-repo-devel` is installed |
| r43-revision-repo-devel-before | release4.3 with the revision, `qubes-repo-devel` installed before it | fresh R4.3 set | `e99d6ad1` `7f3fada4` `9baef944` `1cbe626c` |
| main-stock | `main` | every key file in `main` (6 keys) | the same 6 keys |
| main-revision | `main` with the revision | the same 6 keys | `e99d6ad1` `7f3fada4` `9baef944` `1cbe626c`: on the devel release the devel key stays |

## Build

Every package was built with the scripts and builder configuration of the CI pipeline of this repository (job `r4.3:build:host-fc41`). Two things differ from CI: podman instead of docker, and a builder image whose `/etc/shadow` has mode 0600 (`scripts/ci-build.sh`). The packaged files are the same as stock on both branches: 25 files on release4.3, 26 on main. The scriptlets differ only in `%posttrans` (`build/compare-builds.log`). Run by hand in the CI image, the command of the install job installs the revision on both branches with exit 0. Its only message is the scriptlet error that any container without systemd gives, and the stock build of main gives it too (`build/install-job.log`).

## Not tested

- A devel dom0. The build of main ran only in the container arms above.
- A package signed with the R4.3 unstable key. The key stays in rpmdb in every arm, but no such package was sent.
- A system really upgraded from R4.2. The container arms imported the R4.2-era keys instead.

## Environment

Qubes OS 4.3.2 with qubes-core-dom0-linux 4.3.26, rpm 4.20.1, dnf5 5.2.17 and systemd 256.17, UpdateVM sys-firewall. The dom0 runs nested in KVM, with KSM on at the host level. Nothing here depends on timing or memory. The container runs used the Fedora 41 image 432fb3cbc49c with rpm 4.20.1.

## Files

- `live-e2e.log`: the live run, with every command's output and the journal of each timer it waited for
- `live-e2e-units.log`: every transient unit the run started, from the journal of dom0
- `key-ids.txt`: the gpg-pubkey name of each key file of the repository, with the branch it comes from
- `earlier-tree/`: the same live run of an earlier version of the commit. In that version the devel host key came last in the loop, and its service took 84 s. The final version handles that key first.
- `scriptlet-arms.log`: the seven container arms
- `build/`: the CI build logs (`ci-build-*.log`), the package comparison and the install job
- `0001-Remove-devel-and-community-templates-keys-from-rpmdb.patch`: the change
- `scripts/`: the scripts that produced the logs. The published copies use `/work` for local paths and neutral names for the build host and the log tag of the lab.

## Am I affected?

```
rpm -qa gpg-pubkey --qf '%{VERSION}  %{SUMMARY}\n'
```

The devel host key is `1cbe626c` and the R4.3 community templates key is `b8d0b898`. If either is listed, you can remove it in dom0. Keep the devel key if you installed qubes-repo-devel on purpose. qvm-template doesn't use the RPM database of dom0 for template keys.

```
sudo rpm -e gpg-pubkey-1cbe626c-6942a63f
sudo rpm -e gpg-pubkey-b8d0b898-663c8aa7
```

Afterwards the first command lists the Fedora 41, R4.3 and R4.3 unstable keys, plus any key you added yourself.

Models used: finding by Claude Fable 5.2, first verification by Gemini 4 Carbon, revised patch, tests and this text by Claude Opus 5.5, review by GPT 6.3 Astra and Gemini 4 Neon.
