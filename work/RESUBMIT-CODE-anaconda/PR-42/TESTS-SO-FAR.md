# QubesOS/qubes-anaconda#42: what has been run on the final tree (14 Dec, 19:25 UTC)

Branch `rca/pr42`: one commit on main 388f85b, commit f779c62d15d153ba98283b482c27aa765aae0755, tree `28bbc58b49364b4fd348c574f41aa2049194369d`. `git diff --shortstat` against main: `3 files changed, 3 insertions(+), 8 deletions(-)`; the PR's current head a068a9a: `1 file changed, 8 insertions(+), 1 deletion(-)`. Reverting the commit gives main's tree again (`6fb9f972eb535239cd9c7876544ca541b5047730`). The commit cherry-picks onto `origin/release4.3` unchanged, and `git merge-tree` with the #43 branch is clean. Since round 2 only the commit message changed; every build and run below is of this tree. The logs name the commit that carried the tree when they ran (81be4cf before the last change of the message).

## Builder job on the final tree: pass

CI's own scripts for this repository's jobs `r4.3:prep:sources` and `r4.3:build:host-fc41` (`gitlab-preparev2`, `gitlab-buildv2 <checkout> host-fc41` from qubes-continuous-integration 47b178b, with its `gitlab-builderv2-r4.3.yml`), qubes-builderv2 12fc331. They run `./qb -c anaconda package fetch` and `./qb -c anaconda -d host-fc41 package build`, which runs the prep and build stages. Two differences from CI: the container executor is podman instead of docker, and the builder image is a copy of CI's `qubes-builder-fedora` image with `/etc/shadow` at mode 0600 instead of 0000 (with the unchanged image every `sudo` of the builder failed in PAM on this host).

```
source: 81be4cf77310d93dd9e91fa0d014141052d14caa tree 28bbc58b49364b4fd348c574f41aa2049194369d Import only the RPM keys that dom0 update repositories use
16:26:10 [qb] Running stages: fetch
16:26:16 [qb] Running stages: build
16:27:02 [qb.source_rpm.anaconda.host-fc41.prep] Wrote: /builddir/build/SRPMS/anaconda-41.35-4.1001.fc41.src.rpm
16:29:13 [qb.build_rpm.anaconda.host-fc41.build] Wrote: /builddir/build/RPMS/anaconda-core-41.35-4.1001.fc41.x86_64.rpm
CI-BUILD-OK pr42
```

The builder job's `anaconda-core` RPM has the same `qubesos.conf` (sha256 `56e248b2...`) and the same three post-scripts as the `rpmbuild -ba` build that the stage-2 image below was made from, and no `50-qubes.ks`. Apart from the version string, the build IDs and the two compiled helpers that embed them (`dd_extract`, `dd_list`), the payloads of `anaconda-core` and `anaconda-dracut` don't differ between the two builds.

## Container test of the installer's own key import, three arms

Fedora 41 container with the built `anaconda-core` and `anaconda-tui` RPMs installed (`keytest/keytest.py`). For a root with the released `qubes-release-4.3-6` and one with the devel repository's `qubes-release-4.4-0.1.9`: empty the root's RPM keyring, run `ImportRPMKeysTask` with `default_rpm_gpg_keys` from the installed Qubes profile, then the packaged `50-qubes.ks` through Anaconda's script class if the package ships it.

| Arm | Keys on 4.3 | Keys on devel | Exit |
|---|---|---|---|
| main 388f85b | 5: e99d6ad1 7f3fada4 9baef944 1cbe626c b8d0b898 | 6: those five and 9f30ddd4 | 1 (fail) |
| branch (tree 28bbc58b) | 3: e99d6ad1 7f3fada4 9baef944 | 2: e99d6ad1 1cbe626c, and one logged `Failed to import the GPG key.` for the missing devel unstable key file | 0 (pass) |
| branch with the commit reverted | 5, as main | 6, as main | 1 (fail) |

