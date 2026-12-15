# QubesOS/qubes-anaconda#43: what has been run on the final tree (14 Dec, 17:40 UTC)

Branch `rca/pr43`: one commit on main 388f85b, commit 6f2df2239040e6250bb6576ba08f758e73c4dbf4, tree `0b28108a4026929e8a37962504ad5c2707c42f8b`. `git diff --shortstat` against main: `2 files changed, 78 insertions(+)`; the PR's current head f5dbb1b: `2 files changed, 71 insertions(+)`. The seven extra lines are description lines of the patch (round 3 and round 4 answers give the reason for each). The code hunks inside the patch are byte-identical to the PR's (2 files, 2 insertions, 13 deletions). Reverting the commit gives main's tree again. `git merge-tree` with the #42 branch is clean. On `origin/release4.3` the cherry-pick conflicts in `anaconda.spec.in` only (that branch ends at Patch0045).

Everything planned has run. Nothing below is pending.

## Builder job on the final tree: pass

CI's own scripts for this repository's jobs `r4.3:prep:sources` and `r4.3:build:host-fc41` (`gitlab-preparev2`, `gitlab-buildv2 <checkout> host-fc41` from qubes-continuous-integration 47b178b, with its `gitlab-builderv2-r4.3.yml`), qubes-builderv2 12fc331. They run `./qb -c anaconda package fetch` and `./qb -c anaconda -d host-fc41 package build`, which runs the prep and build stages. Two differences from CI: the container executor is podman instead of docker, and the builder image is a copy of CI's `qubes-builder-fedora` image with `/etc/shadow` at mode 0600 instead of 0000 (with the unchanged image every `sudo` of the builder failed in PAM on this host, because the host's AppArmor profile for `unix_chkpwd` applies inside privileged containers).

```
source: 6f2df2239040e6250bb6576ba08f758e73c4dbf4 tree 0b28108a4026929e8a37962504ad5c2707c42f8b Do not auto-load kickstart or driver updates from OEMDRV
17:31:02 [qb] Running stages: fetch
17:31:07 [qb] Running stages: build
17:34:11 [qb.build_rpm.anaconda.host-fc41.build] Wrote: /builddir/build/RPMS/anaconda-dracut-41.35-4.1001.fc41.x86_64.rpm
17:34:15 [qb.build_rpm.anaconda.host-fc41.build] Wrote: /builddir/build/RPMS/anaconda-core-41.35-4.1001.fc41.x86_64.rpm
CI-BUILD-OK pr43
```

The same job also passed on the two earlier trees of this branch (d0046f3a at 15:50 failed in the container setup before any build step, 073f18e1 at 16:29 passed). The two hook scripts in the final tree's `anaconda-dracut` RPM are byte-identical to the ones that were booted, which came from the `rpmbuild -ba` build of an earlier tree with the same code hunks:

```
253ac06252962524b2df7f041db3e4c139da51d727aff88339344c9efb43c0c1  usr/lib/dracut/modules.d/80anaconda/kickstart-genrules.sh
e97b36d220aca2c0147b098ad13ea693d1544a819dd36a6d99ac2217280b437b  usr/lib/dracut/modules.d/80anaconda/driver-updates-genrules.sh
```

Main's build has `5fb1bf2c...` and `ace6fa29...`, byte-identical to the two scripts in the R4.3.2 ISO's own initrd. Apart from these two scripts the `anaconda-dracut` payloads of the two builds don't differ.

## Static checks

`sh -n dracut/kickstart-genrules.sh` and `bash -n dracut/driver-updates-genrules.sh`: OK. shellcheck 0.10.0, before and after: `driver-updates-genrules.sh` 4 findings and 4; `kickstart-genrules.sh` 3 and 4. The new one is `SC2154 kickstart is referenced but not assigned` at line 6: the removed block held the file's only `-z "$kickstart"` test, which had silenced it. `parse-anaconda-kickstart.sh` sets the variable as before; the file already has the same finding for `kstype` and `hookdir`. This repository's CI runs no shellcheck. No unit test runs these two scripts.