e99d6ad1 is the Fedora 41 key, 7f3fada4 the R4.3 release key, 9baef944 the R4.3 unstable key, 1cbe626c the devel host key, b8d0b898 and 9f30ddd4 the community templates keys.

The plan also named upstream's `test_profile.py`. It was left out: it reads `data/profile.d` in the source tree, where the Qubes profile is the older copy from patch 0001 that the spec overwrites with `Source1`. The container test loads the profile the package really installs, through Anaconda's own configuration code.

## Installs: three full installs of the R4.3.2 ISO in a KVM VM

Each arm boots the R4.3.2 ISO's Xen 4.19.5, installer kernel and initrd (QEMU 8.2.2 with KVM, 4 vCPUs, 8 GB, a 40 GB NVMe disk) with the arguments of the ISO's "OEM installation (with kickstart file)" entry and a kickstart on a `QUBES_OEM` volume: default package set, default partitioning (encrypted, LVM thin), power off at the end. The arms `main` and `PR` add `inst.stage2=` pointing at a copy of the ISO's installer image in which the files of the `anaconda` packages are replaced by that build's (5 files for main; the same 5, `qubesos.conf` and the removed `50-qubes.ks` for the branch); packages still come from the ISO. A second boot of the same installer then unlocks the installed disk through a qcow2 overlay and records its state.

| Arm | Keys Anaconda imported from the profile | Post-scripts run | Keys in the installed system's RPM database | devel-signed package, as `qubes-receive-updates` checks it |
|---|---|---|---|---|
| ISO as released | Fedora 41, R4.3 | 4 | 5: Fedora 41, R4.3, R4.3 unstable, devel host, community templates | `rpmcanon` exit 0, `rpmkeys -K`: digests signatures OK |
| stage-2 with the main build | Fedora 41, R4.3 | 4 | the same 5 | the same |
| stage-2 with the branch build | Fedora 41, R4.3, R4.3 unstable | 3 | 3: Fedora 41, R4.3, R4.3 unstable | `rpmcanon`: "Error canonicalizing file: No key available!", exit 1 |

The same in all three arms: hostname `dom0`, default target `graphical.target`, `initial-setup.service` enabled, the four template packages copied to `/var/lib/qubes/template-packages`; `rpmkeys -K` accepts a Fedora-signed, an R4.3-signed and an R4.3-unstable-signed package; qvm-template's `verify_rpm()` accepts the copied Whonix gateway template against `/etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community`. With the branch build, `rpmkeys -K` against dom0's RPM database no longer accepts that template package; qvm-template doesn't use that database.

In the three installed systems the key import times show who imported what: the two keys of the old profile list (three with the branch build) at the time of Anaconda's own task, the other three at the time of `50-qubes.ks`. The install journal also shows the list that the qubes-release package's own scriptlet imports: `RPM-GPG-KEY-fedora-41-primary`, `RPM-GPG-KEY-qubes-4.3-primary`, `RPM-GPG-KEY-qubes-4.3-unstable`, the same three keys as the new profile list.

All three arms ran with the same kickstart: the copy that Anaconda saved in each installed system (`/root/original-ks.cfg`) has the sha256 `46d78201...` of `ks-install.cfg`. The three installs ran one after the other on the same KVM host, 17:16 to 18:05 UTC, and each ended with the installer's own power-off. An earlier released-ISO run with another kickstart (no `poweroff`, a `%pre` that started a waiting script) gave the same five keys; it is not part of the record.

## Not covered

- A devel ISO install. The devel case rests on the container test above.
- The first boot (initial setup). It installs the copied templates with `qvm-template install --nogpgcheck` (qubes-anaconda-addon), so it does not use dom0's RPM keys; read from the source, not run.
- A real `qubes-dom0-update` run. The installed systems were inspected offline; the two commands that `qubes-receive-updates` runs on a received package were run by hand.
- Real hardware and a UEFI boot through GRUB. KSM was on at the KVM host; nothing here is a timing or memory claim.
- `release4.3`: the cherry-pick is clean, the branch was not built.