## Boots: 15 runs, all as expected

Each run boots the R4.3.2 ISO's Xen 4.19.5, its installer kernel 6.18.51 and its initrd in a KVM VM (QEMU 8.2.2, 4 vCPUs, 6 GB), with the ISO attached and the arguments of the ISO's "Install Qubes OS R4.3.2" entry (without `quiet`, console on the serial port) plus what the row adds. Initrd: `stock` is the ISO's; `main` and `PR` are the ISO's with that build's two hook scripts appended at the paths dracut runs them from.

Test drives (USB, FAT): `OEMDRV` holds `/ks.cfg`, whose `%pre` prints `KS-MARKER ... uid=0`, and an unsigned driver-update RPM whose systemd drop-in prints `DD-MARKER ... uid=0` when the installer service starts. `NOTOEM` has the same files under another label. `QUBES_OEM` holds a `/ks.cfg` whose `%pre` prints `OEM-MARKER`.

| Run | Initrd | Added arguments | Drives | Kickstart from OEMDRV ran | Driver update from OEMDRV ran | Other result |
|---|---|---|---|---|---|---|
| default-stock | stock | none | OEMDRV | yes | yes | |
| default-main | main | none | OEMDRV | yes | yes | |
| default-pr43 | PR | none | OEMDRV | no | no | installer's first question reached |
| control-notoem-stock | stock | none | NOTOEM | no | no | installer's first question reached |
| nostick-pr43 | PR | none | none | no | no | installer's first question reached |
| ks-only-main | main | `inst.ks=hd:LABEL=OEMDRV:/ks.cfg` | OEMDRV | yes (requested) | yes | |
| ks-only-pr43 | PR | same | OEMDRV | yes (requested) | no | |
| dd-only-main | main | `inst.dd=hd:LABEL=OEMDRV` | OEMDRV | yes | yes (requested) | |
| dd-only-pr43 | PR | same | OEMDRV | no | yes (requested) | installer's first question reached |
| dd-menu-main | main | `inst.dd` | OEMDRV | | | "Driver disk device selection" menu shown |
| dd-menu-pr43 | PR | `inst.dd` | OEMDRV | | | the same menu shown |
| qubes-oem-main | main | `inst.ks=hd:LABEL=QUBES_OEM` | QUBES_OEM, OEMDRV | no | yes | `QUBES_OEM` kickstart ran |
| qubes-oem-pr43 | PR | same | QUBES_OEM, OEMDRV | no | no | `QUBES_OEM` kickstart ran |
| menu-default-stock | stock | `rd.live.check quiet` | OEMDRV | yes | yes | media check passed first |
| menu-default-pr43 | PR | `rd.live.check quiet` | OEMDRV | no | no | installer's first question reached |

What the rows show:

- Before (stock and main build, 5 runs with no driver disk requested): the driver update from the `OEMDRV` drive ran as uid 0 in every one, also with `inst.ks=` and on the `QUBES_OEM` entry's arguments. Its kickstart ran whenever no `inst.ks` was given.
- After (PR build): neither ran unless it was requested. The requested kickstart, the requested driver disk, the driver disk menu and the `QUBES_OEM` kickstart behave as with the main build.
- The main build's rows equal the stock rows, so appending the hook scripts does not change the result by itself.

The two dd-menu runs stop at the menu, before the stage in which either marker would print, so they only show that the menu still appears. That the stock code skips the automatic driver update when the menu was requested is read from the script (`if [ -f /tmp/dd_interactive ]`), not from a run.

## Not covered

- Real hardware, a UEFI boot through GRUB, and a full install after the first question. The runs load Xen, the kernel and the initrd directly and end once the result is on the console.
- Timing. The KVM host shares pages with KSM and was loaded; no number here is a timing claim, including the lost disk wait.
- A qube writing the label. The drives were prepared outside; that a qube can write a label to a drive attached to it is taken as given.
- `release4.3`: not built. The patch file applies there, the spec line conflicts.
